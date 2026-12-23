"""Summarize two production-code retrieval runs without external API calls.

Usage: python3 docs/rag/compare_retrieval.py BASELINE.json UPDATED.json OUTPUT.json
"""
import json
import math
import re
import statistics
import sys
from pathlib import Path


def article_key(ref):
    match = re.match(r'(.*?)\s*제\s*(\d+)\s*조(?:\s*의\s*(\d+))?', ref)
    if not match:
        return re.sub(r'\s+', '', ref)
    return re.sub(r'\s+', '', match[1] + '제' + match[2] + '조' + ('의' + match[3] if match[3] else ''))


def rank(row, mode, k):
    for i, hit in enumerate(row[mode]['top'+str(k)]):
        if any(article_key(hit['ref']) == article_key(expected) if '제' in expected
               else hit['ref'].startswith(expected) for expected in row['expected']):
            return i+1
    return None


def summary(report, mode):
    out = {}
    for group in ['dev', 'holdout', 'archive', 'positive', 'negative']:
        rows = [q for q in report['queries'] if (not q['negative'] if group == 'positive' else q['group'] == group)]
        stats = {'n': len(rows)}
        if group == 'negative':
            stats['shown@3'] = sum(bool(q[mode]['top3']) for q in rows)
        else:
            for k in (1, 3, 5, 20):
                ranks = [rank(q, mode, 3 if k == 1 else k) for q in rows]
                stats[f'hit@{k}'] = sum(r is not None and r <= k for r in ranks)
                if k != 1:
                    stats[f'MRR@{k}'] = round(sum(1/r if r else 0 for r in ranks)/len(rows), 6)
        out[group] = stats
    for k in (3, 5, 20):
        samples = sorted(t for q in report['queries'] for t in q[mode]['ms'+str(k)])
        out[f'latency@{k}'] = dict(samples=len(samples), p50_ms=round(statistics.median(samples), 4),
                                  p95_ms=round(samples[math.ceil(len(samples)*.95)-1], 4))
    return out


before, after = (json.loads(Path(p).read_text()) for p in sys.argv[1:3])
assert before['metadata'] == after['metadata'], 'Use the identical frozen fixture for both revisions'
assert before['status']['archiveDocuments'] == after['status']['archiveDocuments'] == 14163
assert [q['id'] for q in before['queries']] == [q['id'] for q in after['queries']]
result = dict(metadata=before['metadata'], status=after['status'], timingNote=after['timingNote'],
              baselineRevision='6fed27458ec255406af429e253143f4e829614a8',
              reranking='Not measured with a live model. External transmission declined; deterministic unit/integration tests only.',
              baseline={mode: summary(before, mode) for mode in ['hybrid', 'sparse']},
              updated={mode: summary(after, mode) for mode in ['hybrid', 'sparse']}, cases=[])
for a, b in zip(before['queries'], after['queries']):
    row = {key: a[key] for key in ['id', 'group', 'query', 'expected', 'negative']}
    for name, data in [('baseline', a), ('updated', b)]:
        row[name] = {f'top{k}': [h['ref'] for h in data['hybrid'][f'top{k}']] for k in (3, 5, 20)}
        row[name]['rank@3'] = rank(data, 'hybrid', 3)
        row[name]['rank@20'] = rank(data, 'hybrid', 20)
    result['cases'].append(row)
Path(sys.argv[3]).write_text(json.dumps(result, ensure_ascii=False, indent=2)+'\n')
for name in ['baseline', 'updated']:
    print(name, json.dumps(result[name]['hybrid'], ensure_ascii=False))
