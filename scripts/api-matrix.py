#!/usr/bin/env python3
"""api-matrix.py HOST JAR PROVIDER_PORT [STRIPE_PORT] [BTCPAY_PORT]
The HTTP gate for armillary: spec sections 4, 5, 7 and 8 against three
stubs. HOST like http://localhost:8080; JAR a curl cookie jar from
POST /~/login; PROVIDER_PORT the port fake-provider.py listens on with
the key "stub-key"; STRIPE_PORT the port fake-stripe.py listens on with
the secret "whsec_gate" and this HOST as its ship url, 3400 by default;
BTCPAY_PORT the port fake-btcpay.py listens on with the same secret and
the same ship url, 3401 by default. It starts nothing: the runner
starts all three stubs first. Exits 1 on any failure. Safe to rerun: it
deletes the account, the provider and the plans it made, both before it
starts and after it finishes."""
import base64, hashlib, hmac, json, os, subprocess, sys, threading, time

HOST, JAR, PORT = sys.argv[1], sys.argv[2], sys.argv[3]
SPORT = sys.argv[4] if len(sys.argv) > 4 else '3400'
BPORT = sys.argv[5] if len(sys.argv) > 5 else '3401'
SSTUB = 'http://127.0.0.1:' + SPORT
BSTUB = 'http://127.0.0.1:' + BPORT
WHSEC = 'whsec_gate'
STRIPE_KEY = 'sk_test_gate'
BTC_KEY = 'btcpay-gate-1234'
BTC_STORE = 'gatestore'
HOOK = HOST + '/apps/armillary/hooks/stripe'
BHOOK = HOST + '/apps/armillary/hooks/btcpay'
RETURN = HOST + '/apps/armillary/pay/return'
API = HOST + '/apps/armillary/api'
V1 = HOST + '/apps/armillary/v1'
STUB = 'http://127.0.0.1:' + PORT
SHIP = '~feb'
MARKUP = 130
COST_IN, COST_OUT = 3000000, 15000000          # stub/alpha, dollars per token as a string
IN, OUT = 3900000, 19500000                    # the same times the markup
fails = []
count = [0]


def curl(method, url, body=None, jar=JAR, bearer=None, timeout=180):
    cmd = ['curl', '-s', '-m', str(timeout), '-X', method, '-w', '\n%{http_code}', url]
    if jar:
        cmd += ['-b', jar]
    if bearer:
        cmd += ['-H', 'authorization: Bearer ' + bearer]
    if body is not None:
        cmd += ['-H', 'content-type: application/json', '-d', json.dumps(body)]
    out = subprocess.run(cmd, capture_output=True, text=True).stdout
    text, _, code = out.rpartition('\n')
    try:
        data = json.loads(text) if text else None
    except json.JSONDecodeError:
        data = text
    return int(code or 0), data


def check(label, cond, detail=''):
    count[0] += 1
    print(('  ok   ' if cond else '  FAIL ') + label + ('' if cond else '   ' + str(detail)[:400]))
    if not cond:
        fails.append(label)

KERNELS = {}


def kernel(host, jar):
    """where this ship's shell is, and whether it reads through the
    current kernel's /grubbery/api/peek. The current kernel answers
    /grubbery/api/peek/apps/ with its directories, the shell among them
    at /apps/shell. An older kernel does not answer: its shell is at
    /apps/shell.shell and it reads through the explorer at /grubbery/ball."""
    if host not in KERNELS:
        out = subprocess.run(['curl', '-s', '-m', '30', '-b', jar, host + '/grubbery/api/peek/apps/'],
                             capture_output=True, text=True).stdout
        try:
            dirs = json.loads(out).get('dirs')
        except (ValueError, AttributeError):
            dirs = None
        if isinstance(dirs, list):
            KERNELS[host] = (True, '/apps/shell' if 'shell' in dirs else '/apps/shell.shell')
        else:
            KERNELS[host] = (False, '/apps/shell.shell')
    return KERNELS[host]


def ball(host, jar, path):
    """a grub's text, by its absolute path in the ball"""
    peek, _ = kernel(host, jar)
    url = host + ('/grubbery/api/peek' + path if peek else '/grubbery/ball' + path + '?raw=1')
    return subprocess.run(['curl', '-sL', '-m', '30', '-b', jar, url],
                          capture_output=True, text=True).stdout


def instance(host, jar):
    """the armillary instance's path in the ball"""
    return kernel(host, jar)[1] + '/desks/armillary.desk/desk/data/armillary.armillary_app'


def settle(seconds=1.0):
    """a write answers before the writer applies, so a read waits"""
    time.sleep(seconds)


def self_of():
    """which ship this is, from its own account route"""
    code, d = curl('GET', API + '/account')
    return dictish(d).get('self', '')


def message(text):
    return [{'role': 'user', 'content': text}]


def dictish(d):
    return d if isinstance(d, dict) else {}


def err_of(d):
    return dictish(dictish(d).get('error')).get('message', '')


def ledger():
    code, d = curl('GET', API + '/accounts/' + SHIP)
    return dictish(d).get('ledger', []) if code == 200 else []


def settings(**over):
    """the whole settings document, with the fields this call changes"""
    doc = {'markup_pct': MARKUP, 'min_topup': 5000000, 'public_url': '',
           'mode': 'stub', 'refuse_comets': False, 'stripe_key': '',
           'stripe_webhook_secret': '', 'stripe_url': 'https://api.stripe.com',
           'btcpay_url': '', 'btcpay_store': '', 'btcpay_key': '',
           'btcpay_webhook_secret': '', 'lease_provider': '',
           'stripe_minutes': 1440, 'btcpay_minutes': 60}
    doc.update(over)
    return curl('PUT', API + '/settings', doc)


def signed(payload, skew=0):
    """a stripe-signature header over the raw body, as Stripe makes one"""
    when = int(time.time()) + skew
    mac = hmac.new(WHSEC.encode(), ('%d.%s' % (when, payload)).encode(), hashlib.sha256)
    return 't=%d,v1=%s' % (when, mac.hexdigest())


def hook(event_type, oid, sig=None):
    """post a webhook the way the stub does, signed unless told otherwise"""
    payload = json.dumps({'type': event_type, 'data': {'object': {'id': oid}}})
    cmd = ['curl', '-s', '-m', '180', '-X', 'POST', '-w', '\n%{http_code}',
           '-H', 'content-type: application/json',
           '-H', 'stripe-signature: ' + (signed(payload) if sig is None else sig),
           '-d', payload, HOOK]
    out = subprocess.run(cmd, capture_output=True, text=True).stdout
    text, _, code = out.rpartition('\n')
    try:
        data = json.loads(text) if text else None
    except json.JSONDecodeError:
        data = text
    return int(code or 0), data


def btc_signed(payload):
    """a BTCPay-Sig header over the raw body, as a store webhook makes one"""
    mac = hmac.new(WHSEC.encode(), payload.encode(), hashlib.sha256)
    return 'sha256=' + mac.hexdigest()


def btc_hook(event_type, iid, sig=None):
    """post a BTCPay webhook the way the stub does, signed unless told otherwise"""
    payload = json.dumps({'type': event_type, 'invoiceId': iid, 'storeId': BTC_STORE})
    cmd = ['curl', '-s', '-m', '180', '-X', 'POST', '-w', '\n%{http_code}',
           '-H', 'content-type: application/json',
           '-H', 'BTCPay-Sig: ' + (btc_signed(payload) if sig is None else sig),
           '-d', payload, BHOOK]
    out = subprocess.run(cmd, capture_output=True, text=True).stdout
    text, _, code = out.rpartition('\n')
    try:
        data = json.loads(text) if text else None
    except json.JSONDecodeError:
        data = text
    return int(code or 0), data


def page(url):
    out = subprocess.run(['curl', '-s', '-m', '60', '-w', '\n%{http_code}', url],
                         capture_output=True, text=True).stdout
    text, _, code = out.rpartition('\n')
    return int(code or 0), text


def raw(path):
    """a grub's text under the instance"""
    return ball(HOST, JAR, instance(HOST, JAR) + path)


def stub_state():
    code, d = curl('GET', SSTUB + '/stub/state', jar=None)
    return dictish(d)


def broom():
    for pid in ('pro', 'ten'):
        curl('DELETE', API + '/plans/' + pid)
    curl('PUT', API + '/vendor', {'ship': ''})
    curl('DELETE', API + '/accounts/' + SELF)
    curl('DELETE', API + '/accounts/' + SHIP)
    curl('DELETE', API + '/providers/stub')
    # null clears a secret, blank would keep it: the ship is left with
    # no rail secrets at all and back in stub mode
    settings(stripe_key=None, stripe_webhook_secret=None,
             btcpay_key=None, btcpay_webhook_secret=None, lease_provider='')
    # the catalog outlives a dropped provider on purpose, so the gate
    # clears it by hand or a rerun imports nothing
    curl('PUT', API + '/catalog', [])
    settle()


SELF = self_of()
if not SELF:
    print('FAILED: could not read the ship (is the cookie jar current?)')
    sys.exit(1)

broom()

print('the report')
code, rep = curl('GET', API + '/report')
r = dictish(rep)
c = dictish(r.get('credits'))
check('GET /api/report answers 200', code == 200, (code, rep))
check('the window defaults to thirty days', r.get('days') == 30, r.get('days'))
check('the report names every rail', sorted(c.keys()) == ['btcpay', 'other', 'owner', 'stripe', 'stub'],
      sorted(c.keys()))
for field in ('charged', 'cost', 'margin', 'refunds', 'requests', 'tokens_in',
              'tokens_out', 'lease_spend', 'accounts'):
    check('the report carries ' + field, field in r, sorted(r.keys()))

print('the data view')
code, dv = curl('GET', API + '/data')
dv = dictish(dv)
check('GET /api/data answers 200 over thirty days, a row a day',
      code == 200 and dv.get('days') == 30 and len(dictish(dv.get('totals')).get('series') or []) == 30, (code, dv.get('days')))
check('it lists the accounts and the providers', isinstance(dv.get('accounts'), list) and isinstance(dv.get('providers'), list), sorted(dv.keys()))
code, dv = curl('GET', API + '/data?days=4000')
check('a window past a year is a year', dictish(dv).get('days') == 365, dictish(dv).get('days'))
check('an empty ship reports zeros',
      r.get('charged') == 0 and r.get('cost') == 0 and r.get('requests') == 0
      and r.get('accounts') == 0 and r.get('top_models') == [], r)
code, rep = curl('GET', API + '/report?days=7')
check('the window follows days=7', dictish(rep).get('days') == 7, dictish(rep).get('days'))
code, rep = curl('GET', API + '/report?days=nonsense')
check('an unreadable window falls back to thirty', dictish(rep).get('days') == 30, dictish(rep).get('days'))

print('settings')
code, d = curl('GET', API + '/settings')
check('GET /api/settings answers the starter document', code == 200 and dictish(d).get('markup_pct') == MARKUP, (code, d))
code, d = curl('PUT', API + '/settings', {'markup_pct': MARKUP, 'min_topup': 5000000,
                                          'public_url': 'https://example.com', 'mode': 'stub',
                                          'refuse_comets': False})
check('PUT /api/settings answers 200', code == 200, (code, d))
settle()
code, d = curl('GET', API + '/settings')
check('settings round-trip', dictish(d).get('public_url') == 'https://example.com', d)
curl('PUT', API + '/settings', {'markup_pct': MARKUP, 'min_topup': 5000000, 'public_url': '',
                                'mode': 'stub', 'refuse_comets': False})
settle()

code, d = curl('PUT', API + '/suggested', {'tiers': {'decision': 'typesafe/jev-1.13'}, 'features': {}})
check('a decision tier with no OpenRouter provider and no chat model is 400', code == 400 and 'OpenRouter provider' in err_of(d), (code, d))

print('providers')
prov = {'id': 'stub', 'name': 'Stub', 'kind': 'openrouter',
        'base_url': STUB + '/v1', 'api_key': 'stub-key', 'provisioning_key': 'prov-key'}
code, d = curl('POST', API + '/providers', prov)
check('POST /api/providers adds a row', code == 200, (code, d))
settle()
code, d = curl('POST', API + '/providers', prov)
check('a duplicate id is 409', code == 409, (code, d))
code, d = curl('PUT', API + '/providers/nope', {'name': 'x', 'kind': 'openrouter', 'base_url': STUB + '/v1'})
check('an unknown id on PUT is 409', code == 409, (code, d))
code, d = curl('GET', API + '/providers')
check('GET /api/providers answers a list', code == 200 and isinstance(d, list) and len(d) >= 1, (code, d))
check('the masked read never carries the key', 'stub-key' not in json.dumps(d) and 'prov-key' not in json.dumps(d), d)
code, d = curl('PUT', API + '/providers/stub', {'name': 'Stub two', 'kind': 'openrouter',
                                                'base_url': STUB + '/v1', 'api_key': '',
                                                'provisioning_key': ''})
check('an edit with a blank key answers 200', code == 200, (code, d))
settle()
# nothing is in the catalog yet, so the test call names its own model;
# it answering at all proves the blank edit kept the stored key
code, d = curl('POST', API + '/providers/stub/test', {'model': 'stub/alpha'})
check('the provider still answers after a blank-key edit', code == 200 and dictish(d).get('status') == 200, (code, d))

print('import')
code, d = curl('POST', API + '/providers/stub/import')
check('the first import adds 4, the transcription list\'s model among them', code == 200 and dictish(d).get('added') == 4, (code, d))
check('and says how many rows OpenRouter\'s ZDR list tagged', dictish(d).get('zdr') == 1, d)
check('and how many are speech to text', dictish(d).get('transcription') == 1, d)
settle()
code, d = curl('POST', API + '/providers/stub/import')
check('a second import adds 0', code == 200 and dictish(d).get('added') == 0, (code, d))
settle()

print('catalog')
code, cat = curl('GET', API + '/catalog')
check('GET /api/catalog answers the rows', code == 200 and isinstance(cat, list) and len(cat) == 4, (code, cat))
cat = cat if isinstance(cat, list) else []
byid = {r['id']: r for r in cat}
check('an imported row carries the cost and the marked up price',
      dictish(byid.get('stub/alpha')).get('cost_in') == COST_IN and dictish(byid.get('stub/alpha')).get('in') == IN,
      byid.get('stub/alpha'))
check('an unpriced row imports as zeros', dictish(byid.get('stub/free')).get('in') == 0, byid.get('stub/free'))
check('a model with a ZDR endpoint is tagged zdr, one without is not',
      'zdr' in (dictish(byid.get('stub/alpha')).get('tags') or []) and 'zdr' not in (dictish(byid.get('stub/free')).get('tags') or []),
      (byid.get('stub/alpha'), byid.get('stub/free')))
check('every imported row is disabled', all(r.get('enabled') is False for r in cat), cat)
check('the transcription list\'s model is tagged transcription, a chat model is not',
      'transcription' in (dictish(byid.get('stub/whisper')).get('tags') or [])
      and 'transcription' not in (dictish(byid.get('stub/alpha')).get('tags') or []),
      (byid.get('stub/whisper'), byid.get('stub/alpha')))
# a server that is not OpenRouter lists its whisper model among its
# chat models and marks nothing, so the name tags it
code, d = curl('POST', API + '/providers', {'id': 'box', 'name': 'Box', 'kind': 'openai-compatible',
                                            'base_url': STUB + '/box/v1', 'api_key': 'stub-key'})
settle()
code, d = curl('POST', API + '/providers/box/import')
check('another server\'s import says its whisper model is speech to text',
      code == 200 and dictish(d).get('added') == 2 and dictish(d).get('transcription') == 1
      and dictish(d).get('zdr') == 0, (code, d))
settle()
code, boxed = curl('GET', API + '/catalog')
bb = {r['id']: r for r in (boxed if isinstance(boxed, list) else [])}
check('its whisper model is tagged transcription by name, its chat model is not',
      'transcription' in (dictish(bb.get('whisper-1')).get('tags') or [])
      and 'transcription' not in (dictish(bb.get('llama3.1:8b')).get('tags') or []),
      (bb.get('whisper-1'), bb.get('llama3.1:8b')))
curl('PUT', API + '/catalog', cat)
settle()
curl('DELETE', API + '/providers/box')
settle()
bad = cat + [{'id': 'other/one', 'provider': 'nope', 'in': 1, 'out': 1}]
code, d = curl('PUT', API + '/catalog', bad)
check('a row on an unknown provider is 400 naming the row', code == 400 and 'row 4 provider: unknown' in err_of(d), (code, d))
dupe = cat + [{'id': 'stub/alpha', 'provider': 'stub', 'in': 1, 'out': 1}]
code, d = curl('PUT', API + '/catalog', dupe)
check('a duplicate id is 400 naming the row', code == 400 and 'row 4 id: duplicate' in err_of(d), (code, d))
for row in cat:
    if row['id'] in ('stub/alpha', 'stub/beta'):
        row['enabled'] = True
code, d = curl('PUT', API + '/catalog', cat)
check('enabling two rows answers 200', code == 200, (code, d))
settle()

print('the models listing')
code, d = curl('GET', V1 + '/models', jar=None)
check('GET /v1/models without a key is 403', code == 403, (code, d))
code, d = curl('GET', V1 + '/models')
data = dictish(d).get('data', [])
alpha = ([m for m in data if m.get('id') == 'stub/alpha'] or [{}])[0]
check('GET /v1/models lists the two enabled rows', code == 200 and len(data) == 2, (code, d))
check('the listing carries OpenRouter pricing strings',
      dictish(alpha.get('pricing')).get('prompt') == '0.0000039' and dictish(alpha.get('pricing')).get('completion') == '0.0000195',
      alpha)

print('accounts and keys')
# the owner does not open accounts: a ship's account exists because
# that ship spoke to the vendor over ames. A cold mint is refused.
code, d = curl('POST', API + '/accounts/~nec/keys', {'name': 'cold'})
check('a mint for a ship that never said hello is 404', code == 404 and 'hello' in str(d), (code, d))
# the account under test is the host's own, opened by its hello over the
# vendor route, which is the one ames path a single ship can take
curl('PUT', API + '/vendor', {'ship': SELF})
settle(); settle()
SHIP = SELF
code, k1 = curl('POST', API + '/accounts/' + SHIP + '/keys', {'name': 'one'})
check('a mint on an account the ship opened answers a secret', code == 200 and '.' in dictish(k1).get('secret', ''), (code, k1))
settle()
code, k2 = curl('POST', API + '/accounts/' + SHIP + '/keys', {'name': 'two'})
check('a second key is minted', code == 200 and dictish(k2).get('secret'), (code, k2))
settle()
code, d = curl('GET', API + '/accounts')
mine = ([a for a in (d if isinstance(d, list) else []) if a.get('ship') == SHIP] or [{}])[0]
check('GET /api/accounts lists the ship with two keys', code == 200 and mine.get('keys') == 2, (code, mine))
extra = []
for i in range(18):
    code, k = curl('POST', API + '/accounts/' + SHIP + '/keys', {'name': 'filler-%d' % i})
    settle(0.4)
    if code == 200:
        extra.append(dictish(k).get('id'))
code, d = curl('POST', API + '/accounts/' + SHIP + '/keys', {'name': 'twenty-one'})
check('the twenty first key is 409', code == 409 and 'over 20' in err_of(d), (code, d, len(extra)))
for kid in extra:
    curl('DELETE', API + '/accounts/' + SHIP + '/keys/' + kid)
    settle(0.3)
code, d = curl('GET', API + '/accounts')
mine = ([a for a in (d if isinstance(d, list) else []) if a.get('ship') == SHIP] or [{}])[0]
check('the account is back to two keys', mine.get('keys') == 2, mine)

SEC1 = dictish(k1).get('secret')
SEC2 = dictish(k2).get('secret')

print('the proxy')
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('hi')},
               jar=None, bearer=SEC1)
check('a completion with no credit is 402', code == 402 and 'balance' in err_of(d), (code, d))
# the ship is its own customer here, so own_free frees its keys
code, d = settings(own_free=True)
check('the owner frees its own use', code == 200 and dictish(d).get('own_free') is True, (code, d))
settle()
before = len(ledger())
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('hi')},
               jar=None, bearer=SEC1)
check('with own_free its own key answers 200 on an empty balance', code == 200, (code, d))
settle(2)
check('and writes no debit', len(ledger()) == before, (before, len(ledger())))
code, d = settings(own_free=False)
check('own_free goes back off', code == 200 and dictish(d).get('own_free') is False, (code, d))
settle()
code, d = curl('POST', API + '/accounts/' + SHIP + '/credit', {'amount': 1000000, 'note': 'gate'})
check('the owner credits a dollar', code == 200, (code, d))
settle()
code, d = curl('POST', V1 + '/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hi'), 'stream': True}, jar=None, bearer=SEC1)
check('stream is 400', code == 400 and 'stream' in err_of(d), (code, d))
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/free', 'messages': message('hi')},
               jar=None, bearer=SEC1)
check('a disabled model is 404', code == 404 and 'not offered' in err_of(d), (code, d))
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/nope', 'messages': message('hi')},
               jar=None, bearer=SEC1)
check('an unknown model is 404', code == 404, (code, d))
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('hi')},
               bearer=None)
check('the owner cookie is refused on the completion route', code == 403 and 'inference key' in err_of(d), (code, d))
before = len(ledger())
code, d = curl('PUT', API + '/catalog', cat + [{'id': 'stub/error', 'provider': 'stub', 'in': IN,
                                                'out': OUT, 'cost_in': COST_IN, 'cost_out': COST_OUT,
                                                'enabled': True}])
check('the error model is enabled for the pass through check', code == 200, (code, d))
settle()
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/error', 'messages': message('hi')},
               jar=None, bearer=SEC1)
check('an upstream 500 passes through with its message', code == 500 and err_of(d) == 'stub failure', (code, d))
settle()
check('an upstream error writes no debit', len(ledger()) == before, (before, len(ledger())))
curl('PUT', API + '/catalog', cat)
settle()

code, d = curl('POST', V1 + '/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hello there world')}, jar=None, bearer=SEC1)
content = ''
if isinstance(d, dict) and d.get('choices'):
    content = dictish(dictish(d['choices'][0]).get('message')).get('content', '')
check('a completion answers 200 with the stub text', code == 200 and content == 'ok: hello there world', (code, d))
settle(2)
rows = ledger()
debits = [r for r in rows if r.get('kind') == 'debit']
want = 39 + 98
check('the ledger shows one debit at the marked up price',
      len(debits) == 1 and debits[0].get('amount') == want, (want, debits))
check('the debit carries the cost and the token counts',
      dictish(debits[0] if debits else {}).get('cost') == 30 + 75 and dictish(debits[0] if debits else {}).get('in') == 10,
      debits)
code, seen = curl('GET', STUB + '/stub/requests', jar=None)
last = dictish(dictish(seen).get('last'))
check('the upstream saw the swapped model and no stream',
      last.get('model') == 'stub/alpha' and 'stream' not in last, last)
check('and was asked for the call\'s cost', dictish(last.get('usage')).get('include') is True, last)
stale = [dict(r, **({'in': 1, 'out': 1} if r['id'] == 'stub/alpha' else {})) for r in cat]
code, d = curl('PUT', API + '/catalog', stale)
check('a stale catalog price is set for the next check', code == 200, (code, d))
settle()
before = len(ledger())
code, d = curl('POST', V1 + '/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hello there world')}, jar=None, bearer=SEC1)
settle(2)
rows = ledger()
check('a chat is charged at the cost OpenRouter reports, not a stale catalog price',
      code == 200 and len(rows) == before + 1 and rows[0].get('amount') == want and rows[0].get('cost') == 30 + 75,
      (code, rows[:1]))
curl('PUT', API + '/catalog', cat)
settle()

# a call in flight holds its worst case: a slow call asking for more
# output than the dollar buys holds it all, so a second call waits
slow = [r for r in cat if r['id'] == 'stub/alpha'][0]
code, d = curl('PUT', API + '/catalog', cat + [dict(slow, id='stub/slow5', upstream='stub/slow5', enabled=True)])
settle()
first = {}
def slow_call():
    first['r'] = curl('POST', V1 + '/chat/completions',
                      {'model': 'stub/slow5', 'messages': message('hi'), 'max_tokens': 60000}, jar=None, bearer=SEC1)
t = threading.Thread(target=slow_call)
t.start()
time.sleep(2)
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('hi')}, jar=None, bearer=SEC1)
check('a second call while the first holds the balance is 402', code == 402 and 'in flight' in err_of(d), (code, d))
t.join()
check('the first call answers', first.get('r', (0,))[0] == 200, first.get('r'))
settle(2)
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('hi')}, jar=None, bearer=SEC1)
check('once it has, the hold is gone and a call passes', code == 200, (code, d))
# six calls at once against a balance two worst cases cover: the writer
# weighs each hold in turn, so exactly two start and four are 402
code, acct = curl('GET', API + '/accounts/' + SHIP)
bal = dictish(dictish(acct).get('account')).get('balance', 0)
cap = (bal * 6 // 10) // 19 + 1          # out at 19.5 a token: about 60 percent each
burst = []
def burst_call():
    # max_tokens 1 beside the real cap: the hold takes the larger
    burst.append(curl('POST', V1 + '/chat/completions',
                      {'model': 'stub/slow5', 'messages': message('hi'), 'max_tokens': 1,
                       'max_completion_tokens': cap},
                      jar=None, bearer=SEC1)[0])
threads = [threading.Thread(target=burst_call) for _ in range(6)]
for t in threads:
    t.start()
for t in threads:
    t.join()
check('six calls at once on two worst cases: two start and four are 402',
      sorted(burst) == [200, 200, 402, 402, 402, 402], (bal, cap, sorted(burst)))
settle(2)
code, d = curl('PUT', API + '/catalog', [dict(r, **({'in': 0.5} if r['id'] == 'stub/alpha' else {})) for r in cat])
check('a catalog price that is not whole microdollars is 400',
      code == 400 and 'whole microdollars' in err_of(d), (code, d))
curl('PUT', API + '/catalog', cat)
settle(2)

print('decisions')
DEC = HOST + '/apps/armillary/alpha/decisions'
ask = lambda model: {'model': model, 'state': {'x': 1}, 'questions': {'urgent': {'type': 'noul'}},
                     'provider': {'zdr': True}}
code, sug0 = curl('GET', API + '/suggested')
curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha'}, 'features': {}})
settle()
code, d = curl('POST', DEC, ask('typesafe/jev-1.13'), jar=None, bearer=SEC1)
check('decisions with no decision tier are 404', code == 404 and 'not offered' in err_of(d), (code, d))
code, d = curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'decision': 'typesafe/jev-1.13'},
                                            'features': {}})
check('the decision tier names the decision model', code == 200, (code, d))
settle()
code, d = curl('POST', DEC, ask('stub/alpha'), jar=None, bearer=SEC1)
check('another model on the decisions route is 404', code == 404 and 'typesafe/jev-1.13' in err_of(d), (code, d))
code, d = curl('POST', DEC, ask('typesafe/jev-1.13'), bearer=None)
check('the owner cookie is refused on the decisions route', code == 403, (code, d))
before = len(ledger())
code, d = curl('POST', DEC, ask('typesafe/jev-1.13'), jar=None, bearer=SEC1)
check('a decision answers 200 with its answers',
      code == 200 and dictish(dictish(d).get('answers')).get('urgent') == {'yes': 0.7}, (code, d))
settle(2)
rows = ledger()
check('it is charged at the cost OpenRouter reported, marked up',
      len(rows) == before + 1 and rows[0].get('model') == 'typesafe/jev-1.13' and rows[0].get('cost') == 200
      and rows[0].get('amount') == 260 and rows[0].get('in') == 12, rows[:1])
code, seen = curl('GET', STUB + '/stub/requests', jar=None)
last = dictish(dictish(seen).get('last'))
check('the upstream got the state, the questions and the provider rule',
      last.get('model') == 'typesafe/jev-1.13' and dictish(last.get('provider')).get('zdr') is True
      and 'urgent' in dictish(last.get('questions')), last)
curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'decision': 'typesafe/nocost'}, 'features': {}})
settle()
before = len(ledger())
code, d = curl('POST', DEC, ask('typesafe/nocost'), jar=None, bearer=SEC1)
settle(2)
check('a decision that reports no cost is 502 and charges nothing',
      code == 502 and 'no cost' in err_of(d) and len(ledger()) == before, (code, d))
# a chat model on a server that is not OpenRouter, asked for JSON
code, d = curl('POST', API + '/providers', {'id': 'box', 'name': 'Box', 'kind': 'openai-compatible',
                                            'base_url': STUB + '/v1', 'api_key': 'stub-key'})
settle()
deciders = [{'id': 'box/decider', 'provider': 'box', 'upstream': 'stub/decider', 'in': IN, 'out': OUT,
             'cost_in': COST_IN, 'cost_out': COST_OUT, 'enabled': True},
            {'id': 'box/badjson', 'provider': 'box', 'upstream': 'stub/badjson', 'in': IN, 'out': OUT,
             'cost_in': COST_IN, 'cost_out': COST_OUT, 'enabled': True}]
code, d = curl('PUT', API + '/catalog', cat + deciders)
settle()
code, d = curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'decision': 'box/decider'}, 'features': {}})
check('the decision tier may name a chat model the catalog sells', code == 200, (code, d))
settle()
chq = ask('box/decider')
chq['questions']['kind'] = {'type': 'choice', 'instructions': 'circumstance or feeling?',
                            'criteria': {'circumstance': 'a fact', 'feeling': 'a mood'}}
before = len(ledger())
code, d = curl('POST', DEC, chq, jar=None, bearer=SEC1)
ans = dictish(dictish(d).get('answers'))
check('a chat model answers the decision in the decisions API\'s shape',
      code == 200 and ans.get('urgent') == {'noul': 0.8}
      and dictish(ans.get('kind')).get('choice') == 'circumstance'
      and dictish(dictish(ans.get('kind')).get('probabilities')).get('circumstance') == 0.9
      and dictish(dictish(d).get('usage')).get('input_tokens') == 40, (code, d))
code, seen = curl('GET', STUB + '/stub/requests', jar=None)
last = dictish(dictish(seen).get('last'))
msgs = last.get('messages') or [{}, {}]
check('the server got one chat completion on the upstream model, and no provider rule it might refuse',
      last.get('model') == 'stub/decider' and 'provider' not in last and 'usage' not in last
      and last.get('temperature') == 0 and msgs[0].get('role') == 'system'
      and 'urgent' in str(msgs[-1].get('content')), last)
settle(2)
rows = ledger()
want = -(-40 * IN // 1000000) + -(-20 * OUT // 1000000)
check('it is charged at the catalog\'s token prices',
      len(rows) == before + 1 and rows[0].get('model') == 'box/decider' and rows[0].get('amount') == want
      and rows[0].get('in') == 40 and rows[0].get('out') == 20, (want, rows[:1]))
# the customer's own chat there, with the fields an OpenRouter client adds
code, d = curl('POST', V1 + '/chat/completions',
               {'model': 'box/decider', 'messages': message('hi'), 'max_tokens': 50,
                'usage': {'include': True}, 'provider': {'zdr': True}}, jar=None, bearer=SEC1)
code2, seen = curl('GET', STUB + '/stub/requests', jar=None)
last = dictish(dictish(seen).get('last'))
check('a chat on a server that is not OpenRouter goes without OpenRouter\'s own fields',
      code == 200 and last.get('model') == 'stub/decider' and last.get('max_tokens') == 50
      and 'provider' not in last and 'usage' not in last, (code, last))
settle(2)
curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'decision': 'box/badjson'}, 'features': {}})
settle()
before = len(ledger())
code, d = curl('POST', DEC, ask('box/badjson'), jar=None, bearer=SEC1)
settle(2)
check('a chat model that answers in words is 502 and charges nothing',
      code == 502 and 'no usable answer' in err_of(d) and len(ledger()) == before, (code, d))
curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'decision': 'box/decider'}, 'features': {}})
settings(own_free=True)
settle()
before = len(ledger())
code, d = curl('POST', DEC, ask('box/decider'), jar=None, bearer=SEC1)
settle(2)
check('with own_free the owner\'s own decision is free', code == 200 and len(ledger()) == before, (code, d))
settings(own_free=False)
# decisions-only provider (kind: decisions and openrouter pointed at one)
code, d = curl('POST', API + '/providers', {'id': 'clef', 'name': 'Clef-2', 'kind': 'decisions',
                                            'base_url': STUB + '/dec/v1', 'api_key': '', 'model': 'clef-2'})
check('a decisions provider saves with blank api_key and a model',
      code == 200 and dictish(d).get('kind') == 'decisions' and dictish(d).get('model') == 'clef-2', (code, d))
settle()
code, d = curl('POST', API + '/providers/clef/test', {})
check('testing a decisions provider probes its decisions route directly',
      code == 200 and dictish(d).get('status') == 200 and dictish(d).get('model') == 'clef-2'
      and '0.92' in str(dictish(d).get('text')), (code, d))
code, d = curl('POST', API + '/providers/clef/test', {'model': 'clef-nocost'})
check('testing a decisions endpoint that omits cost warns own_free only',
      code == 200 and dictish(d).get('status') == 200
      and 'no cost reported' in str(dictish(d).get('text')), (code, d))
code, d = curl('POST', API + '/providers/clef/import')
check('importing from a decisions provider answers 200 with 0 added and a note',
      code == 200 and dictish(d).get('added') == 0 and 'no model list' in str(dictish(d).get('note')), (code, d))
# direct /v1/systemone base_url is kept as given
code, d = curl('POST', API + '/providers', {'id': 'sys1', 'name': 'Sys1', 'kind': 'decisions',
                                            'base_url': STUB + '/dec/v1/systemone', 'api_key': '', 'model': 'clef-2'})
settle()
code, d = curl('POST', API + '/providers/sys1/test', {})
check('a /v1/systemone base_url tests directly without appending /alpha/decisions',
      code == 200 and dictish(d).get('status') == 200 and '0.92' in str(dictish(d).get('text')), (code, d))
code, seen = curl('GET', STUB + '/stub/requests', jar=None)
check('the upstream received the request on /dec/v1/systemone',
      dictish(dictish(seen).get('last')).get('_path') == '/dec/v1/systemone', seen)
curl('DELETE', API + '/providers/sys1')
settle()
# routing: with lease_provider=stub (openrouter) AND clef (decisions, model=clef-2),
# clef-2 routes to clef while typesafe/jev-1.13 routes to stub, and decision_provider overrides
settings(lease_provider='stub', decision_provider='')
curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'decision': 'clef-2'}, 'features': {}})
settle()
code, d = curl('POST', DEC, ask('clef-2'), jar=None, bearer=SEC1)
check('decision tier naming clef-2 routes to the decisions provider despite lease_provider=stub',
      code == 200 and dictish(dictish(dictish(d).get('answers')).get('urgent')).get('noul') == 0.92, (code, d))
# changing the active lease_provider away from openrouter is refused with 409
code, d = curl('PUT', API + '/providers/stub', {'name': 'Stub', 'kind': 'decisions',
                                                'base_url': STUB + '/v1', 'api_key': ''})
check('changing the active lease_provider away from openrouter is 409',
      code == 409 and 'Lease provider' in err_of(d), (code, d))
# mint a lease on stub, clear lease_provider, and verify kind switch is still 409 while the lease exists
curl('POST', API + '/tick', {})
settle(3)
settings(lease_provider='', decision_provider='')
settle()
code, d = curl('PUT', API + '/providers/stub', {'name': 'Stub', 'kind': 'decisions',
                                                'base_url': STUB + '/v1', 'api_key': ''})
check('changing an openrouter provider kind is still 409 after clearing lease_provider while a live lease exists',
      code == 409 and 'existing leases' in err_of(d), (code, d))
curl('DELETE', API + '/accounts/' + SHIP + '/lease')
settle(2)
# explicit decision_provider=clef overrides even a colliding enabled chat catalog row
collide = [{'id': 'clef-2', 'provider': 'box', 'upstream': 'stub/decider', 'in': IN, 'out': OUT,
            'cost_in': COST_IN, 'cost_out': COST_OUT, 'enabled': True}]
curl('PUT', API + '/catalog', cat + deciders + collide)
settings(lease_provider='stub', decision_provider='clef')
settle()
code, d = curl('POST', DEC, ask('clef-2'), jar=None, bearer=SEC1)
check('explicit decisions decision_provider overrides a colliding chat catalog row',
      code == 200 and dictish(dictish(dictish(d).get('answers')).get('urgent')).get('noul') == 0.92, (code, d))
# but a fixed-model decisions provider does not hijack a different chat model on the decision tier
curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'decision': 'box/decider'}, 'features': {}})
settle()
code, d = curl('POST', DEC, ask('box/decider'), jar=None, bearer=SEC1)
check('fixed-model decisions decision_provider does not hijack a different chat model tier',
      code == 200 and dictish(dictish(d).get('answers')).get('urgent') == {'noul': 0.8}, (code, d))
curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'decision': 'clef-2'}, 'features': {}})
curl('PUT', API + '/catalog', cat + deciders)
settle()
# explicit decision_provider=stub routes clef-2 to stub instead
settings(lease_provider='stub', decision_provider='stub')
settle()
code, d = curl('POST', DEC, ask('clef-2'), jar=None, bearer=SEC1)
check('explicit decision_provider overrides automatic routing',
      code == 200 and dictish(dictish(d).get('answers')).get('urgent') == {'yes': 0.7}, (code, d))
settings(lease_provider='', decision_provider='')
settle()
# backward compat: an openrouter provider pointed at a decisions-only endpoint (404 on /models)
code, d = curl('POST', API + '/providers', {'id': 'dec-or', 'name': 'DecOR', 'kind': 'openrouter',
                                            'base_url': STUB + '/dec/v1', 'api_key': ''})
settle()
code, d = curl('POST', API + '/providers/dec-or/test', {})
check('an openrouter provider on a decisions-only endpoint falls back to testing the decisions route',
      code == 200 and dictish(d).get('status') == 200 and dictish(d).get('model') == 'clef-2'
      and 'decisions-only' in str(dictish(d).get('text')), (code, d))
code, d = curl('POST', API + '/providers/dec-or/import')
check('and import on it answers 200 with a decisions-only note instead of 502',
      code == 200 and dictish(d).get('added') == 0 and 'decisions-only' in str(dictish(d).get('note')), (code, d))
# fallback getting 200 without answers reports 502, never false green
code, d = curl('POST', API + '/providers', {'id': 'bad-ans', 'name': 'BadAns', 'kind': 'openrouter',
                                            'base_url': STUB + '/dec-bad/v1', 'api_key': ''})
settle()
code, d = curl('POST', API + '/providers/bad-ans/test', {})
check('openrouter fallback getting 200 without answers reports 502 instead of false green',
      code == 200 and dictish(d).get('status') == 502, (code, d))
curl('DELETE', API + '/providers/bad-ans')
settle()
# a genuinely broken openrouter URL (404 on both /models and /alpha/decisions) still fails
code, d = curl('POST', API + '/providers', {'id': 'broken-or', 'name': 'BrokenOR', 'kind': 'openrouter',
                                            'base_url': STUB + '/nope/v1', 'api_key': ''})
settle()
code, d = curl('POST', API + '/providers/broken-or/test', {})
check('a genuinely broken openrouter URL still fails Test with 404',
      code == 200 and dictish(d).get('status') == 404, (code, d))
code, d = curl('POST', API + '/providers/broken-or/import')
check('and still fails Import with 502', code == 502, (code, d))
curl('DELETE', API + '/providers/broken-or')
curl('DELETE', API + '/providers/dec-or')
curl('DELETE', API + '/providers/clef')
settle()
curl('PUT', API + '/suggested', {'tiers': dictish(sug0).get('tiers') or {}, 'features': dictish(sug0).get('features') or {}})
curl('PUT', API + '/catalog', cat)
settle()
curl('DELETE', API + '/providers/box')
settle()

print('embeddings')
code, d = curl('POST', V1 + '/embeddings', {'model': 'stub/alpha', 'input': 'hello'},
               jar=None, bearer=SEC1)
check('an embedding answers 200', code == 200 and dictish(d).get('data'), (code, d))
settle(2)
rows = ledger()
emb = [r for r in rows if r.get('kind') == 'debit' and r.get('out') == 0 and r.get('model') == 'stub/alpha']
check('an embedding charges input only', len(emb) == 1 and emb[0].get('amount') == 36, emb)

print('transcription')
def post_file(url, body, bearer):
    """a POST whose body is too big for one argument, through a file"""
    path = '/tmp/api-matrix-body.json'
    with open(path, 'w') as f:
        json.dump(body, f)
    out = subprocess.run(['curl', '-s', '-m', '180', '-X', 'POST', '-w', '\n%{http_code}', url,
                          '-H', 'authorization: Bearer ' + bearer, '-H', 'content-type: application/json',
                          '--data-binary', '@' + path], capture_output=True, text=True).stdout
    os.remove(path)
    text, _, code = out.rpartition('\n')
    try:
        return int(code or 0), json.loads(text) if text else None
    except json.JSONDecodeError:
        return int(code or 0), text
speech = lambda n: {'model': 'stub/whisper', 'input_audio': {'data': base64.b64encode(b'\0' * n).decode(), 'format': 'wav'}}
for row in cat:
    if row['id'] == 'stub/whisper':
        row['enabled'] = True
code, d = curl('PUT', API + '/catalog', cat)
check('the transcription model is enabled', code == 200, (code, d))
settle()
code, sug0 = curl('GET', API + '/suggested')
code, d = curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'transcription': 'stub/whisper'}, 'features': {}})
check('the transcription tier takes the speech to text model', code == 200, (code, d))
code, d = curl('GET', API + '/suggested')
check('and it rides in models beside default',
      dictish(dictish(d).get('models')).get('transcription') == 'stub/whisper'
      and dictish(dictish(d).get('models')).get('default') == 'stub/alpha', d)
code, d = curl('PUT', API + '/suggested', {'tiers': {'frontier': 'stub/alpha', 'transcription': 'stub/whisper'},
                                            'features': {'assistant': 'transcription'}})
check('a feature on the transcription tier is 400', code == 400 and 'speech to text' in err_of(d), (code, d))
before = len(ledger())
body = speech(3000)
code, d = curl('POST', V1 + '/audio/transcriptions', body, jar=None, bearer=SEC1)
check('a transcription answers 200 with the text', code == 200 and str(dictish(d).get('text', '')).startswith('ok: heard'), (code, d))
settle(2)
rows = ledger()
stt = [r for r in rows if r.get('kind') == 'debit' and r.get('model') == 'stub/whisper']
check('it is charged at the cost OpenRouter reported, marked up and rounded up',
      len(rows) == before + 1 and len(stt) == 1 and stt[0].get('amount') == 661 and stt[0].get('cost') == 508, (before, stt))
check('and the ledger keeps its token counts', dictish(stt[0] if stt else {}).get('in') == 83 and dictish(stt[0] if stt else {}).get('out') == 30, stt)
code, seen = curl('GET', STUB + '/stub/requests', jar=None)
last = dictish(dictish(seen).get('last'))
check('the upstream got the model and the audio whole',
      last.get('model') == 'stub/whisper' and last.get('format') == 'wav' and last.get('bytes') == len(body['input_audio']['data']), last)
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/whisper', 'messages': message('hi')}, jar=None, bearer=SEC1)
check('a transcription model on the chat route is 400', code == 400 and '/v1/audio/transcriptions' in err_of(d), (code, d))
code, d = curl('POST', V1 + '/audio/transcriptions', dict(body, model='stub/alpha'), jar=None, bearer=SEC1)
check('a chat model on the transcription route is 400', code == 400 and 'not a transcription model' in err_of(d), (code, d))
code, d = curl('POST', V1 + '/audio/transcriptions', body, jar=None)
check('a transcription with no key is 403', code == 403, (code, d))
big = speech(3600000)
code, d = post_file(V1 + '/audio/transcriptions', big, SEC1)
check('a transcription of over 4 MB is taken', code == 200, (code, str(d)[:120]))
settle(2)
check('and charged like the first: two transcription debits now',
      len([r for r in ledger() if r.get('kind') == 'debit' and r.get('model') == 'stub/whisper']) == 2, len(ledger()))
code, d = post_file(V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('x' * 4300000)}, SEC1)
check('a chat body of over 4 MB is still 413', code == 413 and '4 MB' in err_of(d), (code, str(d)[:120]))
settle()
# a server that is not OpenRouter reads OpenAI's multipart form
code, d = curl('POST', API + '/providers', {'id': 'box', 'name': 'Box', 'kind': 'openai-compatible',
                                            'base_url': STUB + '/v1', 'api_key': 'stub-key'})
check('an openai-compatible provider is added', code == 200, (code, d))
settle()
code, d = curl('PUT', API + '/catalog', cat + [{'id': 'box/whisper', 'provider': 'box', 'upstream': 'whisper-1',
                                                'in': 0, 'out': 0, 'cost_in': 0, 'cost_out': 0,
                                                'enabled': True, 'tags': ['transcription']}])
check('its speech to text model is enabled', code == 200, (code, d))
settle()
box = dict(speech(3000), model='box/whisper', language='en')
code, d = curl('POST', V1 + '/audio/transcriptions', box, jar=None, bearer=SEC1)
check('a paid transcription off OpenRouter is still 400', code == 400 and 'OpenRouter' in err_of(d), (code, d))
settings(own_free=True)
settle()
before = len(ledger())
code, d = curl('POST', V1 + '/audio/transcriptions', box, jar=None, bearer=SEC1)
check('a free one goes as a form and answers 200',
      code == 200 and dictish(d).get('text') == 'ok: heard 3000 bytes in a form', (code, d))
code, seen = curl('GET', STUB + '/stub/requests', jar=None)
last = dictish(dictish(seen).get('last'))
check('the form carries the upstream model, the language, a JSON answer and the audio decoded',
      last.get('multipart') is True and last.get('model') == 'whisper-1' and last.get('language') == 'en'
      and last.get('response_format') == 'json' and last.get('filename') == 'audio.wav'
      and last.get('bytes') == 3000 and last.get('zeros') is True, last)
code, d = curl('POST', V1 + '/audio/transcriptions', dict(box, input_audio={'data': '!!!', 'format': 'wav'}),
               jar=None, bearer=SEC1)
check('audio that is not base64 is 400', code == 400 and 'base64' in err_of(d), (code, d))
t0 = time.time()
code, d = post_file(V1 + '/audio/transcriptions', dict(speech(3600000), model='box/whisper'), SEC1)
took = time.time() - t0
check('a 3.6 MB clip is decoded on the ship and sent as a form within a minute',
      code == 200 and dictish(d).get('text') == 'ok: heard 3600000 bytes in a form' and took < 60,
      (code, round(took, 1), str(d)[:120]))
print('       took %.1f s' % took)
settle(2)
check('and nothing is charged', len(ledger()) == before, (before, len(ledger())))
settings(own_free=False)
curl('PUT', API + '/catalog', cat)
settle()
curl('DELETE', API + '/providers/box')
settle()
curl('PUT', API + '/suggested', {'tiers': dictish(sug0).get('tiers') or {}, 'features': dictish(sug0).get('features') or {}})
for row in cat:
    if row['id'] == 'stub/whisper':
        row['enabled'] = False
curl('PUT', API + '/catalog', cat)
settle()

print('Brave search, charged')
BRAVE = 'http://127.0.0.1:' + os.environ.get('BRAVE_PORT', '3402')
BPROXY = HOST + '/apps/armillary/brave'
code, d = curl('PUT', API + '/brave', {'key': 'brave-gate-key', 'url': BRAVE})
check('the vendor sets its Brave key', code == 200, (code, d))
settle()
code, d = curl('GET', API + '/brave')
check('a search costs Brave\'s list price until the vendor sets one', dictish(d).get('cost') == 5000 and 'key' not in dictish(d), d)
before = len(ledger())
code, d = curl('GET', BPROXY + '/res/v1/web/search?q=hello%20world&count=3', jar=None, bearer=SEC1)
check('a web search reaches Brave with the vendor key', code == 200 and dictish(d).get('token') == 'brave-gate-key'
      and dictish(dictish(d).get('query')).get('q') == 'hello world', (code, d))
code, d = curl('GET', BPROXY + '/res/v1/local/place_search?q=Diner&latitude=40.1&longitude=-74.2', jar=None, bearer=SEC1)
check('a place search passes too', code == 200 and dictish(d).get('path') == '/res/v1/local/place_search', (code, d))
settle(2)
rows = ledger()
brave = [r for r in rows[:2] if str(r.get('model', '')).startswith('brave/')]
check('each search is charged at its cost times the markup',
      len(rows) == before + 2 and sorted(r.get('model') for r in brave) == ['brave/place', 'brave/search']
      and all(r.get('amount') == 6500 and r.get('cost') == 5000 for r in brave), rows[:2])
code, d = curl('PUT', API + '/brave', {'cost': 3000})
settle()
code, d = curl('GET', API + '/brave')
check('the vendor sets its own cost and keeps its key', dictish(d).get('cost') == 3000 and dictish(d).get('key_set') is True, d)
code, d = curl('PUT', API + '/brave', {'cost': 2.5})
check('a search cost that is not whole microdollars is 400',
      code == 400 and 'whole microdollars' in err_of(d), (code, d))
code, d = curl('GET', BPROXY + '/res/v1/web/search?q=x', jar=None, bearer=SEC1)
settle(2)
check('and the next search is charged at it', code == 200 and dictish(ledger()[0]).get('amount') == 3900, ledger()[:1])
code, d = curl('GET', BPROXY + '/res/v1/news/search?q=x', jar=None, bearer=SEC1)
check('any other Brave path is 404', code == 404, (code, d))
code, d = curl('GET', BPROXY + '/res/v1/web/search?q=x')
check('the owner searches free and uncounted', code == 200 and len(ledger()) == before + 3, (code, len(ledger())))
settings(own_free=True)
settle()
code, d = curl('GET', BPROXY + '/res/v1/web/search?q=x', jar=None, bearer=SEC1)
settle(2)
check('with own_free its own key searches uncharged', code == 200 and len(ledger()) == before + 3, (code, ledger()[:1]))
settings(own_free=False)
settle()
curl('PUT', API + '/brave', {'key': None, 'cost': 5000})
settle()

print('revocation and close')
code, d = curl('DELETE', API + '/accounts/' + SHIP + '/keys/' + dictish(k1).get('id'))
check('a key is revoked', code == 200, (code, d))
settle()
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('hi')},
               jar=None, bearer=SEC1)
check('the revoked key is 403', code == 403, (code, d))
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('hi')},
               jar=None, bearer=SEC2)
check('the other key still works', code == 200, (code, d))
settle(2)
code, d = curl('POST', API + '/accounts/' + SHIP + '/refund', {'amount': 1000, 'note': 'gate', 'ref': 'gate-refund'})
check('a refund answers 200', code == 200, (code, d))
settle()
code, d = curl('POST', API + '/accounts/' + SHIP + '/refund', {'amount': 1000, 'note': 'gate', 'ref': 'gate-refund'})
check('a repeated ref is 409', code == 409 and 'already recorded' in err_of(d), (code, d))

code, acct = curl('GET', API + '/accounts/' + SHIP)
rows = dictish(acct).get('ledger', [])
fold = 0
for r in rows:
    fold += r.get('amount', 0) if r.get('kind') == 'credit' else -r.get('amount', 0)
check('the cached balance equals the fold over the ledger',
      dictish(dictish(acct).get('account')).get('balance') == fold, (fold, dictish(acct).get('account')))

code, d = curl('POST', API + '/accounts/' + SHIP + '/close')
check('the account closes', code == 200, (code, d))
settle()
code, d = curl('POST', V1 + '/chat/completions', {'model': 'stub/alpha', 'messages': message('hi')},
               jar=None, bearer=SEC2)
check('a key on a closed account is 403', code == 403, (code, d))
code, d = curl('POST', API + '/accounts/' + SHIP + '/keys', {'name': 'after'})
check('a mint on a closed account is 409', code == 409, (code, d))
# the account ops are in the ring now; a deletion later in this run
# scrubs every row that names the ship, so they are checked here
code, log = curl('GET', API + '/log')
ops = set(r.get('op') for r in (log if isinstance(log, list) else []))
for op in ('open-account', 'add-key', 'credit', 'debit', 'refund', 'drop-key', 'close-account'):
    check('the ring holds an entry for ' + op, op in ops, sorted(ops))

print('the stub pay page')
PAY = HOST + '/apps/armillary/pay/stub'
code, d = curl('GET', PAY + '?ship=' + SHIP + '&nonce=gate-nonce', jar=None)
check('the pay page answers 200 without a cookie', code == 200 and 'Pay' in str(d), (code, str(d)[:200]))
code, d = curl('GET', PAY + '?ship=nope&nonce=gate-nonce', jar=None)
check('a pay page for a bad ship is 400', code == 400, (code, d))
code, d = curl('POST', PAY, {'ship': SHIP, 'nonce': 'gate-nonce'}, jar=None)
check('a nonce that is not a checkout is 404', code == 404 and 'no such checkout' in err_of(d), (code, d))
# stub mode moves no money, so it never credits another ship
code, d = curl('POST', PAY, {'ship': '~feb' if SHIP != '~feb' else '~nec', 'nonce': 'gate-nonce'}, jar=None)
check('the stub page credits no other ship', code == 403 and 'this ship alone' in err_of(d), (code, d))
curl('PUT', API + '/settings', {'markup_pct': MARKUP, 'min_topup': 5000000, 'public_url': '',
                                'mode': 'live', 'refuse_comets': False})
settle()
code, d = curl('POST', PAY, {'ship': SHIP, 'nonce': 'gate-nonce'}, jar=None)
check('the stub rail is refused in live mode', code == 403 and 'stub mode only' in err_of(d), (code, d))
curl('PUT', API + '/settings', {'markup_pct': MARKUP, 'min_topup': 5000000, 'public_url': '',
                                'mode': 'stub', 'refuse_comets': False})
settle()

print('stripe: the settings')
code, d = settings(stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC,
                   stripe_url=SSTUB, public_url=HOST, mode='live')
check('PUT /api/settings takes the two Stripe secrets', code == 200, (code, d))
settle()
code, d = curl('GET', API + '/settings')
check('the key reads masked', dictish(d).get('stripe_key', '').endswith('gate')
      and 'sk_test' not in dictish(d).get('stripe_key', ''), d)
check('the signing secret reads masked',
      dictish(d).get('stripe_webhook_secret', '').endswith('gate')
      and 'whsec_' not in dictish(d).get('stripe_webhook_secret', ''), d)
check('the stripe url is not masked', dictish(d).get('stripe_url') == SSTUB, d)
code, d = settings(stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB,
                   public_url=HOST, mode='live')
settle()
code, d = curl('GET', API + '/settings')
check('a blank secret keeps the stored one',
      dictish(d).get('stripe_key', '').endswith('gate')
      and dictish(d).get('stripe_webhook_secret', '').endswith('gate'), d)
code, d = settings(stripe_key=STRIPE_KEY, stripe_webhook_secret=None, stripe_url=SSTUB,
                   public_url=HOST, mode='live')
check('live mode with a key and no signing secret is 400 naming the field',
      code == 400 and 'stripe_webhook_secret' in err_of(d), (code, d))
settle()
code, d = curl('GET', API + '/settings')
check('and the refused save changed nothing',
      dictish(d).get('stripe_webhook_secret', '').endswith('gate'), d)
code, d = settings(stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC, stripe_url=SSTUB,
                   public_url=HOST, mode='live')
check('with the signing secret beside it live mode saves', code == 200, (code, d))
settle()

print('stripe: the plans')
PLAN = {'id': 'pro', 'name': 'Pro', 'kind': 'subscription',
        'price': 2500000, 'credit': 3000000, 'interval': 'month'}
code, d = curl('POST', API + '/plans', PLAN)
check('POST /api/plans adds a plan', code == 200 and dictish(d).get('id') == 'pro', (code, d))
settle()
code, d = curl('POST', API + '/plans', PLAN)
check('a duplicate plan id is 409', code == 409, (code, d))
code, d = curl('POST', API + '/plans', {'id': 'bad', 'kind': 'subscription',
                                        'price': 1, 'credit': 1})
check('a subscription with no interval is 400 naming it',
      code == 400 and 'interval' in err_of(d), (code, d))
code, d = curl('POST', API + '/plans', {'id': 'ten', 'name': 'Ten', 'kind': 'topup',
                                        'price': 10000000, 'credit': 10000000})
check('a top-up plan needs no interval', code == 200, (code, d))
settle()
code, d = curl('GET', API + '/plans')
ids = [p.get('id') for p in (d if isinstance(d, list) else [])]
check('GET /api/plans lists them by id', code == 200 and ids == ['pro', 'ten'], (code, d))
code, d = curl('PUT', API + '/plans/pro', dict(PLAN, name='Pro two'))
check('PUT /api/plans/<id> edits it', code == 200 and dictish(d).get('name') == 'Pro two', (code, d))
code, d = curl('PUT', API + '/plans/nope', PLAN)
check('an unknown plan on PUT is 409', code == 409, (code, d))
settle()
code, d = curl('POST', API + '/plans/pro/stripe', {})
PRICE = dictish(d).get('stripe_price', '')
check('POST /api/plans/<id>/stripe fills stripe_price',
      code == 200 and PRICE.startswith('price_'), (code, d))
code, d = curl('POST', API + '/plans/ten/stripe', {})
check('a top-up plan needs no Stripe price', code == 400 and 'kind' in err_of(d), (code, d))
settle()
code, d = curl('PUT', API + '/plans/pro', dict(PLAN, name='Pro two'))
check('an edit keeps the Stripe price', dictish(d).get('stripe_price') == PRICE, d)
settle()

print('stripe: a subscription holds its plan')
# the only way onto an account is the channel, so the ship is briefly
# its own customer, which is what the single-ship shape is for. The
# account was closed above, and a closed account is not reopened by a
# hello, so it is dropped first and the hello makes a fresh one.
curl('DELETE', API + '/accounts/' + SELF)
settle()
code, d = curl('PUT', API + '/vendor', {'ship': SELF})
check('the ship is its own customer for this check', code == 200, (code, d))
settle(3)
code, co = curl('POST', API + '/checkout', {'rail': 'stripe', 'plan': 'pro'}, timeout=120)
url = dictish(co).get('url', '')
check('a subscription checkout answers a stub session url',
      code == 200 and '/stub/pay/' in url, (code, co))
code, d = curl('POST', url, jar=None)
check('paying the stub session answers the record', code == 200, (code, str(d)[:200]))
sub = {}
for _ in range(15):
    settle(2)
    code, acct = curl('GET', API + '/accounts/' + SELF)
    sub = dictish(dictish(acct).get('subscription'))
    if sub.get('active'):
        break
check('the account shows an active subscription with its Stripe id',
      sub.get('active') is True and str(sub.get('id', '')).startswith('sub_'), sub)
check('the owner detail names the plan', dictish(acct).get('plan') == 'pro', dictish(acct).get('plan'))
code, d = curl('DELETE', API + '/plans/pro')
check('a plan an open subscription names cannot be deleted',
      code == 409 and 'subscription' in err_of(d), (code, d))
code, d = curl('POST', API + '/accounts/' + SELF + '/clear-subscription')
check('the owner can clear a subscription', code == 200, (code, d))
settle(2)
code, d = curl('DELETE', API + '/plans/pro')
check('with the subscription cleared the plan goes', code == 200, (code, d))
curl('PUT', API + '/vendor', {'ship': ''})
curl('DELETE', API + '/accounts/' + SELF)
settle()

print('stripe: the webhook')
code, d = hook('checkout.session.completed', 'cs_nope', sig='t=1,v1=deadbeef')
check('a bad signature is 400', code == 400 and err_of(d) == 'signature', (code, d))
code, d = hook('checkout.session.completed', 'cs_nope', sig='')
check('a missing signature is 400 when the secret is set', code == 400, (code, d))
code, d = hook('payment_intent.succeeded', 'pi_1')
check('an unrelated event is 200 and does nothing', code == 200 and dictish(d).get('ok') is True, (code, d))
before = ledger()
code, d = hook('checkout.session.completed', 'cs_does_not_exist')
check('a completed event naming an unknown session is 200', code == 200, (code, d))
settle(2)
check('and credits nothing', len(ledger()) == len(before), (len(before), len(ledger())))

print('stripe: a live endpoint with no signing secret')
code, d = settings(stripe_key=None, stripe_webhook_secret=None, stripe_url=SSTUB,
                   public_url=HOST, mode='live')
check('live mode with no key and no secret saves', code == 200, (code, d))
settle()
code, d = hook('checkout.session.completed', 'cs_nope', sig='')
check('the webhook in live mode with no signing secret is 400',
      code == 400 and err_of(d) == 'signature: no signing secret configured', (code, d))
code, d = settings(stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC, stripe_url=SSTUB,
                   public_url=HOST, mode='live')
check('the Stripe settings go back', code == 200, (code, d))
settle()

print('stripe: the return page')
code, text = page(RETURN + '?ship=' + SHIP + '&cancelled=1')
check('the return page with cancelled=1 is 200 and says cancelled',
      code == 200 and 'cancelled' in text.lower(), (code, text[:200]))
code, text = page(RETURN + '?ship=' + SHIP)
check('the return page without a sid says pending',
      code == 200 and 'pending' in text.lower(), (code, text[:200]))
# a sid none of the ship's checkouts holds: the page stays pending and
# Stripe is never asked, so a stranger cannot spend the vendor's calls
gets = stub_state().get('session_gets', 0)
code, text = page(RETURN + '?ship=' + SHIP + '&sid=cs_stub_never_issued')
check('the return page with an unknown sid says pending',
      code == 200 and 'pending' in text.lower(), (code, text[:200]))
code, text = page(RETURN + '?ship=' + SHIP + '&sid=cs_x/../../v1/customers')
check('and a sid with a slash says pending too', code == 200 and 'pending' in text.lower(), (code, text[:200]))
check('and neither asked Stripe anything', stub_state().get('session_gets', 0) == gets, (gets, stub_state().get('session_gets')))
settings()
settle()

print('btcpay: the settings')
code, d = settings(stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC, stripe_url=SSTUB,
                   public_url=HOST, mode='live', btcpay_url=BSTUB + '/',
                   btcpay_store=BTC_STORE, btcpay_key=BTC_KEY, btcpay_webhook_secret=WHSEC)
check('PUT /api/settings takes the two BTCPay secrets', code == 200, (code, d))
settle()
code, d = curl('GET', API + '/settings')
check('the btcpay key reads masked', dictish(d).get('btcpay_key', '').endswith('1234')
      and 'btcpay-gate' not in dictish(d).get('btcpay_key', ''), d)
check('the btcpay webhook secret reads masked',
      dictish(d).get('btcpay_webhook_secret', '').endswith('gate')
      and 'whsec_' not in dictish(d).get('btcpay_webhook_secret', ''), d)
check('the btcpay url is not masked and loses its trailing slash',
      dictish(d).get('btcpay_url') == BSTUB, d)
check('the store id is not masked', dictish(d).get('btcpay_store') == BTC_STORE, d)
code, d = settings(stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB,
                   public_url=HOST, mode='live', btcpay_url=BSTUB,
                   btcpay_store=BTC_STORE, btcpay_key='', btcpay_webhook_secret='')
settle()
code, d = curl('GET', API + '/settings')
check('a blank BTCPay secret keeps the stored one',
      dictish(d).get('btcpay_key', '').endswith('1234')
      and dictish(d).get('btcpay_webhook_secret', '').endswith('gate'), d)
code, d = settings(stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB,
                   public_url=HOST, mode='live', btcpay_url=BSTUB,
                   btcpay_store=BTC_STORE, btcpay_key='', btcpay_webhook_secret=None)
check('live mode with a BTCPay key and no BTCPay secret is refused',
      code == 400 and 'btcpay_webhook_secret' in err_of(d), (code, d))
code, d = settings(stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB,
                   public_url=HOST, mode='live', btcpay_url=BSTUB,
                   btcpay_store=BTC_STORE, btcpay_key=None, btcpay_webhook_secret=None)
check('live mode with no BTCPay key and no secret saves', code == 200, (code, d))
settle()
code, d = btc_hook('InvoiceSettled', 'inv_nope', sig='')
check('the BTCPay webhook in live mode with no signing secret is 400',
      code == 400 and err_of(d) == 'signature: no signing secret configured', (code, d))
code, d = settings(stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB,
                   public_url=HOST, mode='live', btcpay_url=BSTUB,
                   btcpay_store=BTC_STORE, btcpay_key=BTC_KEY, btcpay_webhook_secret=WHSEC)
check('the BTCPay settings go back', code == 200, (code, d))
settle()

print('btcpay: the webhook')
code, d = btc_hook('InvoiceSettled', 'inv_nope', sig='sha256=deadbeef')
check('a bad BTCPay signature is 401', code == 401 and err_of(d) == 'signature', (code, d))
code, d = btc_hook('InvoiceSettled', 'inv_nope', sig='')
check('a missing BTCPay signature is 401 when the secret is set', code == 401, (code, d))
code, d = btc_hook('InvoicePaymentSettled', 'inv_1')
check('an unrelated BTCPay event is 200 and does nothing',
      code == 200 and dictish(d).get('ok') is True, (code, d))
before = ledger()
code, d = btc_hook('InvoiceSettled', 'inv_does_not_exist')
check('a settled event naming an unknown invoice is 200', code == 200, (code, d))
settle(2)
check('and credits nothing', len(ledger()) == len(before), (len(before), len(ledger())))

print('btcpay: the return page')
code, text = page(RETURN + '?ship=' + SHIP + '&nonce=not-a-row&rail=btcpay')
check('the btcpay return page with an unknown nonce is 200 and says pending',
      code == 200 and 'pending' in text.lower(), (code, text[:200]))
settings()
settle()

print('leases: the setting')
code, d = settings(lease_provider='stub')
check('PUT /api/settings takes a lease provider', code == 200, (code, d))
settle()
code, d = curl('GET', API + '/settings')
check('the lease provider round-trips unmasked',
      dictish(d).get('lease_provider') == 'stub', d)
check('the two checkout lifetimes round-trip',
      dictish(d).get('stripe_minutes') == 1440 and dictish(d).get('btcpay_minutes') == 60, d)
code, d = settings(lease_provider='stub', stripe_minutes=0)
settle()
code, d = curl('GET', API + '/settings')
check('a zero lifetime is kept, not defaulted away',
      dictish(d).get('stripe_minutes') == 0, d)
settings()
settle()

print('the tick')
code, d = curl('POST', API + '/tick', {})
check('POST /api/tick answers ok', code == 200 and dictish(d).get('ok') is True, (code, d))
code, d = curl('GET', API + '/tick')
check('GET /api/tick is not a route', code == 404, (code, d))

print('the audit ring')
code, log = curl('GET', API + '/log')
text = json.dumps(log)
ops = set(r.get('op') for r in (log if isinstance(log, list) else []))
check('GET /api/log answers the ring', code == 200 and isinstance(log, list) and len(log) > 0, (code, str(log)[:200]))
for op in ('set-provider', 'set-catalog', 'set-plan', 'drop-plan',
           'stripe.webhook', 'btcpay.webhook'):
    check('the ring holds an entry for ' + op, op in ops, sorted(ops))
check('the ring never carries a secret', 'stub-key' not in text and 'prov-key' not in text and
      STRIPE_KEY not in text and WHSEC not in text and BTC_KEY not in text
      and (SEC1 or 'x') not in text, text[:300])
out = raw('/tr/last')
check('tr/last reads ok after the last op', '"ok"' in out and 'stub-key' not in out, out[:200])

print('account deletion')
# Talon's Delete account button, with the ship as its own customer, so
# the vendor's answer is read locally; the two-ship shape is
# ship-matrix's. This runs last: a deletion scrubs every ring row that
# names the ship, and the ring checks above want those rows.
GROUP = '/sys/ames/usergroups/armillary/armillary-' + SELF.lstrip('~') + '.grp/who.ships'
code, d = curl('POST', API + '/delete-account', jar=None)
check('delete-account without the cookie is 403', code == 403, (code, d))
curl('PUT', API + '/vendor', {'ship': ''})
settle()
code, d = curl('POST', API + '/delete-account')
check('delete-account with no vendor is 409 vendor: not set',
      code == 409 and err_of(d) == 'vendor: not set', (code, d))
settings(stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC, stripe_url=SSTUB,
         public_url=HOST, mode='live')
settle()
curl('PUT', API + '/vendor', {'ship': SELF})
settle(3)
code, k = curl('POST', API + '/keys', {'name': 'phone'}, timeout=120)
check('the ship holds a key again', code == 200 and '.' in dictish(k).get('secret', ''), (code, k))
code, d = curl('GET', API + '/inference')
check('its inference answer is not free while own_free is off', code == 200 and dictish(d).get('free') is False, (code, d))
live = dict(stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC, stripe_url=SSTUB, public_url=HOST, mode='live')
settings(own_free=True, **live)
settle()
code, d = curl('GET', API + '/inference')
check('and free with it on, so an app does not wait on a balance', code == 200 and dictish(d).get('free') is True, (code, d))
settings(**live)
settle()
code, d = curl('POST', API + '/accounts/' + SELF + '/credit',
               {'amount': 1000000, 'rail': 'owner', 'ref': 'del-1'})
check('and a dollar', code == 200, (code, d))
code, co = curl('POST', API + '/checkout', {'rail': 'stripe', 'amount': 10000000}, timeout=120)
SID = dictish(co).get('url', '').rsplit('/', 1)[-1]
check('a card checkout opens a session on the stub', code == 200 and SID.startswith('cs_'), (code, co))
code, acct = curl('GET', API + '/accounts/' + SELF)
CUS = dictish(dictish(acct).get('account')).get('stripe_customer', '')
check('the account holds a Stripe customer', CUS.startswith('cus_'), dictish(acct).get('account'))
groups = ball(HOST, JAR, GROUP)
check('the ship has its usergroup', SELF in groups, groups[:120])
curl('POST', SSTUB + '/stub/broken/on', jar=None)
code, d = curl('POST', API + '/delete-account', timeout=120)
check('with Stripe down the delete is 502 with the reason',
      code == 502 and 'stripe answered 503' in err_of(d), (code, d))
code, acct = curl('GET', API + '/accounts/' + SELF)
check('and the account is still there with its dollar',
      code == 200 and dictish(dictish(acct).get('account')).get('balance') == 1000000, (code, acct))
code, d = curl('GET', API + '/account')
check('and the ship keeps its vendor', dictish(d).get('vendor') == SELF, d)
code, d = curl('GET', API + '/keys')
check('and its key', isinstance(d, list) and len(d) == 1, d)
curl('POST', SSTUB + '/stub/broken/off', jar=None)
# the session was paid a moment ago and its webhook has not arrived
code, d = curl('POST', SSTUB + '/stub/pay-quietly/' + SID, jar=None)
check('the stub pays the session quietly', code == 200, (code, str(d)[:120]))
PI = dictish(d).get('payment_intent', '')
code, d = curl('POST', API + '/delete-account', timeout=120)
check('the delete is 200 deleted', code == 200 and dictish(d).get('deleted') is True, (code, d))
code, d = curl('GET', API + '/account')
check('the vendor setting is empty', dictish(d).get('vendor') == '', d)
code, d = curl('GET', API + '/inference')
check('GET /api/inference is 404 no key yet', code == 404 and 'no key yet' in err_of(d), (code, d))
code, d = curl('GET', API + '/keys')
check('the ship holds no key', d == [], d)
code, d = curl('GET', API + '/accounts/' + SELF)
check('the vendor has no account for the ship', code == 404, (code, d))
st = stub_state()
check('the stub saw the customer deleted',
      dictish(dictish(st.get('customers')).get(CUS)).get('deleted') is True, st.get('customers'))
refunds = [r for r in dictish(st.get('refunds')).values() if r.get('payment_intent') == PI]
check('the paid session was refunded', len(refunds) == 1, st.get('refunds'))
groups = ball(HOST, JAR, GROUP)
check('the usergroup is gone', SELF not in groups, groups[:120])
ix = raw('/key-index.json')
check('the key index names the ship nowhere', SELF not in ix, ix[:200])
code, log = curl('GET', API + '/log')
log = log if isinstance(log, list) else []
# the ship is its own customer here, so its own vendor rows name it
own = ('set-vendor', 'forget-vendor')
check('the audit ring names the ship nowhere',
      all(r.get('ship') != SELF for r in log if r.get('op') not in own),
      [r for r in log if r.get('ship') == SELF and r.get('op') not in own][:2])
check('and holds the deletion', any(r.get('op') == 'delete-account' and r.get('ok') for r in log),
      [r.get('op') for r in log[:10]])
inbox = raw('/tr/inbox')
check('the ship traffic ring names the ship nowhere', SELF not in inbox, inbox[:200])
code, d = hook('checkout.session.completed', SID)
check('the late webhook is 200', code == 200, (code, d))
settle(2)
code, d = curl('GET', API + '/accounts/' + SELF)
check('and opens no account', code == 404, (code, d))
check('and refunds nothing twice', len(dictish(stub_state().get('refunds'))) == len(dictish(st.get('refunds'))),
      stub_state().get('refunds'))
code, d = hook('customer.subscription.deleted', 'sub_gone')
settle(2)
code, log = curl('GET', API + '/log')
rows = [r for r in (log if isinstance(log, list) else []) if r.get('op') == 'stripe.webhook']
check('a subscription gone for a ship that is gone is a no-op',
      rows and rows[0].get('ok') is True and 'no account' in rows[0].get('why', ''), rows[:1])

print('account deletion: the vendor answers late')
curl('PUT', API + '/vendor', {'ship': SELF})
settle(3)
code, d = curl('GET', API + '/account')
check('a hello afterwards opens a fresh empty account',
      dictish(d).get('ship') == SELF and dictish(d).get('balance') == 0 and dictish(d).get('keys') == [], d)
code, co = curl('POST', API + '/checkout', {'rail': 'stripe', 'amount': 10000000}, timeout=120)
check('a second card checkout opens', code == 200, (code, co))
# the route waits thirty rounds of a one second nap and its own work, which
# runs past forty seconds on a loaded machine; sixty stays slower than it
curl('POST', SSTUB + '/stub/delay/60', jar=None)
code, d = curl('POST', API + '/delete-account', timeout=120)
NONCE = dictish(d).get('nonce', '')
check('with the vendor slow the delete is 202 queued with a nonce',
      code == 202 and dictish(d).get('queued') is True and NONCE, (code, d))
code, d = curl('GET', API + '/account')
check('and the vendor is forgotten all the same', dictish(d).get('vendor') == '', d)
ops = json.loads(raw('/client.json') or '{}').get('ops', {})
check('and the delete op is still queued, naming the vendor',
      dictish(ops.get(NONCE)).get('vendor') == SELF, ops)
gone = 0
for _ in range(30):
    settle(2)
    gone, d = curl('GET', API + '/accounts/' + SELF)
    if gone == 404:
        break
check('the vendor deletes the account once Stripe answers', gone == 404, gone)
done = {}
for _ in range(40):
    settle(3)
    ops = json.loads(raw('/client.json') or '{}').get('ops', {})
    done = dictish(ops.get(NONCE))
    if not done or done.get('done'):
        break
check('and the ship reads the answer and drops the op',
      not done or (done.get('done') and done.get('deleted')), done)

print('account deletion: bitcoin')
settings(stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC, stripe_url=SSTUB,
         btcpay_url=BSTUB, btcpay_store=BTC_STORE, btcpay_key=BTC_KEY,
         btcpay_webhook_secret=WHSEC, public_url=HOST, mode='live')
settle()
curl('PUT', API + '/vendor', {'ship': SELF})
settle(3)
code, co = curl('POST', API + '/checkout', {'rail': 'btcpay', 'amount': 10000000}, timeout=120)
INV1 = dictish(co).get('url', '').rsplit('/', 1)[-1]
check('a bitcoin checkout opens an invoice', code == 200 and INV1.startswith('inv_'), (code, co))
code, co = curl('POST', API + '/checkout', {'rail': 'btcpay', 'amount': 20000000}, timeout=120)
INV2 = dictish(co).get('url', '').rsplit('/', 1)[-1]
check('and a second one', code == 200 and INV2.startswith('inv_'), (code, co))
code, d = curl('POST', BSTUB + '/stub/settle-quietly/' + INV1, jar=None)
check('the stub settles the first quietly', code == 200, (code, str(d)[:120]))
code, d = curl('POST', API + '/delete-account', timeout=120)
check('the delete is 200', code == 200 and dictish(d).get('deleted') is True, (code, d))
code, bst = curl('GET', BSTUB + '/stub/state', jar=None)
inv = dictish(dictish(bst).get('invoices'))
check('the unpaid invoice is marked invalid', dictish(inv.get(INV2)).get('status') == 'Invalid', inv.get(INV2))
check('the settled one is left as it is', dictish(inv.get(INV1)).get('status') == 'Settled', inv.get(INV1))
code, due = curl('GET', API + '/refunds-due')
due = due if isinstance(due, list) else []
check('the settled payment is recorded for the owner to refund',
      len(due) == 1 and due[0].get('id') == INV1 and due[0].get('amount') == 10000000
      and due[0].get('rail') == 'btcpay' and 'ship' not in due[0], (code, due))
code, d = curl('POST', API + '/refunds-due/done', {'id': INV1})
check('the owner marks it refunded', code == 200, (code, d))
settle()
code, due = curl('GET', API + '/refunds-due')
check('and the record is gone', due == [], due)
code, d = curl('POST', API + '/refunds-due/done', {'id': INV1})
check('twice is 404', code == 404, (code, d))
code, d = btc_hook('InvoiceSettled', INV1)
settle(2)
code, d = curl('GET', API + '/accounts/' + SELF)
check('a late bitcoin webhook opens no account', code == 404, (code, d))

print('keys belong to their vendor')
settings()
settle()
curl('PUT', API + '/vendor', {'ship': SELF})
settle(3)
code, k = curl('POST', API + '/keys', {'name': 'own'}, timeout=120)
kid = dictish(k).get('secret', '').split('.')[0]
check('a key from this ship', code == 200 and kid != '', (code, k))
code, d = curl('GET', API + '/inference')
check('the inference answer carries it', code == 200 and dictish(d).get('key', '').startswith(kid + '.'), (code, str(d)[:80]))
curl('PUT', API + '/vendor', {'ship': '~zod'})
settle(2)
code, d = curl('GET', API + '/inference')
check('another vendor is not handed this ship\'s key', code == 404 and 'no key' in err_of(d), (code, str(d)[:80]))
code, d = curl('GET', API + '/keys')
check('and its Keys view lists none', d == [], d)
curl('PUT', API + '/vendor', {'ship': SELF})
settle(2)
code, d = curl('GET', API + '/inference')
check('switching back finds the key again', code == 200 and dictish(d).get('key', '').startswith(kid + '.'), (code, str(d)[:80]))
curl('POST', API + '/delete-account', timeout=120)
settle(2)

print('unreachable vendor does not block local reads or switching')
curl('POST', API + '/providers', {'id': 'stub', 'name': 'Stub', 'kind': 'openai-compatible',
                                  'base_url': STUB, 'api_key': 'stub-key'})
settle()
own_cat = [{'id': 'stub/alpha', 'provider': 'stub', 'upstream': 'stub/alpha', 'in': IN, 'out': OUT, 'enabled': True}]
curl('PUT', API + '/catalog', own_cat)
curl('POST', API + '/plans', {'id': 'ten', 'name': 'Ten', 'kind': 'topup', 'price': 10000000, 'credit': 10000000})
settle()
curl('PUT', API + '/vendor', {'ship': '~zod'})
settle(1)
# queue an op and wait past nap ~s2 so client.sig is actively inside take-peek on ~zod
code, qco = curl('POST', API + '/checkout', {'rail': 'stripe', 'amount': 10000000, 'wait': False})
check('checkout queues while vendor is unreachable', code == 202 and dictish(qco).get('nonce'), (code, qco))
settle(4)
t0 = time.time()
code, ocat = curl('GET', API + '/catalog?own=1', timeout=10)
check('GET /api/catalog?own=1 reads local catalog fast with unreachable vendor',
      code == 200 and isinstance(ocat, list) and len(ocat) == 1 and time.time() - t0 < 8,
      (code, ocat, round(time.time() - t0, 2)))
t0 = time.time()
code, opl = curl('GET', API + '/plans?own=1', timeout=10)
check('GET /api/plans?own=1 reads local plans fast with unreachable vendor',
      code == 200 and isinstance(opl, list) and any(p.get('id') == 'ten' for p in opl) and time.time() - t0 < 8,
      (code, opl, round(time.time() - t0, 2)))
t0 = time.time()
code, sv = curl('PUT', API + '/vendor', {'ship': SELF}, timeout=15)
check('PUT /api/vendor switches to self fast while old vendor is unreachable',
      code == 200 and dictish(sv).get('ok') is True and time.time() - t0 < 10,
      (code, sv, round(time.time() - t0, 2)))
ops_after = json.loads(raw('/client.json') or '{}').get('ops', {})
check('old pending checkout op for unreachable vendor is dropped on switch',
      dictish(qco).get('nonce') not in ops_after, ops_after)
t0 = time.time()
code, k2 = curl('POST', API + '/keys', {'name': 'after-unreachable'}, timeout=20)
check('POST /api/keys mints quickly after switching away from unreachable vendor',
      code == 200 and bool(dictish(k2).get('secret')) and time.time() - t0 < 15,
      (code, k2, round(time.time() - t0, 2)))
# a pending delete-account on a dead vendor must survive vendor switch AND not block minting on self
curl('PUT', API + '/vendor', {'ship': '~zod'})
settle(1)
code, ddel = curl('POST', API + '/delete-account', timeout=60)
dnonce = dictish(ddel).get('nonce', '')
check('delete-account on unreachable ~zod queues 202', code == 202 and bool(dnonce), (code, ddel))
curl('PUT', API + '/vendor', {'ship': SELF})
settle(1)
ops_del = json.loads(raw('/client.json') or '{}').get('ops', {})
check('vendor-scoped delete op survives switch to self', dnonce in ops_del, ops_del)
t0 = time.time()
code, k3 = curl('POST', API + '/keys', {'name': 'with-dead-delete'}, timeout=20)
check('POST /api/keys mints quickly despite pending delete-account on dead ~zod',
      code == 200 and bool(dictish(k3).get('secret')) and time.time() - t0 < 15,
      (code, k3, round(time.time() - t0, 2)))
curl('DELETE', API + '/plans/ten')
curl('PUT', API + '/catalog', [])
curl('DELETE', API + '/providers/stub')
curl('PUT', API + '/vendor', {'ship': ''})
settle(2)

print('host billing, usage, and in-situ top-up')
HB_PORT = os.environ.get('HOST_BILLING_PORT', '3414')
HB_STUB = 'http://127.0.0.1:' + HB_PORT
code, hbw = curl('GET', HOST + '/apps/armillary/widget.js')
check('GET /apps/armillary/widget.js answers 200', code == 200 and 'ArmillaryWidget' in str(hbw), (code, str(hbw)[:120]))
code, _ = curl('GET', HOST + '/apps/armillary/widget.js', jar=None)
check('widget.js without cookie is 403', code == 403, code)
code, u0 = curl('GET', API + '/usage')
check('GET /api/usage answers 200 unconfigured', code == 200 and dictish(u0).get('configured') is False, (code, u0))
code, _ = curl('GET', API + '/usage', jar=None)
check('GET /api/usage without cookie is 403', code == 403, code)
code, hb0 = curl('GET', API + '/host-billing')
check('GET /api/host-billing answers 200 unlinked', code == 200 and dictish(hb0).get('linked') is False, (code, hb0))
# SSRF and validation rejections
for bad_label, bad_url in [
    ('non-loopback http', 'http://billing.example.com/api/topup'),
    ('https metadata IP', 'https://169.254.169.254/latest'),
    ('https hex IP', 'https://0x7f.0.0.1/topup'),
    ('https localdomain', 'https://host.localdomain/topup'),
    ('https userinfo', 'https://user:pass@billing.example.com/topup'),
]:
    code, br = curl('PUT', API + '/host-billing', {'url': bad_url, 'token': 'tok_hb_test', 'enabled': True})
    check('PUT /api/host-billing rejects ' + bad_label, code == 400, (code, br))
code, _ = curl('PUT', API + '/host-billing', {'url': 'https://billing.example.com/topup', 'token': 'bad\r\ntok', 'enabled': True})
check('PUT /api/host-billing rejects control chars in token', code == 400, code)
# loopback http is rejected in live mode and allowed in stub mode
settings(mode='live', stripe_key='', stripe_webhook_secret='', btcpay_key='', btcpay_webhook_secret='')
settle()
code, _ = curl('PUT', API + '/host-billing', {'url': HB_STUB + '/api/topup', 'token': 'tok_hb_test', 'enabled': True})
check('PUT /api/host-billing rejects loopback http in live mode', code == 400, code)
settings(mode='stub')
settle()
code, hb1 = curl('PUT', API + '/host-billing', {
    'url': HB_STUB + '/api/topup', 'token': 'tok_hb_test',
    'label': 'Infinitum Stub', 'card_hint': 'Visa 4242', 'enabled': True,
})
check('PUT /api/host-billing links loopback stub in stub mode and masks token',
      code == 200 and dictish(hb1).get('linked') is True and 'tok_hb_test' not in json.dumps(hb1),
      (code, hb1))
settle()
# round-trip masked token preserves secret; changing URL clears it
code, hb2 = curl('PUT', API + '/host-billing', {
    'url': HB_STUB + '/api/topup', 'token': dictish(hb1).get('token', ''),
    'label': 'Infinitum Stub', 'card_hint': 'Visa 4242', 'enabled': True,
})
check('masked round-trip preserves token', code == 200 and dictish(hb2).get('linked') is True, (code, hb2))
settle()
code, hb3 = curl('PUT', API + '/host-billing', {
    'url': 'https://other.example.com/api/topup', 'token': dictish(hb1).get('token', ''), 'enabled': True,
})
check('URL change without new token clears secret', code == 200 and dictish(hb3).get('linked') is False, (code, hb3))
settle()
# re-link to local fake-host-billing.py stub and exercise all outcomes
curl('POST', HB_STUB + '/stub/reset', {}, jar=None)
curl('PUT', API + '/host-billing', {
    'url': HB_STUB + '/api/topup', 'token': 'tok_hb_test',
    'label': 'Infinitum Stub', 'card_hint': 'Visa 4242', 'enabled': True,
})
curl('PUT', API + '/vendor', {'ship': SELF})
settle(2)
code, u1 = curl('GET', API + '/usage?fresh=1')
check('GET /api/usage?fresh=1 reports configured self vendor and linked card',
      code == 200 and dictish(u1).get('configured') is True
      and dictish(dictish(u1).get('topup')).get('method') == 'stored-card',
      (code, u1))
# idempotency_key is required for stored-card top-up
code, r_noidem = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'wait': False})
check('POST /api/topup without idempotency_key is 400', code == 400, (code, r_noidem))
# charge-time live-mode check refuses a previously saved loopback URL with 409
settings(mode='live', stripe_key='', stripe_webhook_secret='', btcpay_key='', btcpay_webhook_secret='')
settle()
code, r_live_loop = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_live_loop', 'wait': False})
check('POST /api/topup refuses loopback host-billing URL in live mode with 409', code == 409, (code, r_live_loop))
settings(mode='stub')
settle()
# paid + idempotent replay returns same charge_id
code, r_paid = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_paid_1', 'wait': False})
cid1 = dictish(r_paid).get('charge_id', '')
check('POST /api/topup stored-card paid returns 200 with charge_id',
      code == 200 and dictish(r_paid).get('status') == 'paid' and bool(cid1), (code, r_paid))
code, r_paid2 = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_paid_1', 'wait': False})
check('retrying with the same idempotency_key replays charge_id',
      code == 200 and dictish(r_paid2).get('charge_id') == cid1, (code, r_paid2))
code, r_diff = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 10000000, 'idempotency_key': 'gate_paid_1', 'wait': False})
check('reusing an idempotency_key with a different amount is 409', code == 409, (code, r_diff))
# pending outcome is 202 ambiguous without fallback
curl('POST', HB_STUB + '/stub/mode', {'mode': 'pending'}, jar=None)
code, r_pend = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_pend_1', 'wait': False})
check('stored-card pending answers 202 ambiguous without fallback',
      code == 202 and dictish(r_pend).get('status') == 'pending'
      and dictish(r_pend).get('ambiguous') is True and dictish(r_pend).get('fallback_available') is False,
      (code, r_pend))
# requires_action outcome returns 200 with safe https url
curl('POST', HB_STUB + '/stub/mode', {'mode': 'requires_action'}, jar=None)
code, r_act = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_act_1', 'wait': False})
check('stored-card requires_action answers 200 with confirmation url',
      code == 200 and dictish(r_act).get('status') == 'requires_action'
      and dictish(r_act).get('url', '').startswith('https://'), (code, r_act))
# 402 decline is definite non-ambiguous refusal with fallback_available
curl('POST', HB_STUB + '/stub/mode', {'mode': '402'}, jar=None)
code, r_402 = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_402_1', 'wait': False})
check('stored-card 402 decline is definite refusal with fallback',
      code == 402 and dictish(r_402).get('ambiguous') is False and dictish(r_402).get('fallback_available') is True,
      (code, r_402))
# 401 bad token is definite non-ambiguous refusal with fallback_available
curl('POST', HB_STUB + '/stub/mode', {'mode': '401'}, jar=None)
code, r_401 = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_401_1', 'wait': False})
check('stored-card 401 bad token is definite refusal with fallback',
      code == 502 and dictish(r_401).get('ambiguous') is False and dictish(r_401).get('fallback_available') is True,
      (code, r_401))
# 500 error (even with fallback:true) is ambiguous and suppresses fallback
curl('POST', HB_STUB + '/stub/mode', {'mode': '500'}, jar=None)
code, r_500 = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_500_1', 'wait': False})
check('stored-card 500 suppresses checkout fallback as ambiguous',
      code == 502 and dictish(r_500).get('ambiguous') is True and dictish(r_500).get('fallback_available') is False,
      (code, r_500))
# 409 no_saved_card on explicit stored-card returns 409 fallback_available, and on auto falls back to checkout
curl('POST', HB_STUB + '/stub/mode', {'mode': '409'}, jar=None)
code, r_409 = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_409_1', 'wait': False})
check('stored-card 409 no_saved_card offers fallback',
      code == 409 and dictish(r_409).get('fallback_available') is True and dictish(r_409).get('ambiguous') is False,
      (code, r_409))
code, r_auto_fb = curl('POST', API + '/topup', {'rail': 'auto', 'amount': 5000000, 'idempotency_key': 'gate_autofb_1', 'wait': False})
check('auto top-up on 409 no_saved_card falls back to checkout',
      code in (200, 202) and dictish(r_auto_fb).get('method') == 'checkout', (code, r_auto_fb))
# auto with sub-dollar amount falls back to checkout instead of 400
curl('POST', HB_STUB + '/stub/mode', {'mode': 'paid'}, jar=None)
code, r_sub = curl('POST', API + '/topup', {'rail': 'auto', 'amount': 500000, 'wait': False})
check('auto top-up below $1 falls back to checkout',
      code in (200, 202) and dictish(r_sub).get('method') == 'checkout', (code, r_sub))
# concurrent lock: two simultaneous slow stored-card charges yield one 200 and one 409
curl('POST', HB_STUB + '/stub/mode', {'mode': 'slow-paid', 'delay': 1.5}, jar=None)
import concurrent.futures
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
    f1 = pool.submit(curl, 'POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_lock_1', 'wait': False})
    time.sleep(0.25)
    f2 = pool.submit(curl, 'POST', API + '/topup', {'rail': 'stored-card', 'amount': 5000000, 'idempotency_key': 'gate_lock_2', 'wait': False})
    c1, b1 = f1.result()
    c2, b2 = f2.result()
check('concurrent stored-card top-ups return one 200 and one 409',
      sorted([c1, c2]) == [200, 409], ((c1, b1), (c2, b2)))
# rolling 24h dollar cap blocks exceeding $1,000/24h with 429
# prior paid/pending/requires_action/500/lock checks already reserved $25
curl('POST', HB_STUB + '/stub/mode', {'mode': 'paid'}, jar=None)
code1, r_cap1 = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 500000000, 'idempotency_key': 'gate_cap_1', 'wait': False})
check('first $500 stored-card charge succeeds under $1,000 cap', code1 == 200, (code1, r_cap1))
code, r_cap = curl('POST', API + '/topup', {'rail': 'stored-card', 'amount': 500000000, 'idempotency_key': 'gate_cap_2', 'wait': False})
check('rolling 24h stored-card cap refuses over $1,000 with 429', code == 429, (code, r_cap))
# clean up host-billing link and vendor
code, hbd = curl('DELETE', API + '/host-billing')
check('DELETE /api/host-billing clears link', code == 200 and dictish(hbd).get('linked') is False, (code, hbd))
curl('PUT', API + '/vendor', {'ship': ''})
settle(2)

broom()
print()
if fails:
    print('FAILED: ' + ', '.join(fails))
    sys.exit(1)
print('ALL OK (%d checks)' % count[0])
