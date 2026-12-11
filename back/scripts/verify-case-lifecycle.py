"""Exercise lifecycle against an explicitly selected disposable local API.
Creates its own cases; never deletes or closes an existing user case.
Usage: python3 scripts/verify-case-lifecycle.py http://127.0.0.1:8080
"""
import json
import sys
import urllib.request
import urllib.error
from concurrent.futures import ThreadPoolExecutor

BASE = sys.argv[1].rstrip('/')
assert BASE.startswith(('http://127.0.0.1:', 'http://localhost:'))

def request(path, method='GET', body=None, token=None, expected=200):
    headers = {'Content-Type': 'application/json'}
    if token: headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(BASE + '/api' + path, method=method,
        data=None if body is None else json.dumps(body).encode(), headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as response: status, raw = response.status, response.read()
    except urllib.error.HTTPError as e: status, raw = e.code, e.read()
    data = json.loads(raw) if raw else {}
    assert status == expected, f'{method} {path}: expected {expected}, got {status}: {data.get("message", "")}'
    return data

def create():
    return request('/access/cases', 'POST', {'title':'Lifecycle verification','category':'생활',
        'summary':'Local lifecycle integration verification only.','pin':'0042'}, expected=201)

p = create()
other = create()
base = '/cases/' + str(p['case']['caseId'])
assert request(base + '/lifecycle', token=p['accessToken'])['canDelete']
request(base, 'DELETE', token=other['accessToken'], expected=403)
request(base, 'DELETE', token=p['accessToken'], expected=204)
request(base, token=p['accessToken'], expected=404)
request('/invites/' + p['case']['inviteCode'], expected=404)
request('/access/invites/' + p['case']['inviteCode'], 'POST', {'pin':'0042'}, expected=404)
request('/access/login', 'POST', {'entryNumber':p['access']['entryNumber'],'pin':'0042'}, expected=401)
assert not request('/access/me', token=p['accessToken'])
assert p['case']['caseId'] not in [c['caseId'] for c in request('/members/me', token=p['accessToken'])['cases']]

p = create()
d = request('/access/invites/' + p['case']['inviteCode'], 'POST', {'pin':'0042'}, expected=201)
base = '/cases/' + str(p['case']['caseId'])
request(base, 'DELETE', token=p['accessToken'], expected=409)
request(base, 'DELETE', token=d['accessToken'], expected=403)
request(base + '/closure-requests', 'POST', token=other['accessToken'], expected=403)
first = request(base + '/closure-requests', 'POST', token=p['accessToken'])['requestId']
assert first == request(base + '/closure-requests', 'POST', token=p['accessToken'])['requestId']
request(base + '/closure-requests/' + first + '/response', 'POST', {'accept':True}, p['accessToken'], 403)
request(base + '/closure-requests/' + first, 'DELETE', token=d['accessToken'], expected=403)
request(base + '/closure-requests/' + first + '/response', 'POST', {'accept':False}, d['accessToken'])
assert request(base, token=p['accessToken'])['case']['status'] != 'CLOSED'
second = request(base + '/closure-requests', 'POST', token=d['accessToken'])['requestId']
request(base + '/closure-requests/' + first + '/response', 'POST', {'accept':True}, p['accessToken'], 409)
request(base + '/closure-requests/' + second, 'DELETE', token=d['accessToken'])
third = request(base + '/closure-requests', 'POST', token=p['accessToken'])['requestId']
assert len({first, second, third}) == 3
assert request(base + '/lifecycle', token=d['accessToken'])['canRespond']
closed = request(base + '/closure-requests/' + third + '/response', 'POST', {'accept':True}, d['accessToken'])
assert closed['status'] == 'CLOSED' and closed['closedAt']
for party in [p, d]:
    token = party['accessToken']
    assert request(base, token=token)['case']['status'] == 'CLOSED'
    assert request(base + '/consult', token=token)['case']['status'] == 'CLOSED'
    request(base + '/consult', 'POST', {'message':'No new messages after closure'}, token, 409)
    request(base + '/statement', 'POST', token=token, expected=409)
    request(base + '/statement/confirm', 'POST', token=token, expected=409)
    request(base + '/arguments/next', 'POST', token=token, expected=409)
    request(base + '/closure-requests', 'POST', token=token, expected=409)
    assert request('/access/login', 'POST', {'entryNumber':party['access']['entryNumber'],'pin':'0042'})['case']['status'] == 'CLOSED'
request('/invites/' + p['case']['inviteCode'], expected=404)

# A joining opponent and deletion racing for the same case must never both succeed.
race = create()
race_base = '/cases/' + str(race['case']['caseId'])
def race_call(join):
    try:
        if join:
            return ('joined', request('/access/invites/' + race['case']['inviteCode'], 'POST', {'pin':'0042'}, expected=201))
        request(race_base, 'DELETE', token=race['accessToken'], expected=204)
        return ('deleted', None)
    except AssertionError as e:
        assert any(f'got {code}' in str(e) for code in [404,409])
        return ('conflict', None)
with ThreadPoolExecutor(max_workers=2) as pool:
    results = list(pool.map(race_call, [True, False]))
assert sum(result[0] != 'conflict' for result in results) == 1
if results[0][0] == 'joined':
    rid = request(race_base + '/closure-requests', 'POST', token=race['accessToken'])['requestId']
    request(race_base + '/closure-requests/' + rid + '/response', 'POST', {'accept':True}, results[0][1]['accessToken'])
request('/cases/' + str(other['case']['caseId']), 'DELETE', token=other['accessToken'], expected=204)
print('PASS: creator-only deletion, invalidated invitation/access, joined-case protection, two-party closure, reject/cancel, stale-request rejection, closed-record access, blocked writes, join/delete concurrency.')
