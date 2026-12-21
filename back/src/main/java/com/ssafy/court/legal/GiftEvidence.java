package com.ssafy.court.legal;

import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;

import com.ssafy.court.domain.LegalDoc;

/** 선물 재판매 다툼에 한해 제공하는 국가법령정보센터 자료 요지. 판결의 적용 범위까지 함께 건넵니다. */
public final class GiftEvidence {

	private GiftEvidence() {
	}

	public static final String NUMBER = "2010다5878";
	public static final Map<String, Object> RULING = Map.of(
			"type", "COURT", "caseNo", NUMBER, "title", "대법원 2010. 5. 27. 선고 · 구상금",
			"plain", "증여 부동산의 상속세 부담을 다룬 판결입니다. 별도 의무를 주장하는 쪽이 말이나 행동으로 합의가 이뤄졌음을 증명해야 합니다. 선물 재판매를 직접 판단한 사건은 아닙니다.",
			"url", "https://law.go.kr/LSW/precInfoP.do?precSeq=144219");

	private static final Pattern RESALE = Pattern.compile("판매|팔[았아려고자기면다린음]|판(?:거|것|애인|사람|쪽|후|행동|선물)|되팔|처분|리셀|매각|내다판|중고로판|당근에판|마켓에판");
	private static final List<LegalDoc> ARTICLES = List.of(
			article(211, "소유권의 내용", "소유자는 법률이 허용하는 범위에서 물건을 사용하고 수익을 얻거나 처분할 수 있습니다."),
			article(554, "증여의 의의", "한쪽이 대가 없이 재산을 주겠다고 하고 상대가 받아들이면 증여가 성립합니다."),
			article(188, "동산물권양도의 효력", "물건의 소유권을 넘기려면 원칙적으로 인도가 필요합니다. 이미 상대가 점유 중이면 의사표시로 충분합니다."),
			article(559, "증여자의 담보책임 제1항", "증여자는 원칙적으로 하자에 책임지지 않지만, 하자를 알면서 알리지 않았다면 예외입니다. 사용감만으로 하자를 단정할 수 없습니다."),
			article(558, "해제와 이행완료부분", "민법 제555조부터 제557조까지의 사유로 증여를 해제해도 이미 이행한 부분에는 영향이 없습니다."));

	public static boolean matches(String text) {
		String compact = text.replaceAll("\\s+", "");
		return (compact.contains("선물") || compact.contains("증여")) && RESALE.matcher(compact).find();
	}

	private static LegalDoc article(long number, String title, String content) {
		String ref = "제" + number + "조";
		return LegalDoc.builder().docId(-number).lawName("민법").ref("민법 " + ref).title(title + " (요지)")
				.content(content).url("https://www.law.go.kr/법령/민법/" + ref).build();
	}

	static List<LegalDoc> articles() {
		return ARTICLES;
	}

	public static List<Map<String, Object>> laws() {
		return ARTICLES.stream().map(d -> Map.<String, Object>of("ref", d.getRef(), "title", d.getTitle(),
				"content", d.getContent(), "plain", d.getContent(), "url", d.getUrl())).toList();
	}
}
