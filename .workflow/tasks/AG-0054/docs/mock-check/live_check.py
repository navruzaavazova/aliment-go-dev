import json, sys, urllib.request
BASE = sys.argv[1]; OUT = sys.argv[2]
H = {'Authorization': 'Bearer test', 'Content-Type': 'application/json', 'X-Contract-Version': '0.2'}
def call(method, path, body=None):
    req = urllib.request.Request(BASE + path, method=method, headers=H, data=json.dumps(body).encode() if body is not None else None)
    try:
        with urllib.request.urlopen(req) as r:
            return r.status, r.read().decode()
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()
bad = []
def get_json(path, name):
    st, txt = call('GET', path)
    try:
        j = json.loads(txt)
    except Exception as e:
        bad.append((path, st, 'NOT JSON', txt[:200])); return None
    if st != 200: bad.append((path, st, txt[:120]))
    json.dump(j, open(f'{OUT}/{name}.json', 'w'), ensure_ascii=False, indent=1)
    return j
cases = ['blk-koap', 'blk-koap-ruling', 'blk-koap-works', 'blk-koap-motivated', 'blk-uk157', 'blk-uk157-control', 'blk-uk157-cycle',
         'blk-uk157-restart', 'blk-arrest', 'blk-arrest-no-appraisal', 'blk-arrest-consent', 'blk-debt-calc', 'blk-search-wanted',
         'blk-search-hiding', 'blk-punishment-control']
for c in cases:
    case = get_json(f'/api/v1/cases/{c}', f'case_{c}')
    plan = get_json(f'/api/v1/cases/{c}/plan', f'plan_{c}')
    ev = get_json(f'/api/v1/cases/{c}/events', f'events_{c}')
    if case and plan:
        dg = case.get('digest') or {}
        pv = [i['plan_version'] for i in (ev or {}).get('items', []) if i.get('kind') == 'plan_version' and i['plan_version'].get('is_current')]
        print(f"{c}: steps={len(plan['steps'])} docs={len(plan['documents'])} | digest docs={dg.get('documents')} ready={dg.get('counts',{}).get('ready_to_submit')} | events={[(p['steps_count'], p['documents_count']) for p in pv]} | turn={case.get('last_turn',{}).get('turn_id') if case.get('last_turn') else None}")
turns = ['mock-block-koap', 'mock-block-koap-ruling', 'mock-block-koap-works', 'mock-block-koap-new-ruling', 'mock-block-uk157',
         'mock-block-uk157-control', 'mock-block-uk157-cycle', 'mock-block-uk157-restart', 'mock-block-uk157-refused',
         'mock-block-uk157-no-reply', 'mock-block-uk157-opened', 'mock-block-uk157-unknown', 'mock-block-arrest',
         'mock-block-arrest-no-arrest', 'mock-block-arrest-no-appraisal', 'mock-block-arrest-no-auction',
         'mock-block-arrest-appraisal-dispute', 'mock-block-debt-calc', 'mock-block-debt-calc-no-move', 'mock-block-search-wanted',
         'mock-block-search-hiding', 'mock-block-punishment-control']
for t in turns:
    j = get_json(f'/api/v1/cases/blk-x/turns/{t}', f'turn_{t}')
    if j and j.get('status') != 'ready': bad.append((t, 'status', j.get('status')))
def post(case, body, expect):
    st, txt = call('POST', f'/api/v1/cases/{case}/turns', body)
    try: got = json.loads(txt).get('turn_id')
    except Exception: got = txt[:80]
    ok = 'OK ' if got == expect else 'BAD'
    if got != expect: bad.append(('POST', body, got, expect))
    print(f'  {ok} {case} {json.dumps(body, ensure_ascii=False)[:110]} → {got}')
A = lambda q, v: {'question_id': q, 'value': v}
print('POST turns:')
post('case-9', {'block_id': 'koap_5_35_1', 'answers': [A('q15_3', {'status': 'yes', 'date': '2026-12-01'})]}, 'mock-block-koap-new-ruling')
post('blk-koap', {'block_id': 'koap_5_35_1', 'answers': []}, 'mock-block-koap-works')
post('case-9', {'block_id': 'koap_5_35_1', 'answers': [A('q15_1', 'yes'), A('q15_2', 'no')]}, 'mock-block-koap')
for outcome, tid in [('refused', 'refused'), ('no_reply', 'no-reply'), ('case_opened', 'opened'), ('unknown', 'unknown')]:
    post('case-9', {'block_id': 'uk_157', 'answers': [A('q16_7', outcome), A('q16_5', None), A('q16_6', None)]}, f'mock-block-uk157-{tid}')
post('case-9', {'block_id': 'uk_157', 'answers': [A('q16_7', 'sentenced'), A('q16_5', 'forced_labor'), A('q16_6', 'no')]}, 'mock-block-uk157-control')
post('case-9', {'block_id': 'uk_157', 'answers': [A('q16_7', 'sentenced'), A('q16_5', 'other'), A('q16_6', 'yes')]}, 'mock-block-uk157-cycle')
post('blk-uk157-restart', {'block_id': 'uk_157', 'answers': [A('q16_7', 'sentenced'), A('q16_5', 'other'), A('q16_6', 'yes')]}, 'mock-block-uk157-restart')
post('case-9', {'block_id': 'uk_157', 'answers': [A('q16_2', 'yes'), A('q16_3', 'yes')]}, 'mock-block-uk157')
Q = lambda **v: {'block_id': 'arrest_sale', 'answers': [A(q, v.get(q)) for q in ('q12_7', 'q12_8', 'q12_5', 'q12_9', 'q12_3', 'q12_4')]}
post('case-9', Q(q12_7={'status': 'no', 'date': None}), 'mock-block-arrest-no-arrest')
post('case-9', Q(q12_7={'status': 'yes', 'date': '2026-11-01'}, q12_8={'status': 'no', 'date': None}), 'mock-block-arrest-no-appraisal')
post('case-9', Q(q12_7={'status': 'yes', 'date': None}, q12_8={'status': 'yes', 'date': None}, q12_5='no', q12_9='yes', q12_3='first_running'), 'mock-block-arrest-appraisal-dispute')
post('case-9', Q(q12_7={'status': 'yes', 'date': None}, q12_8={'status': 'yes', 'date': None}, q12_5='yes', q12_9='no'), 'mock-block-arrest-no-auction')
post('case-9', Q(q12_7={'status': 'yes', 'date': None}, q12_8={'status': 'yes', 'date': None}, q12_5='yes', q12_9='yes', q12_3='first_running'), 'mock-block-arrest-auction')
post('blk-arrest', {'block_id': 'arrest_sale', 'answers': []}, 'mock-block-arrest')
post('case-9', {'block_id': 'arrest_sale', 'answers': [A('q12_1', ['car']), A('q12_2', 'yes'), A('q12_3', 'unknown')]}, 'mock-block-arrest')
st, txt = call('GET', '/api/v1/question-bank')
print('question-bank', st, json.loads(txt)['version'])
print('BAD:', bad)
