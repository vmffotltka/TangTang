"""생활 분쟁 관련 법령을 조문별 JSON Lines로 내보낸다."""

import hashlib
import json
import re
import sys
from datetime import datetime
from pathlib import Path
from urllib.parse import quote

import duckdb

ROOT = Path(__file__).resolve().parent
SHA256 = '1e3f34a0db7187f29f810f592611b1e7600a46e67d9ff8c2dd533880e3b752b5'
ARTICLE = re.compile(r'^(제\d+조(?:의\d+)?)', re.M)
SECTION = re.compile(r'^ *제\d+[편장절관](?:의\d+)?(?:\s|$)', re.M)


def load_laws(path, listing):
    if hashlib.sha256(path.read_bytes()).hexdigest() != SHA256:
        raise ValueError('원본 Parquet 파일의 SHA-256이 다릅니다.')

    groups = {}
    for line in (ROOT / listing).read_text(encoding='utf-8-sig').splitlines():
        category, *names = line.split(',')
        groups.update(dict.fromkeys(names, category))

    rows = duckdb.execute("""
        SELECT 법령명, 법령ID, 헤더, 법령본문
        FROM read_parquet(?)
        WHERE 법령명 IN (SELECT unnest(?))
        ORDER BY 법령ID
    """, [str(path), list(groups)]).fetchall()

    if len(rows) != len(groups) or {row[0] for row in rows} != set(groups):
        raise ValueError('법령 목록과 원본이 일치하지 않습니다.')
    return groups, rows


def date(header, key):
    value = re.search(key + r'=(\d{8})', header).group(1)
    return datetime.strptime(value, '%Y%m%d').date().isoformat()


def articles(raw):
    body = re.split(r'^ *부 *칙', raw, maxsplit=1, flags=re.M)[0]
    matches = list(ARTICLE.finditer(body))
    for i, match in enumerate(matches):
        end = matches[i + 1].start() if i + 1 < len(matches) else len(body)
        text = SECTION.split(body[match.end():end], maxsplit=1)[0].strip()
        if not text or text.startswith('삭제'):
            continue
        if re.fullmatch(r'\([^()\n]+\)', text):
            continue
        yield match.group(1), match.group(1) + text


def export(groups, rows, output):
    records = {}
    for name, uid, header, raw in rows:
        for number, text in articles(raw):
            key = f'{uid}:{number}'
            url = 'https://www.law.go.kr/법령/' + quote(name) + '/' + number
            if key in records or not re.match(r'^제\d+조(?:의\d+)?[\[(]', text):
                raise ValueError(key)
            records[key] = {
                'id': key, 'category': groups[name], 'lawId': uid, 'lawName': name,
                'article': number, 'text': text, 'sourceUrl': url,
                'promulgatedOn': date(header, '공포일자'), 'effectiveOn': date(header, '시행일자')
            }

    if {row['lawName'] for row in records.values()} != set(groups):
        raise ValueError('조문이 없는 법령이 있습니다.')

    with (ROOT / output).open('w', encoding='utf-8', newline='\n') as out:
        for record in records.values():
            print(json.dumps(record, ensure_ascii=False), file=out)
    print(f'{output} - {len(rows)}개 법령, {len(records)}개 조문')


if __name__ == '__main__':
    path = Path(sys.argv[1])
    files = [('laws', 'articles'), ('additional', 'additional'), ('regulations', 'regulations')]
    seen = set()
    for listing, output in files:
        groups, rows = load_laws(path, listing + '.txt')
        ids = {row[1] for row in rows}
        if ids & seen or len(ids) != len(rows):
            raise ValueError('법령 ID가 중복됩니다.')
        seen.update(ids)
        export(groups, rows, output + '.jsonl')
