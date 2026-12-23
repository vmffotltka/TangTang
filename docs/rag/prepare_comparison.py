"""Prepare a frozen fixture for Java retrieval comparison (offline by default).

OPENAI_API_KEY (or SPRING_AI_OPENAI_API_KEY), AI_BASE_URL and AI_EMBEDDING_MODEL
are read only from the environment. Never writes credentials. Cache stays
outside version control; both revisions must use the identical cache file.
Usage: python3 docs/rag/prepare_comparison.py /private/tmp/tangtang-rag-input.json
External embedding calls require the explicit --embed flag and permission to
send the corpus and synthetic queries to the configured API.
"""
import argparse
import ast
import csv
import hashlib
import json
import os
import sys
import time
import urllib.request
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('output')
parser.add_argument('--embed', action='store_true', help='Explicitly send data to the configured embedding API')
args = parser.parse_args()
here = Path(__file__).resolve().parent
out = Path(args.output)
if out.exists():
    raise SystemExit('Cache already exists; reuse it for both revisions or choose a new path.')
corpus = here / 'legal-corpus-20261211.csv'
with corpus.open(encoding='utf-8-sig') as f:
    docs = list(csv.DictReader(f))
queries = []
for group in ('dev', 'holdout'):
    tree = ast.parse((here / f'queries_{group}.py').read_text())
    pairs = next(ast.literal_eval(n.value) for n in tree.body
                 if isinstance(n, ast.Assign) and n.targets[0].id == 'Q')
    queries += [dict(id=f'{group}-{i+1:02}', group=group, query=q, expected=expected, negative=False)
                for i, (q, expected) in enumerate(pairs)]
expanded = json.loads((here / 'queries_expanded.json').read_text())
queries += [dict(id=f'archive-{i+1:02}', group='archive', negative=False, **q)
            for i, q in enumerate(expanded['positive'])]
queries += [dict(id=f'negative-{i+1:02}', group='negative', query=q, expected=[], negative=True)
            for i, q in enumerate(expanded['negative'])]
texts = [f"{d['ref']} ({d['title']})\n{d['content']}" +
         ('\n[일상 상황] ' + d['ai_gloss'] if d['ai_gloss'].strip() else '') for d in docs]
texts += [q['query'] for q in queries]
model = os.environ.get('AI_EMBEDDING_MODEL', 'text-embedding-3-large') if args.embed else 'none'
vectors, timings, usage = [], [], 0
if args.embed:
    key = os.environ.get('OPENAI_API_KEY') or os.environ['SPRING_AI_OPENAI_API_KEY']
    base = os.environ.get('AI_BASE_URL', 'https://api.openai.com/v1').rstrip('/')
for start in (range(0, len(texts), 64) if args.embed else []):
    payload = json.dumps(dict(model=model, input=texts[start:start+64], encoding_format='float')).encode()
    request = urllib.request.Request(base+'/embeddings', data=payload,
                                    headers={'Authorization': 'Bearer '+key, 'Content-Type': 'application/json'})
    before = time.perf_counter()
    with urllib.request.urlopen(request, timeout=60) as response:
        result = json.load(response)
    timings.append((time.perf_counter()-before)*1000)
    vectors.extend(row['embedding'] for row in sorted(result['data'], key=lambda row: row['index']))
    usage += result['usage']['total_tokens']
    print(f'Embedding batch {start//64+1}: {len(result["data"])} inputs', flush=True)
if not args.embed:
    vectors = [[] for _ in texts]
assert len(vectors) == len(texts)
data = dict(metadata=dict(embeddingModel=model, embeddingEnabled=args.embed, dimensions=len(vectors[0]),
                         corpusSha256=hashlib.sha256(corpus.read_bytes()).hexdigest(),
                         querySha256=hashlib.sha256(json.dumps(queries, ensure_ascii=False).encode()).hexdigest(),
                         embeddingTokens=usage, embeddingBatchMs=timings),
            documents=[dict(**d, vector=vectors[i]) for i, d in enumerate(docs)],
            queries=[dict(**q, vector=vectors[len(docs)+i]) for i, q in enumerate(queries)])
out.write_text(json.dumps(data, ensure_ascii=False))
print(f'Frozen {len(docs)} documents and {len(queries)} queries; embeddings={args.embed}; tokens={usage}')
