"""Integration smoke test against an explicitly selected disposable local API.
Creates private test cases. Never run against production. No credentials are printed.
Usage: python3 scripts/verify-case-access.py http://127.0.0.1:8080
"""
import json
import sys
import urllib.request
import urllib.error
from concurrent.futures import ThreadPoolExecutor

BASE = sys.argv[1].rstrip('/')
assert BASE.startswith(('http://127.0.0.1:', 'http://localhost:')), 'Use an isolated local API'

def request(path, body=None, token=None, expected=200):
    headers = {'Content-Type': 'application/json'}
    if token: headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(BASE + '/api' + path, data=None if body is None else json.dumps(body).encode(), headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=20) as response: status, raw = response.status, response.read()
    except urllib.error.HTTPError as e: status, raw = e.code, e.read()
    data = json.loads(raw)
    assert status == expected, f'{path}: expected {expected}, got {status}: {data.get("message", "")}'
    return data

def create():
    return request('/access/cases', {'title':'검증용 비공개 재판','category':'생활','summary':'입장과 역할 분리의 로컬 검증용 사건입니다.','pin':'0042'}, expected=201)

p = create()
case_id = p['case']['caseId']
number = p['access']['entryNumber']
assert len(number) == 10 and number.isdigit()
assert p['member']['email'] is None and p['member']['accountType'] == 'GUEST'
assert not any(key in json.dumps(p) for key in ('pinHash', 'pin_hash', '"pin"', '"password"'))
code = p['case']['inviteCode']
d = request('/access/invites/' + code, {'pin':'0042'}, expected=201)
assert d['access']['entryNumber'] != number and d['access']['side'] == 'D'
assert d['case']['caseId'] == case_id and d['case']['inviteCode'] is None
request('/access/invites/' + code, {'pin':'0042'}, expected=409)
for party, side in [(p,'P'), (d,'D')]:
    result = request('/access/login', {'entryNumber':party['access']['entryNumber'], 'pin':'0042'})
    assert result['access']['side'] == side
    token = result['accessToken']
    assert request('/cases/' + str(case_id), token=token)['mySide'] == side
    assert request('/cases/' + str(case_id) + '/consult', token=token)['side'] == side
    assert request('/access/me', token=token)['entryNumber'] == party['access']['entryNumber']
other = create()
for suffix in ['', '/arguments', '/votes', '/verdict']:
    request('/cases/' + str(case_id) + suffix, expected=403)
    request('/cases/' + str(case_id) + suffix, token=other['accessToken'], expected=403)
request('/cases/' + str(case_id) + '/consult', token=other['accessToken'], expected=403)
request('/comments?targetType=CASE&targetId=' + str(case_id), token=other['accessToken'], expected=403)
for query in ['', '?type=PRIVATE']:
    assert all(c['type'] == 'PUBLIC' for c in request('/cases' + query)['items'])
for bad in ['123','12345','abcd']:
    request('/access/login', {'entryNumber':number,'pin':bad}, expected=400)
for _ in range(4): request('/access/login', {'entryNumber':number,'pin':'9999'}, expected=401)
request('/access/login', {'entryNumber':number,'pin':'9999'}, expected=429)
request('/access/login', {'entryNumber':number,'pin':'0042'}, expected=429)
# A lock on one side cannot lock the other side even with an identical PIN.
request('/access/login', {'entryNumber':d['access']['entryNumber'],'pin':'0042'})
# Concurrent wrong attempts are serialized, preserving the persisted lock.
def wrong(_):
    try: request('/access/login', {'entryNumber':other['access']['entryNumber'], 'pin':'9999'}, expected=401); return 401
    except AssertionError as e:
        assert 'got 429' in str(e)
        return 429
with ThreadPoolExecutor(max_workers=5) as pool:
    assert sorted(pool.map(wrong, range(5))) == [401,401,401,401,429]
print('PASS: email-free creation, invitation, same-PIN role isolation, fresh reentry, private reads, PIN validation, persistent and concurrent lockout.')
