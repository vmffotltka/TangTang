"""법령 검색 평가 - 백엔드를 띄운 뒤: python eval.py queries_dev.py [v]
질의마다 sparse / dense / hybrid 상위 10개에서 기대 조문의 순위를 보고 hit@1 · hit@3 · MRR@10 을 냅니다.
NEG 는 말뭉치에 맞는 조문이 없는 질의입니다 (결과가 비거나 점수가 낮아야 함)."""
import json, sys, urllib.request, urllib.parse, runpy
sys.stdout.reconfigure(encoding='utf-8')
B = "http://localhost:8080/api/legal/search"
ns = runpy.run_path(sys.argv[1]); Q, NEG = ns["Q"], ns["NEG"]
verbose = len(sys.argv) > 2
def get(q, mode, k=10):
    return json.loads(urllib.request.urlopen(B + "?" + urllib.parse.urlencode({"q": q, "k": k, "mode": mode})).read().decode())
for mode in ["sparse", "dense", "hybrid"]:
    h1 = h3 = 0; mrr = 0; lines = []
    for q, exp in Q:
        items = get(q, mode)["items"]
        rank = next((i + 1 for i, it in enumerate(items) if any(e in it["ref"] for e in exp)), None)
        h1 += rank == 1; h3 += bool(rank and rank <= 3); mrr += 1 / rank if rank else 0
        lines.append(f"  {'O' if rank and rank<=3 else 'X'} r={rank} {q[:24]} | " + " / ".join(f"{it['ref']}({it.get('semanticScore','-')},{it.get('keywordScore','-')})" for it in items[:3]))
    n = len(Q)
    print(f"{mode:7s} hit@1 {h1}/{n}  hit@3 {h3}/{n}  MRR@10 {mrr/n:.3f}")
    if verbose: print("\n".join(lines))
    for q in NEG:
        items = get(q, mode)["items"]
        print(f"  NEG {q[:20]} | " + (" / ".join(f"{it['ref']}({it.get('semanticScore','-')},{it.get('keywordScore','-')})" for it in items[:2]) or "(없음)"))
