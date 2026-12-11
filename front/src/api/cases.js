import http from "./http";

// PUBLIC is the existing server's published news-case type. Do not mix participant cases into discovery.
export const ACTIVE_STATUSES = [
  "FILED",
  "CONSULTING",
  "ARGUING",
  "DELIBERATING",
  "JUDGING",
  "RECESS",
];
export async function getPublicPreview(limit = 3) {
  const result = await http.get("/cases", {
    params: { type: "PUBLIC", size: limit, page: 1, sort: "latest" },
  });
  return result.items || [];
}
export async function getPublicCases(params = {}) {
  if (!["ACTIVE", "ENDED"].includes(params.status))
    return http.get("/cases", { params: { ...params, type: "PUBLIC" } });
  // Merge individually paginated server statuses without treating private cases as public.
  const page = Math.max(1, Number(params.page) || 1);
  const size = Math.min(50, Math.max(1, Number(params.size) || 12));
  const needed = page * size;
  const batchSize = Math.min(50, needed);
  const groups = await Promise.all(
    (params.status === "ENDED" ? ["SENTENCED", "CLOSED"] : ACTIVE_STATUSES).map(
      async (status) => {
        const first = await http.get("/cases", {
          params: {
            ...params,
            type: "PUBLIC",
            status,
            page: 1,
            size: batchSize,
          },
        });
        const pages = Math.ceil(Math.min(needed, first.total) / batchSize);
        const rest = await Promise.all(
          Array.from({ length: Math.max(0, pages - 1) }, (_, i) =>
            http.get("/cases", {
              params: {
                ...params,
                type: "PUBLIC",
                status,
                page: i + 2,
                size: batchSize,
              },
            }),
          ),
        );
        return {
          total: first.total,
          items: [first, ...rest].flatMap((r) => r.items),
        };
      },
    ),
  );
  const items = groups
    .flatMap((g) => g.items)
    .sort(
      (a, b) =>
        (params.sort === "popular"
          ? Number(b.wilsonScore || 0) - Number(a.wilsonScore || 0)
          : 0) || b.caseId - a.caseId,
    );
  return {
    items: items.slice((page - 1) * size, page * size),
    total: groups.reduce((n, g) => n + g.total, 0),
    page,
    size,
  };
}
export async function getMyCases() {
  const page = await http.get("/members/me");
  return page.cases || [];
}
export function caseDestination(c, mine = false) {
  if (c.type === "CONSULT") return `/consultations/${c.caseId}`;
  if (c.status === "SENTENCED") return `/cases/${c.caseId}/verdict`;
  if (mine && c.status === "CLOSED") return `/cases/${c.caseId}/room`;
  if (mine && ["FILED", "CONSULTING"].includes(c.status))
    return `/cases/${c.caseId}/room`;
  return `/cases/${c.caseId}`;
}
export function caseAction(c) {
  if (c.type === "CONSULT")
    return c.status === "CLOSED" ? "상담 기록 보기" : "상담 이어가기";
  if (c.status === "CLOSED") return "재판 기록 보기";
  if (c.status === "SENTENCED") return "판결문 보기";
  if (["FILED", "CONSULTING"].includes(c.status)) return "준비 이어가기";
  return "재판 입장하기";
}
