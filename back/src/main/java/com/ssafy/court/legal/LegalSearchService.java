package com.ssafy.court.legal;

import java.util.ArrayList;
import java.util.Collection;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Service;

import com.ssafy.court.ai.EmbeddingGateway;
import com.ssafy.court.algorithm.DenseVectors;
import com.ssafy.court.algorithm.KoreanTokenizer;
import com.ssafy.court.algorithm.RankFusion;
import com.ssafy.court.algorithm.TfIdf;
import com.ssafy.court.dao.LegalDocDao;
import com.ssafy.court.domain.LegalDoc;

import lombok.extern.slf4j.Slf4j;

/**
 * 법령 근거 검색 (RAG 의 Retrieval) - 국가법령정보에서 모은 조문을 메모리 색인으로 올려 두고 찾습니다.
 *
 * <pre>
 * 키워드(sparse)  TF-IDF 코사인 - 어절 + 글자 2-gram ("층간소음관리위원회" 와 "층간소음" 이 만나도록)
 * 의미(dense)     임베딩 코사인 - "윗집 발망치" 처럼 법령에 없는 말도 "층간소음" 조문과 가깝게
 * 하이브리드      두 순위를 RRF 로 결합 (점수 척도가 달라 순위만 씀)
 * </pre>
 *
 * 각 검색은 최소 점수(관련도 문턱)를 넘은 것만 후보로 삼습니다. 둘 다 못 넘으면 결과가 비고,
 * 그때 판사 · 변호사는 "직접 적용되는 법령은 없다" 고 써야 합니다 (억지로 갖다 붙이지 않음).
 * 임베딩이 꺼져 있거나 호출이 실패하면 키워드 검색만으로 동작합니다.
 *
 * <p>엄격 모드(strict) - 상담실 "참고할 만한 조문" 패널처럼 AI 가 다시 고르지 않고 결과를 그대로 보여 주는 곳에 씁니다.
 * 최소 점수는 잡음만 자르는 낮은 값이라 "커리어 고민" 같은 질의에도 "어떻게 · 고민" 이 겹친 공유물 조문이 나왔습니다.
 * 그래서 엄격 모드에서는 (1) 질의에서 고민 · 어떻게 같은 군말을 빼고 (2) 키워드와 의미 검색 <b>양쪽에 모두</b> 걸린 덩어리만 남깁니다.
 * 임베딩이 없으면 교집합을 낼 수 없어 키워드 점수 문턱(strict-sparse-min-score)을 높여 대신합니다.
 */
@Slf4j
@Service
public class LegalSearchService {

	public enum Mode { HYBRID, SPARSE, DENSE }

	public record Hit(LegalDoc doc, double score, Double sparse, Double dense) {
	}

	public record Result(String mode, List<Hit> hits) {
	}

	private static final int CANDIDATES = 30;

	/**
	 * 엄격 모드에서 질의 쪽 키워드로 쓰지 않는 군말 - 이 말로 시작하는 어절은 (글자 2-gram 까지) 뺍니다.
	 * 상황 설명(gloss)에 "어떻게 나눌지 고민함" 같은 문장이 있어, 고민 상담 질의가 엉뚱한 조문에 닿았습니다.
	 */
	static final List<String> QUERY_FILLERS = List.of(
			"고민", "어떻게", "어떡", "어쩌", "해야", "정해", "모르", "앞으로", "지금", "계속", "요즘", "진짜", "정말", "그냥", "자꾸",
			"혹시", "상담", "질문", "걱정", "궁금", "얘기", "이야기", "할지", "할까", "될까", "좋을", "좋겠", "싶어", "싶은", "같아",
			"있어", "없어", "있는", "했어", "해요", "에요", "이에요", "어요", "네요", "세요", "습니", "니다");

	private final LegalDocDao dao;
	private final EmbeddingGateway embeddings;
	private final double denseMin;
	private final double sparseMin;
	private final double strictSparseMin;
	private final int rrfK;

	private volatile Index index = Index.EMPTY;
	private volatile LegalArchive archive = new LegalArchive();

	public LegalSearchService(LegalDocDao dao, EmbeddingGateway embeddings,
			@Value("${legal.search.dense-min-score:0.30}") double denseMin,
			@Value("${legal.search.sparse-min-score:0.05}") double sparseMin,
			@Value("${legal.search.rrf-k:60}") int rrfK) {
		this(dao, embeddings, denseMin, sparseMin, rrfK, 0.03);
	}

	@org.springframework.beans.factory.annotation.Autowired
	public LegalSearchService(LegalDocDao dao, EmbeddingGateway embeddings,
			@Value("${legal.search.dense-min-score:0.30}") double denseMin,
			@Value("${legal.search.sparse-min-score:0.05}") double sparseMin,
			@Value("${legal.search.rrf-k:60}") int rrfK,
			@Value("${legal.search.strict-sparse-min-score:0.03}") double strictSparseMin) {
		this.dao = dao;
		this.embeddings = embeddings;
		this.denseMin = denseMin;
		this.sparseMin = sparseMin;
		this.rrfK = rrfK;
		this.strictSparseMin = strictSparseMin;
	}

	/** 메모리 색인 - 불변 객체로 통째로 바꿔 끼워, 검색 중에 다시 불러와도 안전합니다. */
	private record Index(Map<Long, LegalDoc> docs, List<TfIdf.Doc> sparseDocs, Map<String, Double> idf, double maxIdf,
			List<DenseVectors.Doc> denseDocs, String embeddingModel) {
		static final Index EMPTY = new Index(Map.of(), List.of(), Map.of(), 1, List.of(), null);
	}

	@EventListener(ApplicationReadyEvent.class)
	public void loadOnStartup() {
		archive = LegalArchive.load();
		log.info("[법령 검색] {} 보관본 {}건", LegalArchive.VERSION, archive.size());
		try {
			reload();
		} catch (RuntimeException e) {
			log.warn("[법령 검색] 색인을 불러오지 못했습니다 (legal_doc 테이블 확인): {}", e.getMessage());
		}
	}

	/** DB → 메모리 색인. legalCorpusJob 이 끝날 때도 부릅니다. */
	public synchronized int reload() {
		index = build(dao.findAll(), embeddings.modelName());
		log.info("[법령 검색] 색인 {}건 (임베딩 {}건)", index.docs().size(), index.denseDocs().size());
		return index.docs().size();
	}

	static Index build(List<LegalDoc> rows, String model) {
		Map<Long, LegalDoc> docs = new LinkedHashMap<>();
		Map<Long, List<String>> tokens = new LinkedHashMap<>();
		List<DenseVectors.Doc> dense = new ArrayList<>();
		for (LegalDoc d : rows) {
			docs.put(d.getDocId(), d);
			tokens.put(d.getDocId(), sparseTokens(indexText(d)));
			if (d.getEmbedding() != null && model.equals(d.getEmbeddingModel())) {
				float[] v = DenseVectors.decode(d.getEmbedding());
				if (v != null) dense.add(DenseVectors.Doc.of(d.getDocId(), v));
			}
			d.setEmbedding(null); // 벡터는 dense 색인에만 두고 문서 객체는 가볍게
		}
		Map<String, Double> idf = TfIdf.inverseDocumentFrequency(tokens.values());
		List<TfIdf.Doc> sparse = new ArrayList<>();
		tokens.forEach((id, list) -> {
			Map<String, Double> v = TfIdf.vectorize(list, idf, 1);
			sparse.add(new TfIdf.Doc(id, v, TfIdf.norm(v)));
		});
		double maxIdf = idf.values().stream().mapToDouble(Double::doubleValue).max().orElse(1);
		return new Index(docs, sparse, idf, maxIdf, dense, model);
	}

	public Result search(String query, int k, Mode mode) {
		return search(query, k, mode, false);
	}

	/** strict=true 면 군말을 뺀 키워드와 의미 검색 양쪽에 걸린 것만 (상담 패널용, 위 클래스 설명) */
	public Result search(String query, int k, Mode mode, boolean strict) {
		Index idx = index;
		if (query == null || query.isBlank() || k <= 0) return new Result(mode.name(), List.of());
		if (idx.docs().isEmpty() && mode != Mode.DENSE && GiftEvidence.matches(query))
			return new Result("CURATED", GiftEvidence.articles().stream().limit(k).map(d -> new Hit(d, 1, null, null)).toList());
		// 최종 표시 개수로 먼저 자르면 뒤에 합치는 보관본이 후보에 들어오지 못합니다.
		List<Hit> archived = mode == Mode.DENSE || archive.size() == 0 ? List.of() : archive.search(query, Math.max(CANDIDATES, k), strict);
		if (idx.docs().isEmpty()) return new Result(archived.isEmpty() ? mode.name() : "ARCHIVE", archived.stream().limit(k).toList());

		Map<Long, Double> sparseScores = new HashMap<>();
		List<Long> sparseRank = new ArrayList<>();
		if (mode != Mode.DENSE) {
			Map<String, Double> q = TfIdf.vectorize(queryTokens(query, strict), idf(idx), idx.maxIdf());
			for (TfIdf.Scored s : TfIdf.topK(q, idx.sparseDocs(), CANDIDATES, sparseMin)) {
				sparseScores.put(s.id(), s.score());
				sparseRank.add(s.id());
			}
		}

		Map<Long, Double> denseScores = new HashMap<>();
		List<Long> denseRank = new ArrayList<>();
		String used = mode.name();
		if (mode != Mode.SPARSE) {
			if (embeddings.isAvailable() && !idx.denseDocs().isEmpty()) {
				try {
					float[] qv = embeddings.embedQuery(query);
					for (DenseVectors.Scored s : DenseVectors.topK(qv, idx.denseDocs(), CANDIDATES, denseMin)) {
						denseScores.put(s.id(), s.score());
						denseRank.add(s.id());
					}
				} catch (RuntimeException e) {
					log.info("[법령 검색] 임베딩 실패 - 키워드 검색만 사용: {}", e.getMessage());
					used = Mode.SPARSE.name() + " (임베딩 실패)";
				}
			} else {
				used = Mode.SPARSE.name() + " (임베딩 꺼짐)";
			}
			if (mode == Mode.DENSE && denseRank.isEmpty() && used.startsWith("SPARSE")) {
				// 의미 검색만 요청했는데 임베딩이 없으면 키워드로 대신
				Map<String, Double> q = TfIdf.vectorize(queryTokens(query, strict), idf(idx), idx.maxIdf());
				for (TfIdf.Scored s : TfIdf.topK(q, idx.sparseDocs(), CANDIDATES, sparseMin)) {
					sparseScores.put(s.id(), s.score());
					sparseRank.add(s.id());
				}
			}
		}

		boolean denseRan = mode != Mode.SPARSE && !used.startsWith("SPARSE");
		if (strict) used += denseRan ? " (엄격: 키워드 ∩ 의미)" : " (엄격: 키워드 " + strictSparseMin + " 이상)";

		// 같은 조문의 항 · 호가 상위를 다 차지하지 않도록 조문마다 가장 높은 덩어리 하나만 (제20조 제1항 · 제2항 · 제4항 → 제20조 제2항)
		List<Hit> hits = new ArrayList<>();
		Set<String> articles = new java.util.HashSet<>();
		for (RankFusion.Fused f : RankFusion.rrf(List.of(sparseRank, denseRank), rrfK)) {
			LegalDoc d = idx.docs().get(f.id());
			if (strict && !passesStrict(sparseScores.get(f.id()), denseScores.get(f.id()), denseRan)) continue;
			if (!articles.add(articleKey(d.getSourceKey()))) continue;
			hits.add(new Hit(d, f.score(), sparseScores.get(f.id()), denseScores.get(f.id())));
		}
		if (!archived.isEmpty()) {
			return new Result(used + " + ARCHIVE", mergeSources(hits, archived, idx.docs().values(), k, rrfK));
		}
		return new Result(used, hits.stream().limit(k).toList());
	}

	/**
	 * 두 자료에서 더 높은 조문 순위로 합친 뒤 자릅니다 (동순위는 DB 우선).
	 * 같은 조문을 두 자료에 보관했다는 이유만으로 점수를 더하지 않습니다.
	 * 키워드·의미라는 서로 다른 검색 신호는 위에서 RRF로 합치지만, 여기서는 자료의 중복만 생길 수 있습니다.
	 */
	static List<Hit> mergeSources(List<Hit> current, List<Hit> archived, Collection<LegalDoc> databaseDocs, int k, int rrfK) {
		Map<String, Long> ids = new LinkedHashMap<>();
		Map<Long, Hit> byId = new LinkedHashMap<>();
		List<List<Long>> rankings = new ArrayList<>();
		for (List<Hit> source : List.of(current, archived)) {
			List<Long> ranking = new ArrayList<>();
			for (Hit hit : source) {
				String key = LegalCitations.keyOfRef(hit.doc().getRef());
				long id = ids.computeIfAbsent(key, ignored -> (long) ids.size());
				byId.putIfAbsent(id, hit);
				if (!ranking.contains(id)) ranking.add(id);
			}
			rankings.add(ranking);
		}
		// DB 조문이 검색 문턱 아래에 있어도 과거 보관본으로 덮어쓰지 않습니다.
		for (LegalDoc doc : databaseDocs) {
			Long id = ids.get(LegalCitations.keyOfRef(doc.getRef()));
			if (id != null && byId.get(id).doc().getDocId() < 0)
				byId.put(id, new Hit(doc, byId.get(id).score(), null, null));
		}
		Map<Long, Hit> selected = new LinkedHashMap<>();
		// 사용자가 지정한 조문·기존 특례는 최우선으로 유지합니다.
		for (Hit hit : archived) if (hit.score() == 1) {
			long id = ids.get(LegalCitations.keyOfRef(hit.doc().getRef()));
			Hit preferred = byId.get(id);
			selected.putIfAbsent(id, new Hit(preferred.doc(), 1, preferred.sparse(), preferred.dense()));
		}
		Map<Long, Integer> bestRanks = new LinkedHashMap<>();
		for (List<Long> ranking : rankings)
			for (int i = 0; i < ranking.size(); i++) bestRanks.merge(ranking.get(i), i + 1, Math::min);
		bestRanks.entrySet().stream().sorted(Map.Entry.comparingByValue()).forEach(entry -> {
			Hit hit = byId.get(entry.getKey());
			selected.putIfAbsent(entry.getKey(), new Hit(hit.doc(), 1.0 / (rrfK + entry.getValue()), hit.sparse(), hit.dense()));
		});
		return selected.values().stream().limit(k).toList();
	}

	/** 재선별 전 후보. Tool의 400자 요약보다 넉넉한 본문을 전달합니다. */
	public List<Map<String, Object>> candidates(String query, int k) {
		return search(query, k, Mode.HYBRID).hits().stream().map(h -> view(h, 2400)).toList();
	}

	/** 의미 검색을 돌렸으면 양쪽 모두에 걸려야 하고, 못 돌렸으면(임베딩 꺼짐) 키워드 점수가 높아야 합니다. */
	private boolean passesStrict(Double sparse, Double dense, boolean denseRan) {
		if (sparse == null) return false;
		return denseRan ? dense != null : sparse >= strictSparseMin;
	}

	/** 판사 · 변호사 Tool 응답 - 하이브리드 상위 k 개 조문 (본문은 앞 400자) */
	public Map<String, Object> toolResult(String query, int k) {
		Result r = search(query, k, Mode.HYBRID);
		return response(query, r.hits().stream().map(h -> view(h, 400)).toList());
	}

	public static Map<String, Object> response(String query, List<Map<String, Object>> laws) {
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("query", query);
		m.put("laws", laws);
		m.put("note", laws.isEmpty() ? "관련 조문을 찾지 못했습니다. 법령을 인용하지 마세요."
				: "자료 시점과 요지 표시를 확인하세요. 2025.08 보관본은 일부 항목이 생략될 수 있으므로 현행 여부를 원문에서 확인하도록 안내하세요. 이 사건에 실제로 들어맞는 조문만 '법령명 제N조' 형태로 인용하세요. 생활 분쟁이므로 법적 판단이 아니라 '취지' 참고입니다.");
		return m;
	}

	/** Tool · API 응답용 - 본문은 앞부분만 (프롬프트 길이) */
	public List<Map<String, Object>> ideaEvidence(String facts) {
		if (archive.size() == 0 || !LegalArchive.concernsIdea(facts)) return List.of();
		Map<String, Object> law = view(new Hit(archive.ideaClause(), 1, null, null), 400);
		law.put("plain", "아이디어를 전했다는 사실만으로 거래 협의였다고 단정할 수 없습니다. 전달 목적과 실제 사용 경위를 확인해야 합니다.");
		return List.of(law);
	}

	public static Map<String, Object> view(Hit h, int maxChars) {
		LegalDoc d = h.doc();
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("ref", d.getRef());
		m.put("title", d.getTitle());
		String chapter = CivilCodeChapters.of(d.getRef());
		if (chapter != null) m.put("chapter", chapter);
		String content = d.getContent();
		m.put("content", content.length() <= maxChars ? content : content.substring(0, maxChars) + "…");
		m.put("url", d.getUrl());
		m.put("score", Math.round(h.score() * 10000) / 10000.0);
		if (h.sparse() != null) m.put("keywordScore", Math.round(h.sparse() * 1000) / 1000.0);
		if (h.dense() != null) m.put("semanticScore", Math.round(h.dense() * 1000) / 1000.0);
		return m;
	}

	/**
	 * 글 속에 나온 "민법 제613조" 같은 인용 중 색인에 실제로 있는 조문만 - 상담 말풍선 아래 근거 칩.
	 * 없는 조문(모델이 지어낸 번호)은 칩을 붙이지 않습니다.
	 */
	public List<Map<String, Object>> mentionedIn(String text) {
		if (text == null || text.isBlank()) return List.of();
		Index idx = index;
		Map<String, LegalDoc> byKey = new LinkedHashMap<>();
		idx.docs().values().forEach(d -> byKey.putIfAbsent(LegalCitations.keyOfRef(d.getRef()), d));
		Set<String> names = lawNames();
		Map<String, Map<String, Object>> out = new LinkedHashMap<>();
		for (LegalCitations.Citation c : LegalCitations.extract(LegalArchive.expandName(text), names)) {
			LegalDoc d = byKey.getOrDefault(c.key(), archive.find(c.key()));
			if (d == null || out.containsKey(c.key())) continue;
			if (archive.size() > 0 && LegalArchive.IDEA_REF.equals(d.getRef()) && text.contains("차목")) d = archive.ideaClause();
			Map<String, Object> m = new LinkedHashMap<>();
			String ref = c.law() + " 제" + c.article() + "조";
			m.put("ref", ref);
			m.put("title", d.getTitle());
			String chapter = CivilCodeChapters.of(ref);
			if (chapter != null) m.put("plain", chapter);
			m.put("url", d.getUrl());
			out.put(c.key(), m);
		}
		return List.copyOf(out.values());
	}

	/** 색인에 있는 법령 이름 (인용 검증용) */
	public Set<String> lawNames() {
		Set<String> names = new TreeSet<>(archive.names());
		index.docs().values().forEach(d -> names.add(d.getLawName()));
		names.add("민법");
		return names;
	}

	public Map<String, Object> status() {
		Index idx = index;
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("documents", idx.docs().size() + archive.size());
		m.put("archiveDocuments", archive.size());
		m.put("archiveVersion", LegalArchive.VERSION);
		m.put("databaseDocuments", idx.docs().size());
		m.put("embedded", idx.denseDocs().size());
		m.put("embeddingModel", idx.embeddingModel());
		m.put("embeddingAvailable", embeddings.isAvailable());
		m.put("laws", lawNames());
		return m;
	}

	/**
	 * 색인 · 임베딩에 넣는 글 - 인용 표기 · 제목 · 본문에 AI 상황 설명을 덧붙입니다.
	 * 법령 문장은 "사용대차", "공작물" 처럼 일상어와 멀어서, "빌려준 우산", "윗집 발망치" 같은 질의가 닿도록 하는 다리입니다.
	 * 상황 설명은 찾는 데만 쓰고, 근거로 보여 주는 것은 언제나 법령 본문입니다.
	 */
	public static String indexText(LegalDoc d) {
		String base = d.getRef() + " (" + nullToEmpty(d.getTitle()) + ")\n" + d.getContent();
		return d.getGloss() == null || d.getGloss().isBlank() ? base : base + "\n[일상 상황] " + d.getGloss();
	}

	/** 질의 토큰 - 엄격 모드면 군말 어절(과 그 2-gram)을 뺍니다. 색인 쪽 토큰은 그대로입니다. */
	static List<String> queryTokens(String query, boolean strict) {
		if (!strict) return sparseTokens(query);
		List<String> out = new ArrayList<>();
		for (String t : KoreanTokenizer.tokenize(query)) {
			if (QUERY_FILLERS.stream().anyMatch(t::startsWith)) continue;
			out.add(t);
			if (t.length() >= 3) for (int i = 0; i + 2 <= t.length(); i++) out.add("#" + t.substring(i, i + 2));
		}
		return out;
	}

	/** 어절 토큰 + 3글자 이상 어절의 글자 2-gram */
	static List<String> sparseTokens(String text) {
		List<String> out = new ArrayList<>();
		for (String t : KoreanTokenizer.tokenize(text)) {
			out.add(t);
			if (t.length() >= 3) for (int i = 0; i + 2 <= t.length(); i++) out.add("#" + t.substring(i, i + 2));
		}
		return out;
	}

	/** "법령ID:조문[:항[:호]]" → "법령ID:조문" */
	static String articleKey(String sourceKey) {
		String[] p = sourceKey.split(":");
		return p.length < 2 ? sourceKey : p[0] + ":" + p[1];
	}

	private static Map<String, Double> idf(Index idx) {
		return idx.idf();
	}

	private static String nullToEmpty(String s) {
		return s == null ? "" : s;
	}

	/** 테스트 · 배치용 - 색인을 직접 넣음 */
	void replaceIndex(Collection<LegalDoc> rows, String model) {
		index = build(new ArrayList<>(rows), model);
	}
}
