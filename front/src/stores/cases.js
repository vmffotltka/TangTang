import { defineStore } from "pinia";
import http from "@/api/http";
import { getPublicCases } from "@/api/cases";

/** 목록 캐시 키 - 빈 값은 빼고 이름순으로 정렬해 같은 조건이면 같은 키가 됩니다. */
const keyOf = (params = {}) =>
  JSON.stringify(
    Object.entries(params)
      .filter(([, v]) => v !== "" && v != null)
      .sort(([a], [b]) => a.localeCompare(b)),
  );

/**
 * 사건(도메인 데이터) 전역 상태 - 목록 · 상세 캐시와 접수 · 수정 · 취하(F1301 ~ F1304).
 * 화면을 오가도 마지막으로 본 목록 · 사건을 바로 보여 주고(뒤에서 새로 불러옴),
 * 수정 · 취하하면 캐시를 고쳐 목록과 법정 화면에 즉시 반영합니다.
 */
export const useCasesStore = defineStore("cases", {
  state: () => ({
    generation: 0,
    lists: {}, // 조회 조건 키 → { items, page, size, total }
    details: {}, // caseId → GET /cases/{id} 응답 { case, statements, arguments, mySide, ... }
  }),
  getters: {
    listFor: (s) => (params) => s.lists[keyOf(params)] || null,
    detailOf: (s) => (id) => s.details[id] || null,
  },
  actions: {
    clear() {
      this.generation++;
      this.lists = {};
      this.details = {};
    },
    async fetchList(params) {
      const generation = this.generation;
      const res = await getPublicCases(params);
      if (generation === this.generation) this.lists[keyOf(params)] = res;
      return res;
    },
    async fetchCase(id) {
      const generation = this.generation;
      const res = await http.get(`/cases/${id}`);
      if (generation === this.generation) this.details[id] = res;
      return res;
    },
    /** 사건 접수 - 새 사건이 목록 맨 앞에 보이도록 목록 캐시를 비웁니다. */
    async file(form) {
      const created = await http.post("/cases", form);
      this.lists = {};
      return created;
    },
    /** 사건 정보 수정 - 상세를 다시 받아 법정 화면에 바로 반영합니다. */
    async update(id, form) {
      await http.put(`/cases/${id}`, form);
      this.lists = {};
      return this.fetchCase(id);
    },
    /** 사건 취하 - 상세 캐시를 지우고 캐시된 목록에서도 바로 뺍니다. */
    async withdraw(id) {
      await http.delete(`/cases/${id}`);
      delete this.details[id];
      for (const list of Object.values(this.lists)) {
        const before = list?.items?.length ?? 0;
        if (!before) continue;
        list.items = list.items.filter((c) => c.caseId !== Number(id));
        list.total -= before - list.items.length;
      }
    },
  },
});
