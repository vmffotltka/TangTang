package com.ssafy.court.algorithm;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.function.Supplier;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;

/**
 * 알고리즘 성능 테스트 - 기획서 9장 "복잡도와 성능 테스트" 계획을 더미 데이터로 재현합니다.
 * 결과는 target/algorithm-benchmark.md 에 표로 남기고, docs/ALGORITHM_REPORT.md 에 옮겨 적습니다.
 * 시간은 기계마다 달라서 검증(assert)은 결과의 성질(순위, 점수 차, 정확도)만 봅니다.
 */
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class AlgorithmPerformanceTest {

	private static final long SEED = 20261210L;
	private static final StringBuilder REPORT = new StringBuilder("# 알고리즘 성능 테스트 결과\n\n");

	@AfterAll
	static void writeReport() throws IOException {
		Path out = Path.of("target", "algorithm-benchmark.md");
		Files.createDirectories(out.getParent());
		Files.writeString(out, REPORT.toString());
		System.out.println(REPORT);
	}

	// ------------------------------------------------------------------ 1. Wilson score

	record CaseStat(int id, int up, int total) {
		double ratio() { return total == 0 ? 0 : (double) up / total; }
	}

	@Test
	@Order(1)
	void wilson_1만건_정렬_비교와_속도() {
		Random r = new Random(SEED);
		List<CaseStat> cases = dummyCases(10_000, r);

		List<CaseStat> byRatio = cases.stream().sorted(Comparator.comparingDouble(CaseStat::ratio).reversed()).limit(20).toList();
		List<CaseStat> byCount = cases.stream().sorted(Comparator.comparingInt(CaseStat::up).reversed()).limit(20).toList();
		List<CaseStat> byWilson = cases.stream()
				.sorted(Comparator.comparingDouble((CaseStat c) -> WilsonScore.lowerBound(c.up(), c.total())).reversed()).limit(20).toList();

		long fewRatio = byRatio.stream().filter(c -> c.total() < 10).count();
		long fewWilson = byWilson.stream().filter(c -> c.total() < 10).count();
		double minRatioCount = byCount.stream().mapToDouble(CaseStat::ratio).min().orElse(0);
		double minRatioWilson = byWilson.stream().mapToDouble(CaseStat::ratio).min().orElse(0);

		REPORT.append("## 1. Wilson score - 인기 사건 정렬 (더미 사건 10,000건)\n\n")
				.append("| 정렬 기준 | 상위 20건 중 표 10개 미만 | 상위 20건의 최저 추천 비율 | 상위 20건 평균 표 수 |\n|---|---|---|---|\n")
				.append(row("추천 비율(p̂)", fewRatio + "건", pct(byRatio.stream().mapToDouble(CaseStat::ratio).min().orElse(0)), avgTotal(byRatio)))
				.append(row("추천 수", byCount.stream().filter(c -> c.total() < 10).count() + "건", pct(minRatioCount), avgTotal(byCount)))
				.append(row("Wilson 하한", fewWilson + "건", pct(minRatioWilson), avgTotal(byWilson)))
				.append('\n');

		REPORT.append("| 사건 수 N | 전체 점수 계산 | 상위 20건 정렬 |\n|---|---|---|\n");
		for (int n : new int[] { 1_000, 10_000, 100_000 }) {
			List<CaseStat> data = dummyCases(n, new Random(SEED + n));
			double score = timeMs(() -> {
				double s = 0;
				for (CaseStat c : data) s += WilsonScore.lowerBound(c.up(), c.total());
				return s;
			});
			double top = timeMs(() -> data.stream()
					.sorted(Comparator.comparingDouble((CaseStat c) -> WilsonScore.lowerBound(c.up(), c.total())).reversed()).limit(20).toList());
			REPORT.append(row(fmt(n), ms(score), ms(top)));
		}
		REPORT.append("\n사건 하나의 점수 갱신은 표 수와 관계없이 O(1)이고, 서비스에서는 `wilson_score` 컬럼 인덱스로 상위 k건을 읽어 O(log N + k)입니다. 위 표의 정렬 시간은 인덱스가 없을 때의 O(N log N) 비교용입니다.\n\n");

		// 비율 정렬은 표 몇 개짜리 사건이 위를 차지하고, Wilson 은 그런 사건을 내립니다.
		assertThat(fewRatio).isGreaterThan(10);
		assertThat(fewWilson).isZero();
		// 추천 수 정렬은 비율이 낮은 대형 사건도 올리지만 Wilson 은 비율도 높게 유지합니다.
		assertThat(minRatioWilson).isGreaterThan(minRatioCount);
	}

	/** 표 수는 대부분 적고 일부만 많은 긴 꼬리 분포, 사건마다 "진짜 호감도"가 다릅니다. */
	private static List<CaseStat> dummyCases(int n, Random r) {
		List<CaseStat> list = new ArrayList<>(n);
		for (int i = 0; i < n; i++) {
			int total = (int) Math.min(5_000, Math.floor(Math.exp(r.nextDouble() * 7.5))); // 1 ~ 약 1,800
			double p = Math.min(0.98, Math.max(0.02, 0.55 + r.nextGaussian() * 0.18));
			int up = 0;
			for (int k = 0; k < total; k++) if (r.nextDouble() < p) up++;
			list.add(new CaseStat(i, up, total));
		}
		return list;
	}

	// ------------------------------------------------------------------ 2. Elo

	@Test
	@Order(2)
	void elo_배심원_1000명_성향별_점수가_갈라진다() {
		Random r = new Random(SEED);
		int jurors = 1_000;
		int[] rating = new int[jurors];
		Arrays.fill(rating, EloRating.INITIAL);
		// 앞 500명: 다수 의견을 80% 맞히는 "논리형", 뒤 500명: 50% 확률로 고르는 "무작위형"
		double[] skill = new double[jurors];
		for (int i = 0; i < jurors; i++) skill[i] = i < jurors / 2 ? 0.8 : 0.5;

		REPORT.append("## 2. Elo - 배심원 논리력 점수 (더미 배심원 1,000명)\n\n")
				.append("논리형 500명은 배심원 다수 의견과 같은 표를 80% 확률로, 무작위형 500명은 50% 확률로 던집니다. 사건마다 배심원 50명을 무작위로 뽑고, 원고 득표율은 사건마다 다르게 둡니다.\n\n")
				.append("| 정산한 사건 수 | 논리형 평균 | 무작위형 평균 | 차이 | 상위 100명 중 논리형 |\n|---|---|---|---|---|\n");

		int m = 50;
		int cases = 2_000;
		int firstSplit = -1;
		long start = System.nanoTime();
		for (int c = 1; c <= cases; c++) {
			double p = Math.min(0.95, Math.max(0.05, 0.5 + r.nextGaussian() * 0.2));
			double difficulty = EloRating.difficulty(p);
			for (int k = 0; k < m; k++) {
				int j = r.nextInt(jurors);
				boolean correct = r.nextDouble() < skill[j];
				rating[j] = EloRating.update(rating[j], difficulty, correct);
			}
			double gap = mean(rating, 0, jurors / 2) - mean(rating, jurors / 2, jurors);
			if (firstSplit < 0 && gap >= 100) firstSplit = c;
			if (c == 50 || c == 100 || c == 200 || c == 500 || c == 1_000 || c == 2_000) {
				REPORT.append(row(fmt(c) + "건 (배심원 1인당 약 " + Math.round(c * m / (double) jurors) + "표)",
						Math.round(mean(rating, 0, jurors / 2)) + "", Math.round(mean(rating, jurors / 2, jurors)) + "",
						Math.round(gap) + "", topSkilled(rating, 100) + "명"));
			}
		}
		double totalMs = (System.nanoTime() - start) / 1e6;
		REPORT.append("\n두 집단의 평균 차이가 100점을 처음 넘은 시점: **").append(firstSplit).append("건째** (배심원 1인당 약 ")
				.append(Math.round(firstSplit * m / (double) jurors)).append("표).\n")
				.append("사건 하나의 정산은 투표한 배심원 수 m에 대해 O(m)입니다. 사건 ").append(fmt(cases)).append("건 × 50표 = ")
				.append(fmt(cases * m)).append("회 갱신에 ").append(ms(totalMs)).append(" 걸렸습니다.\n\n");

		assertThat(firstSplit).isPositive();
		assertThat(mean(rating, 0, jurors / 2)).isGreaterThan(mean(rating, jurors / 2, jurors) + 100);
		assertThat(topSkilled(rating, 100)).isGreaterThan(80);
	}

	private static double mean(int[] a, int from, int to) {
		long s = 0;
		for (int i = from; i < to; i++) s += a[i];
		return (double) s / (to - from);
	}

	private static int topSkilled(int[] rating, int k) {
		Integer[] idx = new Integer[rating.length];
		for (int i = 0; i < idx.length; i++) idx[i] = i;
		Arrays.sort(idx, (x, y) -> Integer.compare(rating[y], rating[x]));
		int n = 0;
		for (int i = 0; i < k; i++) if (idx[i] < rating.length / 2) n++;
		return n;
	}

	// ------------------------------------------------------------------ 3. TF-IDF

	private static final String[] CATEGORIES = { "생활", "직장", "연애", "가족", "음식", "금전", "이웃", "친구" };

	record Corpus(List<List<String>> tokens, int[] category, List<TfIdf.Doc> docs, Map<String, Double> idf) {
	}

	@Test
	@Order(3)
	void tfidf_판례_1천건_1만건_속도와_top3_정확도() {
		REPORT.append("## 3. TF-IDF + 코사인 유사도 - 유사 판례 검색\n\n")
				.append("분야 8개마다 고유 단어 60개, 전체 공통 단어 300개로 판례를 만들고(문서당 14단어), 판례 하나에서 단어 5개를 뽑고 다른 단어 3개를 섞어 질의를 만듭니다. 그 판례가 상위 3건 안에 들면 정답입니다. 질의 500개의 평균입니다.\n\n")
				.append("| 판례 수 N | 분야 필터 | 후보 수 | Top-3 정확도 | 질의 1건 평균 | 힙 대신 전체 정렬 |\n|---|---|---|---|---|---|\n");

		double[] acc = new double[4];
		int i = 0;
		for (int n : new int[] { 1_000, 10_000 }) {
			Corpus corpus = corpus(n, new Random(SEED + n));
			for (boolean filter : new boolean[] { false, true }) {
				Random qr = new Random(SEED * 7 + n);
				int hit = 0;
				int queries = 500;
				long heapNs = 0, sortNs = 0;
				long candidates = 0;
				for (int q = 0; q < queries; q++) {
					int target = qr.nextInt(n);
					Map<String, Double> query = TfIdf.vectorize(query(corpus.tokens().get(target), corpus.category()[target], qr), corpus.idf(), 1);
					List<TfIdf.Doc> pool = filter
							? corpus.docs().stream().filter(d -> corpus.category()[(int) d.id()] == corpus.category()[target]).toList()
							: corpus.docs();
					candidates += pool.size();
					long t0 = System.nanoTime();
					List<TfIdf.Scored> top = TfIdf.topK(query, pool, 3, 0);
					long t1 = System.nanoTime();
					fullSortTop3(query, pool);
					long t2 = System.nanoTime();
					heapNs += t1 - t0;
					sortNs += t2 - t1;
					if (top.stream().anyMatch(s -> s.id() == target)) hit++;
				}
				acc[i++] = hit / (double) queries;
				REPORT.append(row(fmt(n), filter ? "있음" : "없음", fmt((int) (candidates / queries)), pct(hit / (double) queries),
						ms(heapNs / 1e6 / queries), ms(sortNs / 1e6 / queries)));
			}
		}
		REPORT.append("\n내적은 후보 N건 × 질의 단어 q개로 O(N·q), 상위 k건은 크기 k 최소 힙으로 O(N log k)입니다. N이 10배가 되면 시간도 약 10배가 되고, 분야 필터로 후보를 1/8로 줄이면 그만큼 빨라집니다. 첫 측정은 JIT 예열 전이라 조금 느리게 나올 수 있습니다.\n\n");

		assertThat(acc[0]).isGreaterThan(0.8);
		assertThat(acc[1]).isGreaterThanOrEqualTo(acc[0]); // 분야 필터가 정확도를 떨어뜨리지 않음
		assertThat(acc[3]).isGreaterThanOrEqualTo(acc[2]);
	}

	private static Corpus corpus(int n, Random r) {
		List<List<String>> tokens = new ArrayList<>(n);
		int[] category = new int[n];
		for (int i = 0; i < n; i++) {
			int c = r.nextInt(CATEGORIES.length);
			category[i] = c;
			List<String> doc = new ArrayList<>();
			for (int k = 0; k < 7; k++) doc.add(CATEGORIES[c] + "어휘" + zipf(r, 60));
			for (int k = 0; k < 7; k++) doc.add("공통어휘" + zipf(r, 300));
			tokens.add(doc);
		}
		Map<String, Double> idf = TfIdf.inverseDocumentFrequency(tokens);
		List<TfIdf.Doc> docs = new ArrayList<>(n);
		for (int i = 0; i < n; i++) {
			Map<String, Double> v = TfIdf.vectorize(tokens.get(i), idf, 1);
			docs.add(new TfIdf.Doc(i, v, TfIdf.norm(v)));
		}
		return new Corpus(tokens, category, docs, idf);
	}

	/** 자주 쓰는 단어는 자주 나오도록 대략적인 Zipf 분포 */
	private static int zipf(Random r, int size) {
		return (int) Math.floor(Math.pow(size + 1, r.nextDouble())) - 1;
	}

	private static List<String> query(List<String> source, int category, Random r) {
		List<String> words = new ArrayList<>(new HashSet<>(source));
		StratifiedSampler.shuffle(words, r);
		List<String> q = new ArrayList<>(words.subList(0, Math.min(5, words.size())));
		for (int k = 0; k < 3; k++) q.add(r.nextBoolean() ? CATEGORIES[category] + "어휘" + zipf(r, 60) : "공통어휘" + zipf(r, 300));
		return q;
	}

	private static List<TfIdf.Scored> fullSortTop3(Map<String, Double> query, List<TfIdf.Doc> pool) {
		double qNorm = TfIdf.norm(query);
		List<TfIdf.Scored> all = new ArrayList<>(pool.size());
		for (TfIdf.Doc d : pool) all.add(new TfIdf.Scored(d.id(), TfIdf.cosine(query, qNorm, d)));
		all.sort(Comparator.comparingDouble(TfIdf.Scored::score).reversed());
		return all.subList(0, Math.min(3, all.size()));
	}

	// ------------------------------------------------------------------ 4. 층화 무작위 추출

	@Test
	@Order(4)
	void 층화추출_새사건이_첫_10표를_받기까지() {
		REPORT.append("## 4. 층화 무작위 추출 - 새 사건 노출\n\n")
				.append("심리 중인 사건 60건 중 10건을 메인에 보여 주고, 보여 준 사건은 한 번에 0~3표를 받습니다. 1시간마다 목록을 새로 뽑고, 새 사건 하나가 들어오면 가장 오래된 사건 하나가 빠집니다(72시간 동안 반복).\n\n")
				.append("| 메인 목록 방식 | 새 사건이 첫 10표까지 걸린 시간 (중앙값) | 72시간 안에 10표를 못 받은 새 사건 |\n|---|---|---|\n");

		Map<String, int[]> result = new HashMap<>();
		for (String mode : new String[] { "투표 수 많은 순", "층화 무작위 추출 (5:3:2)" }) {
			result.put(mode, simulateExposure(mode.startsWith("층화"), new Random(SEED)));
			int[] r = result.get(mode);
			REPORT.append(row(mode, r[0] < 0 ? "도달 못 함" : r[0] + "시간", r[1] + "건 / " + r[2] + "건"));
		}

		REPORT.append("\n| 사건 수 N | 층 분류 + 셔플 + 추출 |\n|---|---|\n");
		for (int n : new int[] { 1_000, 10_000, 100_000 }) {
			Random r = new Random(SEED + n);
			List<Integer> votes = new ArrayList<>(n);
			for (int i = 0; i < n; i++) votes.add((int) Math.floor(Math.exp(r.nextDouble() * 6)));
			double t = timeMs(() -> StratifiedSampler.sample(votes, v -> v, 10, new Random(1)));
			REPORT.append(row(fmt(n), ms(t)));
		}
		REPORT.append("\n층 분류와 Fisher-Yates 셔플 모두 O(N)이라 N에 비례해 늘어납니다.\n\n");

		int[] popular = result.get("투표 수 많은 순");
		int[] stratified = result.get("층화 무작위 추출 (5:3:2)");
		assertThat(stratified[1]).isLessThan(popular[1]);
		assertThat(stratified[0]).isPositive();
	}

	/** @return {첫 10표까지 걸린 시간 중앙값(못 받으면 -1), 못 받은 새 사건 수, 새 사건 수} */
	private static int[] simulateExposure(boolean stratified, Random r) {
		List<int[]> live = new ArrayList<>(); // {votes, bornHour, reachedHour}
		for (int i = 0; i < 60; i++) live.add(new int[] { 10 + r.nextInt(200), -999, -999 });
		List<int[]> born = new ArrayList<>();
		for (int hour = 0; hour < 72; hour++) {
			int[] fresh = { 0, hour, -1 };
			born.add(fresh);
			live.remove(0);
			live.add(fresh);
			List<int[]> shown = stratified
					? StratifiedSampler.sample(live, c -> c[0], 10, r)
					: live.stream().sorted(Comparator.comparingInt((int[] c) -> c[0]).reversed()).limit(10).toList();
			Set<int[]> seen = new LinkedHashSet<>(shown); // 순서를 고정해 결과가 매번 같게
			for (int[] c : seen) {
				c[0] += r.nextInt(4);
				if (c[2] == -1 && c[0] >= 10) c[2] = hour - c[1] + 1;
			}
		}
		// 마지막 24시간에 들어온 사건은 관찰 시간이 짧아 빼고 계산합니다.
		List<int[]> observed = born.subList(0, 48);
		int[] reached = observed.stream().filter(c -> c[2] > 0).mapToInt(c -> c[2]).sorted().toArray();
		int missed = (int) observed.stream().filter(c -> c[2] <= 0).count();
		int median = reached.length == 0 || missed > observed.size() / 2 ? -1 : reached[Math.min(reached.length - 1, observed.size() / 2)];
		return new int[] { median, missed, observed.size() };
	}

	// ------------------------------------------------------------------ 공통

	/** 예열 3번 뒤 7번 재서 중앙값(ms) */
	private static double timeMs(Supplier<?> work) {
		for (int i = 0; i < 3; i++) work.get();
		double[] t = new double[7];
		for (int i = 0; i < t.length; i++) {
			long s = System.nanoTime();
			work.get();
			t[i] = (System.nanoTime() - s) / 1e6;
		}
		Arrays.sort(t);
		return t[t.length / 2];
	}

	private static String row(String... cells) {
		return "| " + String.join(" | ", cells) + " |\n";
	}

	private static String fmt(int n) {
		return String.format(Locale.ROOT, "%,d", n);
	}

	private static String pct(double v) {
		return String.format(Locale.ROOT, "%.1f%%", v * 100);
	}

	private static String ms(double v) {
		return v < 1 ? String.format(Locale.ROOT, "%.3f ms", v) : String.format(Locale.ROOT, "%.1f ms", v);
	}

	private static String avgTotal(List<CaseStat> list) {
		return fmt((int) Math.round(list.stream().mapToInt(CaseStat::total).average().orElse(0))) + "표";
	}
}
