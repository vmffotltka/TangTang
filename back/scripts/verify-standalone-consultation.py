"""Verify a new private consultation against a disposable local API only."""
import json
import sys
import urllib.request
import urllib.error

BASE = sys.argv[1].rstrip('/')
assert BASE.startswith(('http://127.0.0.1:', 'http://localhost:'))

def request(path, method='GET', body=None, token=None, expected=200, stream=False):
    headers = {'Content-Type': 'application/json'}
    if token: headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(BASE + '/api' + path, method=method,
        data=None if body is None else json.dumps(body).encode(), headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=60) as response: status, raw = response.status, response.read()
    except urllib.error.HTTPError as e: status, raw = e.code, e.read()
    assert status == expected, f'{method} {path}: expected {expected}, got {status}'
    return raw.decode() if stream else json.loads(raw) if raw else {}

payload = {'title':'Standalone verification', 'category':'생활', 'summary':'Private consultation verification.', 'pin':'0042'}
p = request('/access/consultations', 'POST', payload, expected=201)
other = request('/access/consultations', 'POST', payload, expected=201)
c, token = p['case'], p['accessToken']
base = '/cases/' + str(c['caseId'])
assert c['type'] == 'CONSULT' and c['status'] == 'CONSULTING'
assert not c.get('inviteCode') and not c.get('responseDeadline') and not c.get('defendantId')
assert c['caseNo'].startswith('상담') and p['access']['type'] == 'CONSULT'
request(base, token=other['accessToken'], expected=403)
request(base + '/consult', token=other['accessToken'], expected=403)
request(base + '/consult/complete', 'POST', token=other['accessToken'], expected=403)
public = request('/cases?type=CONSULT&q=Standalone&size=50')
assert all(item['caseId'] != c['caseId'] for item in public['items'])
request(base + '/statement', 'POST', token=token, expected=409)
request(base + '/statement/confirm', 'POST', token=token, expected=409)
request(base + '/closure-requests', 'POST', token=token, expected=409)
stream = request(base + '/consult', 'POST', {'message':'무엇부터 정리해야 하나요?'}, token, stream=True)
assert 'event:done' in stream and 'event:token' in stream
history = request(base + '/consult', token=token)
assert len(history['messages']) == 2 and history['checklist'] == []
assert history['messages'][0]['role'] == 'USER' and history['messages'][1]['role'] == 'AI'
login = request('/access/login', 'POST', {'entryNumber':p['access']['entryNumber'],'pin':'0042'})
assert login['case']['type'] == 'CONSULT'
assert len(request(base + '/consult', token=login['accessToken'])['messages']) == 2
assert request(base + '/consult/complete', 'POST', token=token)['status'] == 'CLOSED'
assert request(base + '/consult/complete', 'POST', token=token)['status'] == 'CLOSED'
request(base + '/consult', 'POST', {'message':'Should not write'}, token, expected=409)
assert len(request(base + '/consult', token=token)['messages']) == 2
request('/cases/' + str(other['case']['caseId']), 'DELETE', token=other['accessToken'], expected=204)
print('PASS: private standalone creation, no invitation/deadline, owner-only access, excluded from discovery, no trial progression, SSE conversation, PIN re-entry, retained history and completion.')
