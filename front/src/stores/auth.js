import { defineStore } from "pinia";
import http, { TOKEN_KEY } from "@/api/http";

import { useCasesStore } from "@/stores/cases";

const MEMBER_KEY = "court.member";
function cachedMember() {
  try {
    return JSON.parse(localStorage.getItem(MEMBER_KEY) || "null");
  } catch {
    localStorage.removeItem(MEMBER_KEY);
    return null;
  }
}

function cached(key, fallback = null) {
  try {
    return JSON.parse(localStorage.getItem(key) || "null") || fallback;
  } catch {
    localStorage.removeItem(key);
    return fallback;
  }
}

export const useAuthStore = defineStore("auth", {
  state: () => ({
    token: localStorage.getItem(TOKEN_KEY),
    member: cachedMember(),
    access: cached("court.access"),
    entries: cached("court.entries", []),
  }),
  getters: {
    loggedIn: (s) => !!s.token,
    isAdmin: (s) => s.member?.role === "ADMIN",
    isGuest: (s) =>
      s.member?.accountType === "GUEST" || s.member?.guest === true,
  },
  actions: {
    joinPublicCase(id) {
      return this.joinGuest(`/cases/${id}/jurors`);
    },
    joinBoard(id) {
      return this.joinGuest(`/boards/${id}/commenters`);
    },
    async joinGuest(path) {
      if (this.loggedIn) return true;
      const result = await http.post(path);
      if (this.loggedIn) return false;
      this.save(result.accessToken, result.member);
      return true;
    },
    async login(email, password) {
      const res = await http.post(
        "/auth/login",
        { email, password },
        { skipAuthReset: true },
      );
      this.save(res.accessToken, res.member);
    },
    saveAccess(result) {
      this.save(result.accessToken, result.member);
      this.access = { ...result.access, caseNo: result.case.caseNo };
      localStorage.setItem("court.access", JSON.stringify(this.access));
      this.entries = [
        this.access,
        ...this.entries.filter(
          (e) => e.entryNumber !== this.access.entryNumber,
        ),
      ].slice(0, 12);
      localStorage.setItem("court.entries", JSON.stringify(this.entries));
      return result;
    },
    async enter(entryNumber, pin) {
      return this.saveAccess(
        await http.post(
          "/access/login",
          { entryNumber, pin },
          { skipAuthReset: true },
        ),
      );
    },
    async createCase(form) {
      return this.saveAccess(
        await http.post("/access/cases", form, { skipAuthReset: true }),
      );
    },
    async createConsultation(form) {
      return this.saveAccess(
        await http.post("/access/consultations", form, { skipAuthReset: true }),
      );
    },
    forgetCase(caseId) {
      this.entries = this.entries.filter(
        (e) => String(e.caseId) !== String(caseId),
      );
      localStorage.setItem("court.entries", JSON.stringify(this.entries));
      if (String(this.access?.caseId) === String(caseId)) {
        if (this.isGuest) this.clear();
        else {
          this.access = null;
          localStorage.removeItem("court.access");
        }
      }
    },
    async joinCase(code, pin) {
      return this.saveAccess(
        await http.post(
          `/access/invites/${encodeURIComponent(code)}`,
          { pin },
          { skipAuthReset: true },
        ),
      );
    },
    async loadAccess() {
      const access = await http.get("/access/me");
      this.access = access.entryNumber ? access : null;
      if (this.access)
        localStorage.setItem("court.access", JSON.stringify(this.access));
      else localStorage.removeItem("court.access");
    },
    async signup(form) {
      await http.post("/members", form);
      await this.login(form.email, form.password);
    },
    async logout() {
      try {
        if (this.token) await http.post("/auth/logout");
      } finally {
        this.clear();
      }
    },
    save(token, member) {
      useCasesStore().clear();
      this.access = null;
      localStorage.removeItem("court.access");
      this.token = token;
      this.member = member;
      localStorage.setItem(TOKEN_KEY, token);
      localStorage.setItem(MEMBER_KEY, JSON.stringify(member));
    },
    setMember(member) {
      this.member = member;
      localStorage.setItem(MEMBER_KEY, JSON.stringify(member));
    },
    clear() {
      useCasesStore().clear();
      this.token = null;
      this.member = null;
      this.access = null;
      localStorage.removeItem("court.access");
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(MEMBER_KEY);
    },
  },
});
