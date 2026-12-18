#!/usr/bin/env python3
"""ship-matrix.py HOST JAR [PEER PJAR]
The account channel over ames, end to end: a customer ship opens its
account on a vendor, is minted an inference key through the view only it
may peek, buys credit through the stub rail, spends it on a completion,
revokes the key, and at the end deletes its account. HOST like
http://localhost:8080 with JAR its owner cookie jar; with PEER and PJAR
the customer is that other ship, with two arguments it is HOST itself,
which the vendor allows. With VENDOR_DOWN and VENDOR_UP in the
environment, two shell commands that stop the vendor ship and start it
again (Ctrl-D in its dojo pane, then its boot line), the deletion is
also tried with the vendor offline. Suspending %grubbery instead
segfaulted vere 4.6 on the revive, so the ship is stopped whole.

The stub provider must already be listening on 127.0.0.1:3399 with the
key "stub-key", fake-stripe.py on 127.0.0.1:3400 and fake-btcpay.py on
127.0.0.1:3401, both with the secret "whsec_gate" and HOST as their ship
url: this script starts none of them. Exits 1 on any failure. Safe to
rerun: it sweeps the account, the provider and the plans it made, both
before it starts and after it finishes. PROVIDER_PORT, STRIPE_PORT,
BTCPAY_PORT and BRAVE_PORT in the environment move the stubs off 3399,
3400, 3401 and 3402, for a second set of ships beside the first."""
import json, os, subprocess, sys, time

HOST, JAR = sys.argv[1], sys.argv[2]
TWO = len(sys.argv) > 4
PEER = sys.argv[3] if TWO else HOST
PJAR = sys.argv[4] if TWO else JAR
VENDOR_DOWN = os.environ.get('VENDOR_DOWN', '')
VENDOR_UP = os.environ.get('VENDOR_UP', '')
PORT = os.environ.get('PROVIDER_PORT', '3399')
STUB = 'http://127.0.0.1:' + PORT
SPORT = os.environ.get('STRIPE_PORT', '3400')
SSTUB = 'http://127.0.0.1:' + SPORT
BPORT = os.environ.get('BTCPAY_PORT', '3401')
BSTUB = 'http://127.0.0.1:' + BPORT
WHSEC = 'whsec_gate'
STRIPE_KEY = 'sk_test_gate'
BTC_KEY = 'btcpay-gate-1234'
BTC_STORE = 'gatestore'
PLAN = {'id': 'gate-pro', 'name': 'Gate Pro', 'kind': 'subscription',
        'price': 2500000, 'credit': 3000000, 'interval': 'month'}
PLAN_CREDIT = PLAN['credit']
MARKUP = 130
COST_IN, COST_OUT = 3000000, 15000000
IN, OUT = 3900000, 19500000
DEBIT = 137                                    # 10 in and 5 out at those prices
TOPUP = 1000000
fails = []
count = [0]


def curl(method, url, body=None, jar=None, bearer=None, timeout=180):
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


def dictish(d):
    return d if isinstance(d, dict) else {}


def err_of(d):
    return dictish(dictish(d).get('error')).get('message', '')


def api(host):
    return host + '/apps/armillary/api'


def v1(host):
    return host + '/apps/armillary/v1'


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


def listing(host, jar, path):
    """a ball directory's listing, the names of what is in it"""
    peek, _ = kernel(host, jar)
    url = host + ('/grubbery/api/peek' + path + '/' if peek else '/grubbery/ball' + path + '?info=1')
    return subprocess.run(['curl', '-sL', '-m', '30', '-b', jar, url],
                          capture_output=True, text=True).stdout


def instance(host, jar):
    """the armillary instance's path in the ball"""
    return kernel(host, jar)[1] + '/desks/armillary.desk/desk/data/armillary.armillary_app'


def raw(host, jar, path):
    """a grub's text under the instance"""
    return ball(host, jar, instance(host, jar) + path)


def message(text):
    return [{'role': 'user', 'content': text}]


def settle(seconds=1.0):
    time.sleep(seconds)


def self_of(host, jar):
    """which ship this is, from its own account route"""
    code, d = curl('GET', api(host) + '/account', jar=jar)
    return dictish(d).get('self', '')


def fresh(host, jar, tries=4):
    """GET /api/account?fresh=1, which peeks the vendor first"""
    last = {}
    for _ in range(tries):
        code, d = curl('GET', api(host) + '/account?fresh=1', jar=jar, timeout=120)
        last = dictish(d)
        if last.get('ship'):
            return last
    return last


def wait_view(host, jar, ok, tries=6):
    """peek until the view satisfies ok, or give up and answer what it says"""
    last = {}
    for _ in range(tries):
        last = fresh(host, jar, tries=1)
        if ok(last):
            return last
        settle(2)
    return last


def ledger_of(host, jar, ship):
    code, d = curl('GET', api(host) + '/accounts/' + ship, jar=jar)
    return dictish(d).get('ledger', []) if code == 200 else []


VENDOR = self_of(HOST, JAR)
CUST = self_of(PEER, PJAR)
GROUP = 'armillary-' + CUST.lstrip('~')
print('vendor %s, customer %s' % (VENDOR or '?', CUST or '?'))
if not VENDOR or not CUST:
    print('FAILED: could not read the ships (is the cookie jar current?)')
    sys.exit(1)
if TWO and VENDOR == CUST:
    print('FAILED: HOST and PEER are the same ship')
    sys.exit(1)


def settings(host, jar, **over):
    """the whole settings document, with the fields this call changes"""
    doc = {'markup_pct': MARKUP, 'min_topup': 5000000, 'public_url': '',
           'mode': 'stub', 'refuse_comets': False, 'stripe_key': '',
           'stripe_webhook_secret': '', 'stripe_url': 'https://api.stripe.com',
           'btcpay_url': '', 'btcpay_store': '', 'btcpay_key': '',
           'btcpay_webhook_secret': '', 'lease_provider': '',
           'stripe_minutes': 1440, 'btcpay_minutes': 60, 'stub_open': TWO}
    doc.update(over)
    return curl('PUT', api(host) + '/settings', doc, jar=jar)


def stub_post(url):
    """a plain POST to a rail stub, no cookie and no body"""
    return curl('POST', url)


def page(url):
    out = subprocess.run(['curl', '-s', '-m', '120', '-w', '\n%{http_code}', url],
                         capture_output=True, text=True).stdout
    text, _, code = out.rpartition('\n')
    return int(code or 0), text


def refs_of(host, jar, ship):
    return [r.get('ref') for r in ledger_of(host, jar, ship)]


def vendor_answers():
    code, d = curl('GET', HOST + '/apps/armillary', timeout=5)
    return code != 0


def vendor_state(want, tries=60):
    """wait for the vendor's route to answer, or to stop answering"""
    for _ in range(tries):
        if vendor_answers() == want:
            return True
        settle(3)
    return vendor_answers() == want


def broom():
    # the customer's own keys go first, while it still has a vendor to
    # tell; a key this ship holds outlives the account otherwise
    code, held = curl('GET', api(PEER) + '/keys', jar=PJAR)
    for k in (held if isinstance(held, list) else []):
        curl('DELETE', api(PEER) + '/keys/' + str(k.get('id', '')), jar=PJAR)
        settle(0.3)
    curl('DELETE', api(PEER) + '/lease', jar=PJAR)
    curl('PUT', api(PEER) + '/vendor', {'ship': ''}, jar=PJAR)
    curl('DELETE', api(HOST) + '/accounts/' + CUST, jar=JAR)
    curl('PUT', api(HOST) + '/catalog', [], jar=JAR)
    curl('DELETE', api(HOST) + '/providers/stub', jar=JAR)
    curl('DELETE', api(HOST) + '/plans/' + PLAN['id'], jar=JAR)
    # no Brave key: the suite's search checks start from a vendor with none
    curl('PUT', api(HOST) + '/brave', {'key': None}, jar=JAR)
    # null clears a secret, blank would keep it
    settings(HOST, JAR, stripe_key=None, stripe_webhook_secret=None,
             btcpay_key=None, btcpay_webhook_secret=None, lease_provider='')
    settle()


broom()

print('the vendor has something to sell')
code, d = curl('PUT', api(HOST) + '/settings',
               {'markup_pct': MARKUP, 'min_topup': 5000000, 'public_url': '',
                'mode': 'stub', 'refuse_comets': False, 'stub_open': TWO}, jar=JAR)
check('the vendor is in stub mode', code == 200, (code, d))
settle()
code, d = curl('POST', api(HOST) + '/providers',
               {'id': 'stub', 'name': 'Stub', 'kind': 'openrouter',
                'base_url': STUB + '/v1', 'api_key': 'stub-key'}, jar=JAR)
check('the stub provider is there', code in (200, 409), (code, d))
settle()
code, d = curl('POST', api(HOST) + '/providers/stub/import', jar=JAR)
check('the catalog imports', code == 200, (code, d))
settle()
code, cat = curl('GET', api(HOST) + '/catalog', jar=JAR)
cat = cat if isinstance(cat, list) else []
for row in cat:
    if row.get('id') == 'stub/alpha':
        row['enabled'] = True
code, d = curl('PUT', api(HOST) + '/catalog', cat, jar=JAR)
check('stub/alpha is on sale', code == 200, (code, d))
settle()

print('hello')
code, d = curl('PUT', api(PEER) + '/vendor', {'ship': VENDOR}, jar=PJAR)
check('the customer names its vendor', code == 200, (code, d))
view = wait_view(PEER, PJAR, lambda v: v.get('ship') == CUST)
check('the view arrives with the customer as its ship', view.get('ship') == CUST, view)
check('a fresh account is empty', view.get('balance') == 0 and view.get('keys') == [], view)
check('the view names the vendor', view.get('vendor') == VENDOR, view.get('vendor'))
ships = ball(HOST, JAR, '/sys/ames/usergroups/armillary/' + GROUP + '.grp/who.ships')
check('the vendor made a group holding only that ship', CUST in ships and ships.count('~') == 1,
      (GROUP, ships[:200]))
noke = raw(PEER, PJAR, '/app-inference.json')
check('a customer with no key yet offers other apps nothing to call',
      dictish(json.loads(noke or '{}')).get('mode') in ('none', None) and not dictish(json.loads(noke or '{}')).get('key'),
      noke[:200])

print('a key over the channel')
code, k = curl('POST', api(PEER) + '/keys', {'name': 'phone'}, jar=PJAR, timeout=120)
secret = dictish(k).get('secret', '')
check('a mint answers a secret within thirty seconds', code == 200 and '.' in secret, (code, k))
kid = dictish(k).get('id', '')
code, d = curl('GET', api(PEER) + '/keys', jar=PJAR)
rows = d if isinstance(d, list) else []
check('the customer lists the key without its secret',
      len(rows) == 1 and rows[0].get('id') == kid and 'secret' not in rows[0], (code, d))
acct = wait_owner = None
for _ in range(10):
    code, acct = curl('GET', api(HOST) + '/accounts/' + CUST, jar=JAR)
    if len(dictish(acct).get('pending', [])) == 0 and len(dictish(acct).get('keys', [])) == 1:
        break
    settle(2)
check('the vendor holds one key and nothing pending',
      len(dictish(acct).get('keys', [])) == 1 and dictish(acct).get('pending') == [],
      {'keys': dictish(acct).get('keys'), 'pending': dictish(acct).get('pending')})
code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
check('the inference config is proxy mode with that key',
      code == 200 and dictish(inf).get('mode') == 'proxy' and dictish(inf).get('key') == secret,
      (code, inf))
check('the inference config names the proxy and what it sells',
      str(dictish(inf).get('base_url', '')).endswith('/apps/armillary/v1')
      and 'stub/alpha' in dictish(inf).get('models', []), inf)

print("the vendor's AI for its customers")
code, d = curl('PUT', api(HOST) + '/suggested', {'tiers': {'frontier': 'nope/never'}}, jar=JAR)
check('a tier the catalog does not sell is 400', code == 400 and 'catalog' in err_of(d), (code, d))
code, d = curl('PUT', api(HOST) + '/suggested', {'tiers': {'frontier': 'stub/alpha'}, 'features': {'assistant': 'zdr'}}, jar=JAR)
check('a feature on a tier with no model is 400', code == 400 and 'no model' in err_of(d), (code, d))
TIERS = {'frontier': 'stub/alpha', 'decision': 'typesafe/jev-1.13'}
FEATS = {'orrery_generator': 'frontier', 'assistant': 'frontier', 'orrery_decider': 'decision'}
code, d = curl('PUT', api(HOST) + '/suggested', {'tiers': TIERS, 'features': FEATS}, jar=JAR)
check('the vendor sets its tiers and the features on them, the decision tier outside the catalog', code == 200, (code, d))
settle(2)
code, sug = curl('GET', api(HOST) + '/suggested', jar=JAR)
REV = dictish(sug).get('rev', 0)
ms = dictish(dictish(sug).get('models'))
check('each feature resolves through its tier, default the frontier model',
      REV >= 1 and ms.get('orrery_generator') == 'stub/alpha' and ms.get('orrery_decider') == 'typesafe/jev-1.13'
      and ms.get('default') == 'stub/alpha', sug)
view = wait_view(PEER, PJAR, lambda v: dictish(v.get('suggested')).get('rev') == REV)
check('the customer view carries it', dictish(view.get('suggested')).get('rev') == REV, view.get('suggested'))
code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
check('the inference config carries it, and no search while the vendor has no Brave key',
      dictish(dictish(inf).get('suggested')).get('rev') == REV
      and dictish(inf).get('search') == {}, {'suggested': dictish(inf).get('suggested'), 'search': dictish(inf).get('search')})
filed = raw(PEER, PJAR, '/vendor-suggested.json')
check('and the file another app may read holds it',
      dictish(json.loads(filed or '{}')).get('rev') == REV, filed[:200])
appinf = raw(PEER, PJAR, '/app-inference.json')
ai = dictish(json.loads(appinf or '{}'))
check('the app inference file holds the proxy, its key and the suggestion',
      ai.get('mode') == 'proxy' and ai.get('key') == secret
      and str(ai.get('base_url', '')).endswith('/apps/armillary/v1')
      and dictish(ai.get('suggested')).get('rev') == REV
      and ai.get('search') == {},
      {k: v for k, v in ai.items() if k not in ('key', 'search')})
code, d = curl('PUT', api(HOST) + '/suggested', {'tiers': TIERS, 'features': FEATS}, jar=JAR)
settle(2)
code, sug = curl('GET', api(HOST) + '/suggested', jar=JAR)
check('saving the same again keeps the revision', dictish(sug).get('rev') == REV, sug)

print('Brave search through the vendor')
BRAVE = 'http://127.0.0.1:' + os.environ.get('BRAVE_PORT', '3402')
code, d = curl('PUT', api(HOST) + '/brave', {'key': 'brave-gate-key', 'url': BRAVE}, jar=JAR)
check('the vendor sets its Brave key', code == 200, (code, d))
settle(2)
code, d = curl('GET', api(HOST) + '/brave', jar=JAR)
check('the key is never read back', dictish(d).get('key_set') is True and 'key' not in dictish(d), d)
view = wait_view(PEER, PJAR, lambda v: v.get('search_offered') is True)
code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
check('with a Brave key the customer is offered the vendor\'s search and its own key for it',
      view.get('search_offered') is True
      and str(dictish(dictish(inf).get('search')).get('url', '')).endswith('/apps/armillary/brave')
      and dictish(dictish(inf).get('search')).get('key') == secret, view.get('search_offered'))
BPROXY = HOST + '/apps/armillary/brave'
# the customer has no credit yet: a search is refused before it reaches
# Brave, so a ship that never paid cannot spend the vendor's key
out = subprocess.run(['curl', '-s', '-m', '60', '-w', '\n%{http_code}', '-H', 'x-subscription-token: ' + secret,
                      BPROXY + '/res/v1/web/search?q=hello%20world%20%26%20more&count=3'],
                     capture_output=True, text=True).stdout
text, _, code = out.rpartition('\n')
check('a web search with no credit is 402, on Brave\'s own key header too',
      code == '402' and 'balance' in text, (code, text[:120]))
code, d = curl('GET', BPROXY + '/res/v1/local/place_search?q=Diner&latitude=40.1&longitude=-74.2', bearer=secret)
check('and a place search on the bearer key', code == 402 and 'balance' in err_of(d), (code, d))
code, d = curl('GET', BPROXY + '/res/v1/news/search?q=x', bearer=secret)
check('any other Brave path is 404', code == 404, (code, d))
code, d = curl('GET', BPROXY + '/res/v1/web/search?q=x')
check('a search without a key is 403', code == 403, (code, d))
settle(2)
code, d = curl('GET', api(HOST) + '/brave', jar=JAR)
counts = dictish(dictish(d).get('searches')).get(CUST, {})
check('a refused search is neither counted nor charged',
      sum(dictish(counts).values() or [0]) == 0
      and not [r for r in ledger_of(HOST, JAR, CUST) if str(r.get('model', '')).startswith('brave/')], d)
curl('PUT', api(HOST) + '/brave', {'key': None}, jar=JAR)
settle(2)
code, d = curl('GET', BPROXY + '/res/v1/web/search?q=x', bearer=secret)
check('with the key removed a search is 503', code == 503, (code, d))
view = wait_view(PEER, PJAR, lambda v: v.get('search_offered') is False)
code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
check('and the customer is offered no search again', dictish(inf).get('search') == {}, dictish(inf).get('search'))

print('no credit, no answer')
code, d = curl('POST', v1(HOST) + '/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hi')}, bearer=secret)
check('a completion with no credit is 402', code == 402 and 'balance' in err_of(d), (code, d))

print('the stub rail')
if TWO:
    # stub mode moves no money, so another ship is refused until the
    # rig opens it
    settings(HOST, JAR, stub_open=False)
    settle()
    code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': TOPUP},
                    jar=PJAR, timeout=120)
    check('another ship\'s checkout in stub mode is refused',
          code == 502 and 'no payments' in err_of(co), (code, co))
    settings(HOST, JAR)
    settle()
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': TOPUP},
                jar=PJAR, timeout=120)
url = dictish(co).get('url', '')
nonce = dictish(co).get('nonce', '')
check('a checkout answers a stub pay url', code == 200 and '/pay/stub' in url, (code, co))
pay = HOST + '/apps/armillary/pay/stub'
code, d = curl('GET', pay + '?ship=' + CUST + '&nonce=' + nonce)
check('the pay page answers without a cookie', code == 200 and 'Pay' in str(d), (code, str(d)[:200]))
code, d = curl('POST', pay, {'ship': CUST, 'nonce': nonce})
check('paying answers paid', code == 200 and str(d).strip() == 'paid', (code, d))
settle(2)
code, d = curl('POST', pay, {'ship': CUST, 'nonce': nonce})
check('paying twice answers paid again', code == 200 and str(d).strip() == 'paid', (code, d))
settle(2)
credits = [r for r in ledger_of(HOST, JAR, CUST) if r.get('kind') == 'credit']
check('the ledger holds exactly one credit',
      len(credits) == 1 and credits[0].get('amount') == TOPUP
      and credits[0].get('ref') == 'stub-' + nonce, credits)
code, d = curl('POST', pay, {'ship': CUST, 'nonce': 'not-a-nonce'})
check('an unknown nonce is 404', code == 404, (code, d))
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == TOPUP)
check('the customer sees the dollar', view.get('balance') == TOPUP, view.get('balance'))

print('the page: no wait, then the checkout step by step')
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': TOPUP, 'wait': False},
                jar=PJAR)
pnonce = dictish(co).get('nonce', '')
check('"wait": false answers 202 with the nonce', code == 202 and pnonce != '', (code, co))
seen, ph = [], {}
for i in range(60):
    code, ph = curl('GET', api(PEER) + '/checkout/' + pnonce + ('?nudge=1' if i % 2 else ''), jar=PJAR)
    p = dictish(ph).get('phase')
    if not seen or seen[-1] != p:
        seen.append(p)
    if p == 'answered':
        break
    time.sleep(1)
order = ['placing', 'queued', 'sent', 'answered']
check('the phases only move forward and end answered',
      seen[-1:] == ['answered'] and seen == [s for s in order if s in seen], seen)
check('the answer carries the stub pay url', '/pay/stub' in dictish(ph).get('url', ''), ph)
code, d = curl('GET', api(PEER) + '/checkout/not-a-nonce', jar=PJAR)
check('an unknown nonce reads as placing', code == 200 and dictish(d).get('phase') == 'placing', (code, d))
code, d = curl('GET', api(PEER) + '/checkout/' + pnonce)
check('the phase route needs the cookie', code == 403, (code, d))

print('spending it')
code, d = curl('POST', v1(HOST) + '/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hello there world')}, bearer=secret)
content = ''
if isinstance(d, dict) and d.get('choices'):
    content = dictish(dictish(d['choices'][0]).get('message')).get('content', '')
check('the completion answers with the stub text',
      code == 200 and content == 'ok: hello there world', (code, d))
settle(2)
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == TOPUP - DEBIT)
check('the view shows the charge', view.get('balance') == TOPUP - DEBIT,
      (TOPUP - DEBIT, view.get('balance')))

print('revoking it')
code, d = curl('DELETE', api(PEER) + '/keys/' + kid, jar=PJAR)
check('the customer revokes its key', code == 200, (code, d))
gone = 0
for _ in range(20):
    gone, _d = curl('POST', v1(HOST) + '/chat/completions',
                    {'model': 'stub/alpha', 'messages': message('hi')}, bearer=secret)
    if gone == 403:
        break
    settle(2)
check('the revoked key is refused', gone == 403, gone)
code, d = curl('GET', api(PEER) + '/keys', jar=PJAR)
check('the customer forgot it too', d == [], d)

print('the rings')
inbox = raw(HOST, JAR, '/tr/inbox')
try:
    rows = json.loads(inbox)
except ValueError:
    rows = []
ops = set(r.get('op') for r in rows if isinstance(r, dict))
check('the ship traffic ring answers', isinstance(rows, list) and len(rows) > 0, inbox[:200])
for op in ('hello', 'mint-key', 'got-key', 'checkout', 'drop-key'):
    check('the ship traffic ring holds ' + op, op in ops, sorted(ops))
bare = secret.split('.', 1)[1] if '.' in secret else 'nothing-like-a-secret'
check('the ship traffic ring never carries a secret', bare not in inbox, inbox[:200])
log = raw(HOST, JAR, '/tr/log')
check('the audit ring never carries a secret',
      bare not in log and 'stub-key' not in log, log[:200])

print('the card rail')
# whatever the stub rail and the completion left behind is the floor the
# card rail adds to
BASE = dictish(fresh(PEER, PJAR)).get('balance', 0)
CARD = 10000000
code, d = settings(HOST, JAR, stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC,
                   stripe_url=SSTUB, public_url=HOST, mode='live')
check('the vendor goes live against the Stripe stub', code == 200, (code, d))
settle(2)

code, d = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': 1000000},
               jar=PJAR, timeout=180)
check('a top-up below the minimum is 502 with the reason',
      code == 502 and 'minimum' in err_of(d), (code, d))
view = wait_view(PEER, PJAR, lambda v: any(
    r.get('status') == 'refused' and 'minimum' in str(r.get('note')) for r in dictish(v.get('checkouts')).values()))
refused = [r for r in dictish(view.get('checkouts')).values() if r.get('status') == 'refused']
check('the refusal shows in the view with its note',
      any('minimum' in str(r.get('note')) for r in refused), refused)

code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': CARD},
                jar=PJAR, timeout=180)
url = dictish(co).get('url', '')
nonce = dictish(co).get('nonce', '')
check('a top-up checkout answers a Stripe session url',
      code == 200 and url.startswith(SSTUB + '/stub/pay/'), (code, co))
SID = url.rsplit('/', 1)[-1]
code, d = stub_post(url)
check('paying the session answers the record',
      code == 200 and dictish(d).get('payment_status') == 'paid', (code, str(d)[:200]))
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == BASE + CARD, tries=15)
check('the credit lands within thirty seconds', view.get('balance') == BASE + CARD,
      (BASE + CARD, view.get('balance')))
row = dictish(view.get('checkouts')).get(nonce, {})
check('the checkout row is paid and holds the session id',
      row.get('status') == 'paid' and row.get('sid') == SID, row)

code, d = stub_post(url)
check('paying twice answers paid again', code == 200, (code, str(d)[:120]))
settle(6)
credits = [r for r in ledger_of(HOST, JAR, CUST) if r.get('ref') == SID]
check('a replayed event credits once', len(credits) == 1, credits)

code, text = page(HOST + '/apps/armillary/pay/return?ship=' + CUST + '&sid=' + SID)
check('the return page for a paid session says it was received',
      code == 200 and 'received' in text.lower(), (code, text[:200]))

code, acct = curl('GET', api(HOST) + '/accounts/' + CUST, jar=JAR)
CUSTOMER = dictish(dictish(acct).get('account')).get('stripe_customer', '')
check('the ship has one Stripe customer on its account row',
      CUSTOMER.startswith('cus_'), dictish(acct).get('account'))
code, st = curl('GET', SSTUB + '/stub/state')
srec = dictish(dictish(st).get('sessions', {})).get(SID, {})
check('and the session was opened on it', srec.get('customer') == CUSTOMER, srec)

print('a late settlement that fails')
BALF = dictish(fresh(PEER, PJAR)).get('balance', 0)
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': 6000000},
                jar=PJAR, timeout=180)
furl = dictish(co).get('url', '')
fnonce = dictish(co).get('nonce', '')
check('a second top-up checkout opens', code == 200 and '/stub/pay/' in furl, (code, co))
code, d = stub_post(SSTUB + '/stub/fail/' + furl.rsplit('/', 1)[-1])
check('the stub reports the payment failed', code == 200, (code, str(d)[:120]))
view = wait_view(PEER, PJAR, lambda v: dictish(
    dictish(v.get('checkouts')).get(fnonce)).get('status') == 'failed', tries=15)
check('the checkout row says failed',
      dictish(dictish(view.get('checkouts')).get(fnonce)).get('status') == 'failed',
      dictish(view.get('checkouts')).get(fnonce))
check('and nothing was credited', view.get('balance') == BALF, (BALF, view.get('balance')))

print('a subscription')
code, d = curl('POST', api(HOST) + '/plans', PLAN, jar=JAR)
check('the vendor writes a subscription plan', code in (200, 409), (code, d))
settle()
code, d = curl('POST', api(HOST) + '/plans/' + PLAN['id'] + '/stripe', {}, jar=JAR)
check('the plan gets a Stripe price',
      code == 200 and str(dictish(d).get('stripe_price', '')).startswith('price_'), (code, d))
settle(2)
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'plan': PLAN['id']},
                jar=PJAR, timeout=180)
suburl = dictish(co).get('url', '')
check('a subscription checkout answers a session url',
      code == 200 and suburl.startswith(SSTUB + '/stub/pay/'), (code, co))
code, d = stub_post(suburl)
check('paying the subscription answers the record', code == 200, (code, str(d)[:120]))
want = BASE + CARD + PLAN_CREDIT
view = wait_view(PEER, PJAR, lambda v: dictish(v.get('subscription')).get('active'), tries=15)
check('the view shows the subscription active',
      dictish(view.get('subscription')).get('active') is True, view.get('subscription'))
check('the view never carries the Stripe ids',
      'id' not in dictish(view.get('subscription')), view.get('subscription'))
check('the view names the plan', view.get('plan') == PLAN['id'], view.get('plan'))
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == want, tries=15)
check('the first period is credited once, by its invoice',
      view.get('balance') == want, (want, view.get('balance')))
code, acct = curl('GET', api(HOST) + '/accounts/' + CUST, jar=JAR)
SUB = dictish(dictish(acct).get('subscription')).get('id', '')
check('the owner sees the Stripe subscription id', SUB.startswith('sub_'), dictish(acct).get('subscription'))
check('and the ship still has the one customer it started with',
      dictish(dictish(acct).get('account')).get('stripe_customer') == CUSTOMER,
      dictish(acct).get('account'))
code, st = curl('GET', SSTUB + '/stub/state')
srec = dictish(dictish(st).get('sessions', {})).get(suburl.rsplit('/', 1)[-1], {})
check('the subscription session carried the same customer',
      srec.get('customer') == CUSTOMER, srec)

before = set(refs_of(HOST, JAR, CUST))
code, d = stub_post(SSTUB + '/stub/renew/' + SUB)
check('the stub renews the subscription', code == 200, (code, d))
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == want + PLAN_CREDIT, tries=15)
check('a renewal credits the plan again', view.get('balance') == want + PLAN_CREDIT,
      (want + PLAN_CREDIT, view.get('balance')))
fresh_refs = set(refs_of(HOST, JAR, CUST)) - before
check('the renewal carries a new ref', len(fresh_refs) == 1, sorted(fresh_refs))

# every subscription payment is a checkout row naming its PaymentIntent,
# so a refund or a dispute on any period finds the credit it undoes
def checkouts_of():
    code, acct = curl('GET', api(HOST) + '/accounts/' + CUST, jar=JAR)
    return dictish(dictish(acct).get('checkouts'))
RENEW = sorted(fresh_refs)[0] if fresh_refs else ''
rows = checkouts_of()
RPI = dictish(rows.get(RENEW)).get('intent', '')
check('the renewal is a paid checkout row with its PaymentIntent',
      dictish(rows.get(RENEW)).get('status') == 'paid' and RPI.startswith('pi_'), rows.get(RENEW))
srow = [r for r in rows.values() if dictish(r).get('sid') == suburl.rsplit('/', 1)[-1]]
check('the subscription session names no PaymentIntent, its invoice does',
      len(srow) == 1 and srow[0].get('intent') == '', srow)
# the renewal charged 250 cents for PLAN_CREDIT, so a refund takes the
# credit back in proportion: 100 cents of 250 is 1,200,000 of 3,000,000
BAL_R = dictish(fresh(PEER, PJAR)).get('balance', 0)
code, ch = stub_post(SSTUB + '/stub/refund-charge/' + RPI + '/100')
check('the stub refunds a dollar of the renewal on Stripe',
      code == 200 and dictish(ch).get('amount_refunded') == 100, (code, ch))
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == BAL_R - 1200000, tries=15)
check('charge.refunded takes back the credit in proportion',
      view.get('balance') == BAL_R - 1200000, (BAL_R - 1200000, view.get('balance')))
# two more partial refunds at once: the writer weighs each, so the two
# webhooks together take back exactly the rest of the credit
stub_post(SSTUB + '/stub/refund-charge/' + RPI + '/50')
stub_post(SSTUB + '/stub/refund-charge/' + RPI + '/100')
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == BAL_R - PLAN_CREDIT, tries=15)
settle(6)
check('two partial refunds at once take back the rest of the credit once',
      dictish(fresh(PEER, PJAR)).get('balance') == BAL_R - PLAN_CREDIT,
      (BAL_R - PLAN_CREDIT, dictish(fresh(PEER, PJAR)).get('balance')))
stub_post(SSTUB + '/stub/refund-charge/' + RPI + '/0')
code, dp = stub_post(SSTUB + '/stub/dispute/' + RENEW)
settle(8)
taken = [r for r in ledger_of(HOST, JAR, CUST)
         if str(r.get('ref', '')).startswith(('refund-' + RENEW + '-', 'dispute-' + RENEW + '-'))]
check('a redelivery and a dispute after a full refund take nothing more',
      sum(r.get('amount', 0) for r in taken) == PLAN_CREDIT
      and dictish(fresh(PEER, PJAR)).get('balance') == BAL_R - PLAN_CREDIT,
      (sum(r.get('amount', 0) for r in taken), dictish(fresh(PEER, PJAR)).get('balance')))
# an account on an API older than 2025-03 refuses the payments expand and
# names the PaymentIntent on the invoice
stub_post(SSTUB + '/stub/api/old')
before = set(refs_of(HOST, JAR, CUST))
BAL_O = dictish(fresh(PEER, PJAR)).get('balance', 0)
code, d = stub_post(SSTUB + '/stub/renew/' + SUB)
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == BAL_O + PLAN_CREDIT, tries=15)
check('on the old API a renewal still credits',
      view.get('balance') == BAL_O + PLAN_CREDIT, (BAL_O + PLAN_CREDIT, view.get('balance')))
OLD = dictish(d).get('invoice', '')
check('and its row names the invoice\'s own PaymentIntent',
      str(dictish(checkouts_of().get(OLD)).get('intent', '')).startswith('pi_'), checkouts_of().get(OLD))
stub_post(SSTUB + '/stub/api/new')
code, dp = stub_post(SSTUB + '/stub/dispute/' + OLD)
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == BAL_O, tries=15)
check('a dispute on the whole of a renewal takes back the whole credit',
      code == 200 and view.get('balance') == BAL_O, (code, BAL_O, view.get('balance')))

code, d = curl('POST', api(PEER) + '/cancel-subscription', {}, jar=PJAR, timeout=120)
check('the customer asks to cancel', code == 202, (code, d))
cancelled = False
for _ in range(15):
    settle(2)
    code, st = curl('GET', SSTUB + '/stub/state')
    cancelled = dictish(dictish(st).get('subscriptions', {}).get(SUB, {})).get('cancel_at_period_end')
    if cancelled:
        break
check('Stripe was told to cancel at period end', cancelled is True, cancelled)
code, d = stub_post(SSTUB + '/stub/delete/' + SUB)
check('the stub reports the subscription deleted', code == 200, (code, d))
view = wait_view(PEER, PJAR, lambda v: not dictish(v.get('subscription')).get('active'), tries=15)
check('the subscription clears on the account',
      dictish(view.get('subscription')).get('active') is False and view.get('plan') == '',
      (view.get('subscription'), view.get('plan')))

print('cancelling a card checkout')
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': CARD},
                jar=PJAR, timeout=180)
cnonce = dictish(co).get('nonce', '')
csid = dictish(co).get('url', '').rsplit('/', 1)[-1]
check('a card checkout to cancel opens',
      code == 200 and dictish(co).get('url', '').startswith(SSTUB + '/stub/pay/'), (code, co))
code, d = curl('POST', api(PEER) + '/checkout/' + cnonce + '/cancel', {}, jar=PJAR, timeout=180)
check('cancelling it answers cancelled',
      code == 200 and dictish(d).get('status') == 'cancelled', (code, d))
code, st = curl('GET', SSTUB + '/stub/state')
check('and Stripe expired the session',
      dictish(dictish(st).get('sessions', {}).get(csid)).get('status') == 'expired',
      dictish(st).get('sessions', {}).get(csid))
view = wait_view(PEER, PJAR, lambda v: dictish(
    dictish(v.get('checkouts')).get(cnonce)).get('status') == 'cancelled')
row = dictish(dictish(view.get('checkouts')).get(cnonce))
check('the cancelled row has no url to open', row.get('status') == 'cancelled' and row.get('url') == '', row)
code, d = stub_post(SSTUB + '/stub/pay/' + csid)
check('the expired session cannot be paid', code == 404, (code, str(d)[:120]))
code, d = curl('POST', api(PEER) + '/checkout/' + cnonce + '/cancel', {}, jar=PJAR)
check('cancelling it again is 409', code == 409, (code, d))
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': CARD},
                jar=PJAR, timeout=180)
qnonce = dictish(co).get('nonce', '')
qsid = dictish(co).get('url', '').rsplit('/', 1)[-1]
code, d = stub_post(SSTUB + '/stub/pay-quietly/' + qsid)
check('a checkout paid at Stripe before the cancel lands', code == 200, (code, str(d)[:120]))
code, d = curl('POST', api(PEER) + '/checkout/' + qnonce + '/cancel', {}, jar=PJAR, timeout=180)
check('the cancel loses to the payment and says so',
      code == 200 and dictish(d).get('status') == 'pending'
      and 'paid before' in str(dictish(d).get('note', '')), (code, d))
code, d = stub_post(SSTUB + '/stub/pay/' + qsid)
view = wait_view(PEER, PJAR, lambda v: dictish(
    dictish(v.get('checkouts')).get(qnonce)).get('status') == 'paid', tries=15)
check('and the payment still lands when its webhook does',
      dictish(dictish(view.get('checkouts')).get(qnonce)).get('status') == 'paid',
      dictish(view.get('checkouts')).get(qnonce))

print('the bitcoin rail')
# whatever the card rail left behind is the floor the bitcoin rail adds to
BASE2 = dictish(fresh(PEER, PJAR)).get('balance', 0)
BTC = 7000000
code, d = settings(HOST, JAR, stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB,
                   public_url=HOST, mode='live', btcpay_url=BSTUB, btcpay_store=BTC_STORE,
                   btcpay_key=BTC_KEY, btcpay_webhook_secret=WHSEC)
check('the vendor goes live against the BTCPay stub', code == 200, (code, d))
settle(2)

code, d = curl('POST', api(PEER) + '/checkout', {'rail': 'btcpay', 'plan': PLAN['id']},
               jar=PJAR, timeout=180)
check('a subscription on the bitcoin rail is 502 with the reason',
      code == 502 and 'card only' in err_of(d), (code, d))
view = wait_view(PEER, PJAR, lambda v: any(
    r.get('rail') == 'btcpay' and r.get('status') == 'refused'
    for r in dictish(v.get('checkouts')).values()))
refused = [r for r in dictish(view.get('checkouts')).values()
           if r.get('rail') == 'btcpay' and r.get('status') == 'refused']
check('the bitcoin refusal shows in the view with its note',
      len(refused) >= 1 and 'card only' in str(refused[0].get('note')), refused[:1])

code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'btcpay', 'amount': BTC},
                jar=PJAR, timeout=180)
burl = dictish(co).get('url', '')
bnonce = dictish(co).get('nonce', '')
check('a bitcoin top-up answers a BTCPay checkout url',
      code == 200 and burl.startswith(BSTUB + '/stub/pay/'), (code, co))
INV = burl.rsplit('/', 1)[-1]

before = len(ledger_of(HOST, JAR, CUST))
code, d = stub_post(BSTUB + '/stub/processing/' + INV)
check('the stub marks the invoice processing', code == 200, (code, str(d)[:120]))
view = wait_view(PEER, PJAR, lambda v: dictish(
    dictish(v.get('checkouts')).get(bnonce)).get('status') == 'processing', tries=15)
check('the row shows processing',
      dictish(dictish(view.get('checkouts')).get(bnonce)).get('status') == 'processing',
      dictish(view.get('checkouts')).get(bnonce))
check('and a payment seen on chain credits nothing yet',
      len(ledger_of(HOST, JAR, CUST)) == before, before)

code, d = stub_post(BSTUB + '/stub/pay/' + INV)
check('the stub settles the invoice', code == 200, (code, str(d)[:120]))
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == BASE2 + BTC, tries=15)
check('the bitcoin credit lands within thirty seconds',
      view.get('balance') == BASE2 + BTC, (BASE2 + BTC, view.get('balance')))
row = dictish(dictish(view.get('checkouts')).get(bnonce))
check('the checkout row is paid and holds the invoice id',
      row.get('status') == 'paid' and row.get('sid') == INV, row)

code, d = stub_post(BSTUB + '/stub/pay/' + INV)
check('settling twice answers the record again', code == 200, (code, str(d)[:120]))
settle(6)
credits = [r for r in ledger_of(HOST, JAR, CUST) if r.get('ref') == INV]
check('a replayed invoice credits once', len(credits) == 1, credits)

code, text = page(HOST + '/apps/armillary/pay/return?ship=' + CUST +
                  '&nonce=' + bnonce + '&rail=btcpay')
check('the bitcoin return page for a settled invoice says it was received',
      code == 200 and 'received' in text.lower(), (code, text[:200]))

code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'btcpay', 'amount': BTC},
                jar=PJAR, timeout=180)
eurl = dictish(co).get('url', '')
enonce = dictish(co).get('nonce', '')
check('a second bitcoin top-up answers its own url',
      code == 200 and eurl.startswith(BSTUB + '/stub/pay/'), (code, co))
code, d = stub_post(BSTUB + '/stub/expire/' + eurl.rsplit('/', 1)[-1])
check('the stub expires the invoice', code == 200, (code, str(d)[:120]))
view = wait_view(PEER, PJAR, lambda v: dictish(
    dictish(v.get('checkouts')).get(enonce)).get('status') == 'expired', tries=15)
check('the expired row says so',
      dictish(dictish(view.get('checkouts')).get(enonce)).get('status') == 'expired',
      dictish(view.get('checkouts')).get(enonce))

code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'btcpay', 'amount': BTC},
                jar=PJAR, timeout=180)
xnonce = dictish(co).get('nonce', '')
xid = dictish(co).get('url', '').rsplit('/', 1)[-1]
check('a bitcoin checkout to cancel opens',
      code == 200 and dictish(co).get('url', '').startswith(BSTUB + '/stub/pay/'), (code, co))
code, d = curl('POST', api(PEER) + '/checkout/' + xnonce + '/cancel', {}, jar=PJAR, timeout=180)
check('cancelling the bitcoin one answers cancelled',
      code == 200 and dictish(d).get('status') == 'cancelled', (code, d))
code, st = curl('GET', BSTUB + '/stub/state')
check('and BTCPay marked the invoice Invalid',
      dictish(dictish(st).get('invoices', {}).get(xid)).get('status') == 'Invalid',
      dictish(st).get('invoices', {}).get(xid))

settings(HOST, JAR, stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB)
settle()

print('leases')


def tick():
    """prod the vendor's housekeeping and give it room to run"""
    curl('POST', api(HOST) + '/tick', {}, jar=JAR, timeout=120)
    settle(4)


def lease_row():
    code, acct = curl('GET', api(HOST) + '/accounts/' + CUST, jar=JAR)
    return dictish(dictish(acct).get('lease')), acct


def stub_key(h):
    code, d = curl('GET', STUB + '/api/v1/keys/' + h, bearer='prov-key')
    return code, dictish(dictish(d).get('data'))


code, d = curl('PUT', api(HOST) + '/providers/stub',
               {'name': 'Stub', 'kind': 'openrouter', 'base_url': STUB + '/v1',
                'api_key': '', 'provisioning_key': 'prov-key'}, jar=JAR)
check('the stub provider carries a provisioning key', code == 200, (code, d))
settle()
code, co = curl('POST', api(PEER) + '/lease', {}, jar=PJAR, timeout=120)
check('a lease with no lease provider is 404',
      code == 404 and 'no lease' in err_of(co), (code, co))
code, d = settings(HOST, JAR, lease_provider='stub')
check('the vendor names its lease provider', code == 200, (code, d))
settle(2)

# the proxy is what a disabled lease falls back to, so this ship needs a
# key again: the revoke earlier left it with none
code, k = curl('POST', api(PEER) + '/keys', {'name': 'lease-gate'}, jar=PJAR, timeout=120)
PSECRET = dictish(k).get('secret', '')
check('the customer holds an inference key again', code == 200 and '.' in PSECRET, (code, k))

tick()
inf = {}
for _ in range(15):
    fresh(PEER, PJAR)
    code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
    if dictish(inf).get('mode') == 'lease':
        break
    settle(2)
check('the tick gives the paying account a lease and the customer runs on it without asking',
      dictish(inf).get('mode') == 'lease' and str(dictish(inf).get('key', '')).startswith('sk-or-stub-'),
      {k: v for k, v in dictish(inf).items() if k != 'key'})

BASE3 = dictish(fresh(PEER, PJAR)).get('balance', 0)
code, lease = curl('POST', api(PEER) + '/lease', {}, jar=PJAR, timeout=120)
LKEY = dictish(lease).get('key', '')
check('a lease asked for answers the provider key the tick gave',
      code == 200 and LKEY.startswith('sk-or-stub-') and LKEY == dictish(inf).get('key'), (code, lease))
check('the lease names the provider base url and what it sells',
      dictish(lease).get('base_url') == STUB + '/v1'
      and 'stub/alpha' in dictish(lease).get('models', []), lease)
LHASH = dictish(lease).get('hash', '')
code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
check('the inference config is lease mode with that key',
      code == 200 and dictish(inf).get('mode') == 'lease'
      and dictish(inf).get('key') == LKEY, (code, inf))
check('and points at the provider, not the proxy',
      dictish(inf).get('base_url') == STUB + '/v1', inf)

code, d = curl('POST', STUB + '/v1/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hi')}, bearer=LKEY)
check('a completion straight at the provider with the leased key is 200',
      code == 200, (code, str(d)[:200]))

row, acct = lease_row()
check('the owner sees the lease hash', row.get('hash') == LHASH, row)
check('the owner never sees the key',
      'key' not in row and LKEY not in json.dumps(acct), row)

code, d = curl('POST', STUB + '/stub/spend/' + LHASH, {'usd': 0.10})
check('the stub records ten cents of spend', code == 200, (code, str(d)[:120]))
tick()
code, rec = stub_key(LHASH)
SPENT = int(round(float(rec.get('usage', 0)) * 1000000))
WANT = (SPENT * MARKUP + 99) // 100
view = wait_view(PEER, PJAR, lambda v: dictish(v.get('lease')).get('usage') == SPENT, tries=10)
lv = dictish(view.get('lease'))
check('the lease view carries what the key has spent', lv.get('usage') == SPENT, (SPENT, lv))
debits = [r for r in ledger_of(HOST, JAR, CUST) if r.get('mode') == 'lease']
check('one lease debit at the markup was written',
      len(debits) == 1 and debits[0].get('amount') == WANT
      and debits[0].get('model') == 'openrouter', (WANT, debits))
check('and its cost is what the provider charged us',
      debits and debits[0].get('cost') == SPENT, debits[:1])
BAL3 = view.get('balance', 0)
check('the balance fell by the debit', BAL3 == BASE3 - WANT, (BASE3 - WANT, BAL3))
check('the cap tracks what the balance still buys',
      lv.get('limit') == SPENT + (BAL3 * 100) // MARKUP,
      (SPENT + (BAL3 * 100) // MARKUP, lv.get('limit')))

print('a lease that runs out')
over = (BAL3 * 100) // MARKUP + 1000000
code, d = curl('POST', STUB + '/stub/spend/' + LHASH, {'usd': over / 1000000.0})
check('the stub records spending past the balance', code == 200, (code, str(d)[:120]))
tick()
view = wait_view(PEER, PJAR, lambda v: dictish(v.get('lease')).get('disabled') is True, tries=10)
check('the view says the lease is disabled',
      dictish(view.get('lease')).get('disabled') is True, view.get('lease'))
code, rec = stub_key(LHASH)
check('and the provider was told so', rec.get('disabled') is True, rec)
code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
check('the inference config falls back to the proxy',
      code == 200 and dictish(inf).get('mode') == 'proxy', (code, inf))
code, d = curl('POST', STUB + '/v1/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hi')}, bearer=LKEY)
check('the provider refuses the leased key', code == 401, (code, str(d)[:120]))

print('a credit brings it back')
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': 10000000},
                jar=PJAR, timeout=120)
url = dictish(co).get('url', '')
nonce = dictish(co).get('nonce', '')
check('a top-up checkout answers a stub pay url', code == 200 and '/pay/stub' in url, (code, co))
code, d = curl('POST', HOST + '/apps/armillary/pay/stub', {'ship': CUST, 'nonce': nonce})
check('paying it answers paid', code == 200 and str(d).strip() == 'paid', (code, d))
# no tick here: the credit itself has the tick move this lease
view = wait_view(PEER, PJAR, lambda v: dictish(v.get('lease')).get('disabled') is False, tries=10)
lv = dictish(view.get('lease'))
check('the lease is enabled again by the payment, with no tick', lv.get('disabled') is False, lv)
check('with a cap above what it has already spent',
      lv.get('limit', 0) > lv.get('usage', 0), lv)
code, rec = stub_key(LHASH)
check('and the provider has the higher cap',
      int(round(float(rec.get('limit', 0)) * 1000000)) == lv.get('limit'),
      (lv.get('limit'), rec.get('limit')))
code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
check('the inference config is lease mode again',
      dictish(inf).get('mode') == 'lease', inf)

print('the vendor tells the customer')
# the stored account, read with no fresh=1: only a push moves it this
# fast, since the client's own pass comes every five minutes
def stored(host, jar):
    code, d = curl('GET', api(host) + '/account', jar=jar)
    return dictish(d)
BAL_P = dictish(fresh(PEER, PJAR)).get('balance', 0)
settle(2)
code, d = curl('POST', api(HOST) + '/accounts/' + CUST + '/credit',
               {'amount': 1000000, 'note': 'push check'}, jar=JAR)
check('the owner credits the customer a dollar', code == 200, (code, d))
seen_at = None
t0 = time.time()
for _ in range(20):
    if stored(PEER, PJAR).get('balance') == BAL_P + 1000000:
        seen_at = time.time() - t0
        break
    settle(1)
check('the customer\'s stored balance moves within seconds, unasked',
      seen_at is not None, (BAL_P + 1000000, stored(PEER, PJAR).get('balance')))
print('     the push landed in %.1f s' % (seen_at or -1))
code, d = curl('POST', api(HOST) + '/accounts/' + CUST + '/refund',
               {'amount': 1000000, 'note': 'push check back'}, jar=JAR)
check('and the dollar goes back', code == 200, (code, d))
mine = stored(PEER, PJAR)
check('the stored account is the status: twenty ledger rows at most, no daily series',
      len(mine.get('ledger', [])) <= 20 and 'daily' not in mine,
      (len(mine.get('ledger', [])), sorted(mine.keys())))
code, h = curl('GET', api(PEER) + '/account?history=1', jar=PJAR, timeout=120)
check('?history=1 adds the daily series and the whole ledger from the vendor',
      code == 200 and dictish(dictish(h).get('daily')).get('days') == 90
      and len(dictish(h).get('ledger', [])) >= len(mine.get('ledger', [])),
      (code, dictish(dictish(h).get('daily')).get('days'), len(dictish(h).get('ledger', []))))
status = dictish(json.loads(raw(HOST, JAR, '/accounts/' + CUST + '/status.json') or '{}'))
check('the vendor\'s status file leaves the daily series and most of the ledger out',
      status.get('ship') == CUST and 'daily' not in status and len(status.get('ledger', [])) <= 20,
      (status.get('ship'), sorted(status.keys())))

print('a disputed payment')
code, d = settings(HOST, JAR, stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB,
                   public_url=HOST, mode='live', lease_provider='stub')
check('the vendor goes live again for the dispute', code == 200, (code, d))
settle(2)
BEFORE_D = dictish(fresh(PEER, PJAR)).get('balance', 0)
code, dp = stub_post(SSTUB + '/stub/dispute/' + SID)
DP = dictish(dp).get('id', '')
check('the stub opens a dispute on the first top-up',
      code == 200 and DP.startswith('dp_'), (code, dp))
view = wait_view(PEER, PJAR, lambda v: v.get('balance') == BEFORE_D - CARD, tries=15)
check('the disputed credit comes back off the balance',
      view.get('balance') == BEFORE_D - CARD, (BEFORE_D - CARD, view.get('balance')))
check('and the balance is below zero, which is the point',
      view.get('balance', 0) < 0, view.get('balance'))
refunds = [r for r in ledger_of(HOST, JAR, CUST)
           if str(r.get('ref', '')).startswith('dispute-') and str(r.get('ref', '')).endswith('-' + DP)]
check('a refund row names the dispute and the rail',
      len(refunds) == 1 and refunds[0].get('rail') == 'stripe'
      and refunds[0].get('amount') == CARD, refunds)
code, d = stub_post(SSTUB + '/stub/dispute/' + SID)
check('a second delivery is the same dispute', dictish(d).get('id') == DP, d)
settle(8)
again = [r for r in ledger_of(HOST, JAR, CUST)
         if str(r.get('ref', '')).startswith('dispute-') and str(r.get('ref', '')).endswith('-' + DP)]
check('and it changes nothing',
      len(again) == 1 and dictish(fresh(PEER, PJAR)).get('balance') == BEFORE_D - CARD,
      (len(again), dictish(fresh(PEER, PJAR)).get('balance')))
tick()
view = wait_view(PEER, PJAR, lambda v: dictish(v.get('lease')).get('disabled') is True, tries=10)
check('the lease reads disabled after the tick',
      dictish(view.get('lease')).get('disabled') is True, view.get('lease'))
code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
check('and the inference config says proxy', dictish(inf).get('mode') == 'proxy', inf)
code, d = curl('POST', v1(HOST) + '/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hi')}, bearer=PSECRET, timeout=120)
check('a completion is 402 while the balance is under water',
      code == 402 and 'balance' in err_of(d), (code, str(d)[:200]))
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': 20000000},
                jar=PJAR, timeout=180)
purl = dictish(co).get('url', '')
check('a top-up checkout opens on the card rail',
      code == 200 and '/stub/pay/' in purl, (code, co))
code, d = stub_post(purl)
check('paying it answers the record', code == 200, (code, str(d)[:120]))
view = wait_view(PEER, PJAR,
                 lambda v: v.get('balance', 0) > 0 and dictish(v.get('lease')).get('disabled') is False,
                 tries=15)
check('the top-up puts the balance back above zero',
      view.get('balance', 0) > 0, view.get('balance'))
code, d = curl('POST', v1(HOST) + '/chat/completions',
               {'model': 'stub/alpha', 'messages': message('hi')}, bearer=PSECRET, timeout=120)
# the top-up moved the lease at once, so the proxy points to it, as it
# does for any account whose live lease holds its balance
check('and the proxy points to the lease the top-up turned back on',
      code == 402 and 'held by your lease' in err_of(d), (code, str(d)[:200]))
settings(HOST, JAR, stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB,
         lease_provider='stub')
settle(2)

print('giving the lease back')
# a cent the key spent since the last tick: the drop must charge it
# before the key goes, or the delete forgets it
code, d = curl('POST', STUB + '/stub/spend/' + LHASH, {'usd': 0.01}, jar=None)
check('the key spends a cent the tick has not seen', code == 200, (code, d))
was = len(ledger_of(HOST, JAR, CUST))
code, d = curl('DELETE', api(PEER) + '/lease', jar=PJAR, timeout=120)
check('the customer drops its lease', code == 200, (code, d))
gone = 0
for _ in range(20):
    gone, rec = stub_key(LHASH)
    if gone == 404:
        break
    settle(2)
check('the provider no longer holds the key', gone == 404, gone)
tail = [r for r in ledger_of(HOST, JAR, CUST)[:max(0, len(ledger_of(HOST, JAR, CUST)) - was)]
        if r.get('mode') == 'lease' and r.get('cost') == 10000]
check('and the cent it spent last was charged before it went', len(tail) == 1 and tail[0].get('amount') == 13000, tail)
row, acct = lease_row()
check('the owner sees no lease', row == {}, row)
inf = {}
for _ in range(10):
    code, inf = curl('GET', api(PEER) + '/inference', jar=PJAR, timeout=120)
    if dictish(inf).get('mode') != 'lease':
        break
    settle(2)
check('the inference config is back to the proxy',
      code == 200 and dictish(inf).get('mode') == 'proxy', (code, inf))
tick()
row, acct = lease_row()
check('the tick gives no lease over one given back, and the owner sees why',
      row == {} and dictish(acct).get('lease_error') == 'given back', (row, dictish(acct).get('lease_error')))

print('the report')
code, rep = curl('GET', api(HOST) + '/report?days=30', jar=JAR)
r = dictish(rep)
c = dictish(r.get('credits'))
check('the report answers 200', code == 200, (code, rep))
check('it counts the ship that moved money', r.get('accounts', 0) >= 1, r.get('accounts'))
check('it shows what the lease spent', r.get('lease_spend', 0) >= WANT, (WANT, r.get('lease_spend')))
check('it counts the proxy request', r.get('requests', 0) >= 1, r.get('requests'))
check('it splits the credits by rail',
      c.get('stub', 0) > 0 and c.get('stripe', 0) > 0 and c.get('btcpay', 0) > 0, c)

print('the data view')
code, dv = curl('GET', api(HOST) + '/data?days=30', jar=JAR)
dv = dictish(dv)
mine = [x for x in (dv.get('accounts') or []) if dictish(dictish(x).get('account')).get('ship') == CUST]
today = (dictish(dictish(mine[0]).get('usage')).get('series') or [{}])[-1] if mine else {}
check('the vendor\'s data names the customer with today\'s spend', mine and dictish(today).get('spent', 0) > 0 and 'cost' in dictish(today), today)
stub_credits = [dictish(p).get('credits') for p in (dv.get('providers') or []) if dictish(p).get('id') == 'stub']
check('and what the provider\'s account has left, read with its provisioning key',
      stub_credits and dictish(stub_credits[0]).get('total') == 50 and dictish(stub_credits[0]).get('used') == 10.5, stub_credits)
code, view = curl('GET', api(PEER) + '/account?history=1', jar=PJAR, timeout=120)
daily = dictish(dictish(view).get('daily'))
check('the customer\'s history carries ninety days of its use, today\'s spend in the last',
      daily.get('days') == 90 and len(daily.get('series') or []) == 90 and dictish((daily.get('series') or [{}])[-1]).get('spent', 0) > 0, {k: daily.get(k) for k in ('days', 'from')})
check('and never the provider\'s cost', 'cost' not in dictish((daily.get('series') or [{}])[-1]), (daily.get('series') or [{}])[-1])
models = [t.get('model') for t in (r.get('top_models') or [])]
check('and names the models that were charged for',
      'stub/alpha' in models and 'openrouter' in models, models)
check('the margin is charged less cost',
      int(r.get('margin', 0)) == int(r.get('charged', 0)) - int(r.get('cost', 0)),
      (r.get('margin'), r.get('charged'), r.get('cost')))

print('a checkout that runs out of time')
code, d = settings(HOST, JAR, lease_provider='stub', stripe_minutes=0)
check('the vendor gives a card checkout no time at all', code == 200, (code, d))
settle(2)
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': 6000000},
                jar=PJAR, timeout=120)
enonce = dictish(co).get('nonce', '')
check('the checkout still opens', code == 200 and enonce, (code, co))
settle(2)
tick()
view = wait_view(PEER, PJAR, lambda v: dictish(
    dictish(v.get('checkouts')).get(enonce)).get('status') == 'expired', tries=10)
check('the tick expires it',
      dictish(dictish(view.get('checkouts')).get(enonce)).get('status') == 'expired',
      dictish(view.get('checkouts')).get(enonce))

print('compaction leaves fresh rows alone')
before = len(ledger_of(HOST, JAR, CUST))
tick()
settle(2)
check('a ledger with nothing older than ninety days is untouched',
      len(ledger_of(HOST, JAR, CUST)) == before, (before, len(ledger_of(HOST, JAR, CUST))))

settings(HOST, JAR, stripe_key='', stripe_webhook_secret='', stripe_url=SSTUB)
settle()
code, d = curl('GET', api(HOST) + '/settings', jar=JAR)
check('the vendor is back in stub mode', dictish(d).get('mode') == 'stub', d)
check('and offers no leases', dictish(d).get('lease_provider') == '', d)
log = raw(HOST, JAR, '/tr/log')
inbox = raw(HOST, JAR, '/tr/inbox')
check('neither ring ever carried the leased key',
      LKEY not in log and LKEY not in inbox, LKEY)
log = raw(HOST, JAR, '/tr/log')
check('the audit ring holds both rails and no secret',
      'stripe.' in log and 'btcpay.' in log and STRIPE_KEY not in log
      and WHSEC not in log and BTC_KEY not in log, log[:200])

print('account deletion')
# a funded, subscribed, leased account with an open card checkout is
# deleted from the customer's own ship, and nothing for that ship is
# left on the vendor: not a directory, not an index entry, not a
# usergroup, not a ring row. The tombstone the customer read is the
# one thing that may name it, and it expires.
ACCTS = instance(HOST, JAR) + '/accounts'
code, d = settings(HOST, JAR, stripe_key=STRIPE_KEY, stripe_webhook_secret=WHSEC,
                   stripe_url=SSTUB, public_url=HOST, mode='live', lease_provider='stub')
check('the vendor goes live for the deletion', code == 200, (code, d))
settle(2)
curl('POST', api(HOST) + '/plans', PLAN, jar=JAR)
curl('POST', api(HOST) + '/plans/' + PLAN['id'] + '/stripe', jar=JAR)
settle()
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'plan': PLAN['id']},
                jar=PJAR, timeout=180)
surl = dictish(co).get('url', '')
check('a subscription checkout opens', code == 200 and '/stub/pay/' in surl, (code, co))
stub_post(surl)
view = wait_view(PEER, PJAR, lambda v: dictish(v.get('subscription')).get('active') is True, tries=15)
check('the account is subscribed and funded',
      dictish(view.get('subscription')).get('active') is True and view.get('balance', 0) > 0, view)
code, acct = curl('GET', api(HOST) + '/accounts/' + CUST, jar=JAR)
DCUS = dictish(dictish(acct).get('account')).get('stripe_customer', '')
DSUB = dictish(dictish(acct).get('subscription')).get('id', '')
check('the vendor holds its Stripe customer and subscription',
      DCUS.startswith('cus_') and DSUB.startswith('sub_'), (DCUS, DSUB))
code, lease = curl('POST', api(PEER) + '/lease', jar=PJAR, timeout=120)
DHASH = dictish(lease).get('hash', '')
check('the account holds a lease', code == 200 and DHASH != '', (code, lease))
code, k = curl('POST', api(PEER) + '/keys', {'name': 'phone'}, jar=PJAR, timeout=120)
check('and an inference key', code == 200, (code, k))
code, co = curl('POST', api(PEER) + '/checkout', {'rail': 'stripe', 'amount': 20000000},
                jar=PJAR, timeout=180)
OSID = dictish(co).get('url', '').rsplit('/', 1)[-1]
check('and an open card checkout', code == 200 and OSID.startswith('cs_'), (code, co))
code, d = curl('POST', api(PEER) + '/delete-account', jar=PJAR, timeout=120)
check('the customer deletes its account: 200 deleted',
      code == 200 and dictish(d).get('deleted') is True, (code, d))
code, d = curl('GET', api(PEER) + '/account', jar=PJAR)
check('the customer has no vendor', dictish(d).get('vendor') == '', d)
code, d = curl('GET', api(PEER) + '/inference', jar=PJAR)
check('and GET /api/inference is 404 no key yet', code == 404 and 'no key yet' in err_of(d), (code, d))
code, d = curl('GET', api(PEER) + '/keys', jar=PJAR)
check('and holds no key', d == [], d)
code, d = curl('GET', api(HOST) + '/accounts/' + CUST, jar=JAR)
check('the vendor has no account for the ship', code == 404, (code, d))
check('the vendor keeps no directory for the ship', CUST not in listing(HOST, JAR, ACCTS),
      listing(HOST, JAR, ACCTS)[:200])
check('nor a key-index entry', CUST not in raw(HOST, JAR, '/key-index.json'),
      raw(HOST, JAR, '/key-index.json')[:200])
check('nor its usergroup', GROUP not in listing(HOST, JAR, '/sys/ames/usergroups/armillary'),
      listing(HOST, JAR, '/sys/ames/usergroups/armillary')[:300])
check('nor a ring row', CUST not in raw(HOST, JAR, '/tr/log') and CUST not in raw(HOST, JAR, '/tr/inbox'),
      [r for r in json.loads(raw(HOST, JAR, '/tr/log') or '[]') if r.get('ship') == CUST][:2])
code, sst = curl('GET', SSTUB + '/stub/state')
sst = dictish(sst)
check('Stripe was told to delete the customer',
      dictish(dictish(sst.get('customers')).get(DCUS)).get('deleted') is True, sst.get('customers'))
check('and the subscription is gone with it', DSUB not in dictish(sst.get('subscriptions')),
      sst.get('subscriptions'))
check('and the open session was expired', dictish(dictish(sst.get('sessions')).get(OSID)).get('status') == 'expired',
      dictish(sst.get('sessions')).get(OSID))
gone, rec = stub_key(DHASH)
check('the provider no longer holds the leased key', gone == 404, (gone, rec))
code, d = curl('GET', api(PEER) + '/account?fresh=1', jar=PJAR, timeout=120)
code, d = curl('GET', api(PEER) + '/inference', jar=PJAR)
settle(3)
check('a refresh afterwards opens no account', CUST not in listing(HOST, JAR, ACCTS),
      listing(HOST, JAR, ACCTS)[:200])
code, d = curl('PUT', api(PEER) + '/vendor', {'ship': VENDOR}, jar=PJAR)
view = wait_view(PEER, PJAR, lambda v: v.get('ship') == CUST, tries=10)
check('a hello afterwards opens a fresh empty account',
      view.get('ship') == CUST and view.get('balance') == 0 and view.get('keys') == []
      and not dictish(view.get('subscription')).get('active'), view)

if VENDOR_DOWN and VENDOR_UP:
    print('account deletion: the vendor offline')
    subprocess.run(VENDOR_DOWN, shell=True)
    check('the vendor goes offline', vendor_state(False), VENDOR_DOWN)
    settle(3)
    code, d = curl('POST', api(PEER) + '/delete-account', jar=PJAR, timeout=120)
    ONONCE = dictish(d).get('nonce', '')
    check('with the vendor offline the delete is 202 queued with a nonce',
          code == 202 and dictish(d).get('queued') is True and ONONCE != '', (code, d))
    code, d = curl('GET', api(PEER) + '/account', jar=PJAR)
    check('and the vendor is forgotten all the same', dictish(d).get('vendor') == '', d)
    ops = json.loads(raw(PEER, PJAR, '/client.json') or '{}').get('ops', {})
    check('the delete op is queued naming the vendor',
          dictish(ops.get(ONONCE)).get('vendor') == VENDOR, ops)
    code, d = curl('PUT', api(PEER) + '/vendor', {'ship': VENDOR}, jar=PJAR)
    check('the vendor is not named again while that delete is unanswered',
          code == 409 and 'not answered' in err_of(d), (code, d))
    # the client keeps sending it: the vendor is down, so the poke's ack
    # never comes, and only the tombstone can say the op landed
    subprocess.run(VENDOR_UP, shell=True)
    check('the vendor comes back', vendor_state(True, tries=100), VENDOR_UP)
    alive = 0
    for _ in range(30):
        settle(4)
        alive, d = curl('GET', api(HOST) + '/settings', jar=JAR, timeout=20)
        if alive == 200:
            break
    check('and answers its owner', alive == 200, alive)
    gone = 0
    for _ in range(60):
        settle(4)
        gone, d = curl('GET', api(HOST) + '/accounts/' + CUST, jar=JAR, timeout=20)
        if gone == 404:
            break
    check('the ship delivers the op and the vendor deletes the account', gone == 404, gone)
    left = {}
    for _ in range(60):
        settle(4)
        ops = json.loads(raw(PEER, PJAR, '/client.json') or '{}').get('ops', {})
        left = dictish(ops.get(ONONCE))
        if not left:
            break
    check('and the op is answered and dropped', left == {}, left)

broom()
print()
if fails:
    print('FAILED: ' + ', '.join(fails))
    sys.exit(1)
print('ALL OK (%d checks)' % count[0])
