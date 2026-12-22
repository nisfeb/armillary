// render-check.js: the page's pure render functions, run under node with
// no ship. `node scripts/render-check.js` prints ok or throws.
var r = require('../code/nex/armillary/armillary.js');
var now = Date.parse('2026-09-21T12:00:00Z');
var rows = [
  { kind: 'credit', amount: 5000000, at: '2026-09-01T00:00:00Z' },
  { kind: 'debit', amount: 39, cost: 30, mode: 'lease', model: '', in: 0, out: 0, at: '2026-09-21T10:00:00Z' },
  { kind: 'debit', amount: 1300, model: 'gpt-5', in: 100, out: 50, at: '2026-09-20T10:00:00Z' },
  { kind: 'debit', amount: 2600, model: 'gpt-5', in: 200, out: 100, at: '2026-09-19T10:00:00Z' },
  { kind: 'debit', amount: 9999, model: 'old', in: 1, out: 1, at: '2026-07-01T10:00:00Z' },
];
var u = r.usage(rows, now);
function is(c, m) { if (!c) throw new Error(m); }
is(u.month === 3939, 'month ' + u.month);
is(u.charges === 3, 'charges');
is(u.tokens === 450, 'tokens ' + u.tokens);
is(u.models[0].model === 'gpt-5' && u.models[0].amount === 3900, 'top model');
is(u.models[1].model === 'lease', 'a lease charge lands in its own bucket');
is(u.spent === 13938 && u.credited === 5000000, 'totals');
is(u.floor === false, 'floor');
var fifty = []; for (var i = 0; i < 50; i++) fifty.push(rows[1]);
is(r.usage(fifty, now).floor === true, 'fifty rows is a floor');
is(r.usageCard({ ledger: rows }, now).indexOf('gpt-5') > 0, 'the card names the model');
is(r.usageCard({ ledger: [] }).indexOf('No requests') > 0, 'the empty card');
is(r.myAccount({ vendor: '~nisfeb', balance: 1, ledger: rows }, []).indexOf('Usage') > 0, 'the account view carries usage');
is(r.myAccount({ vendor: '' }, []).indexOf('Provider mode') > 0, 'a ship with no vendor is told about provider mode');
var co = { n1: { status: 'pending', url: 'https://pay/x', amount: 5000000 }, n2: { status: 'cancelled', url: '', amount: 1 } };
is(r.checkoutRows(co, true).split('data-cancel-checkout').length === 2, 'only the pending row of the customer offers Cancel');
is(r.checkoutRows(co).indexOf('data-cancel-checkout') < 0, "the owner's view of an account offers no Cancel");
is(r.freshness({ stale: 120, fetched: 'x', fetch_ms: 2100 }).indexOf('2 min ago, in 2.1 s') > 0, 'the balance says its age and read time');
is(r.freshness({}).indexOf('Refresh reads it now') > 0, 'a balance never read says so');
var card = r.suggestedCard([{ id: 'a/b', enabled: true }, { id: 'c/d', enabled: false }, { id: 'w/1', enabled: true, tags: ['transcription'] }]);
is(card.indexOf('Orrery generator') > 0 && (card.match(/data-pick="1"/g) || []).length === 5, 'every tier is a model search box');
var pickIds = function (box) { return (r.pickModels[box] || []).map(function (m) { return m.id; }); };
is(pickIds('tier-transcription').join() === 'w/1', 'the transcription tier offers the speech to text models alone');
is(pickIds('tier-frontier').indexOf('w/1') < 0 && pickIds('tier-decision').indexOf('w/1') < 0 && pickIds('tier-frontier').indexOf('a/b') >= 0, 'and no other tier offers them');
is(pickIds('tier-decision').indexOf('typesafe/jev-1.13') < 0 && pickIds('tier-decision').join() === 'a/b', 'with no OpenRouter provider the decision tier offers the chat models and no Jev');
is(card.indexOf('Talon decision gate') > 0 && card.indexOf('data-tier="decision"') > 0, 'every feature and the decision tier are there');
is(card.indexOf('id="feat-dictation"') > 0 && card.indexOf('Talon dictation') > 0, 'dictation has its picker');
// the lib's +feature-names is the list: the page shows a picker for each
// and no other, and the README names each, so the three cannot drift
var fs = require('fs');
var lib = fs.readFileSync(__dirname + '/../code/lib/armillary.hoon', 'utf8');
var arm = lib.slice(lib.indexOf('++  feature-names'));
var names = (arm.slice(0, arm.indexOf('==')).match(/'[a-z0-9_-]+'/g) || []).map(function (q) { return q.slice(1, -1); });
is(names.length >= 11, 'feature-names read from the lib: ' + names.length);
is((card.match(/data-feature="/g) || []).length === names.length, 'the page shows exactly the lib\'s features');
names.forEach(function (n) { is(card.indexOf('data-feature="' + n + '"') > 0, 'the page has a picker for ' + n); });
var readme = fs.readFileSync(__dirname + '/../README.md', 'utf8');
names.forEach(function (n) { is(readme.indexOf('`' + n + '`') >= 0, 'the README names ' + n); });
// Talon's ranking: a word the id starts with, then one inside it, then
// letters strewn through; every word must fit
var ms = [{ id: 'anthropic/claude-sonnet-4' }, { id: 'openai/gpt-4o' }, { id: 'moonshotai/kimi-k3' }, { id: 'openai/gpt-4o-mini' }];
var ids = function (q) { return r.rankModels(q, ms).map(function (m) { return m.id; }); };
is(ids('cl son')[0] === 'anthropic/claude-sonnet-4', 'cl son finds claude sonnet');
is(ids('gpt4o').length === 2 && ids('gpt4o')[0] === 'openai/gpt-4o', 'gpt4o finds both, the shorter first');
is(ids('kimi')[0] === 'moonshotai/kimi-k3' && ids('kimi').length === 1, 'a word the tail starts with');
is(ids('zzz').length === 0 && ids('').length === 4, 'nothing fits nonsense, and everything fits nothing typed');
var bc = r.braveCard({ key_set: true, searches: { '~lur': { '2026-10': 2 } } });
is(bc.indexOf('~lur') > 0 && bc.indexOf('2026-10: 2') > 0 && bc.indexOf('data-clear-brave') > 0, 'the Brave card counts each ship and offers removal');
is(r.braveCard({}).indexOf('no key set') > 0, 'a vendor without a key is told so');
// the catalog filters are the same search, live and fuzzy: "opus 5"
// finds claude-opus-5 among the rest, and the provider's name counts
var cat = [{ id: 'anthropic/claude-opus-4.1', provider: 'openrouter', enabled: true }, { id: 'anthropic/claude-opus-5', provider: 'openrouter', enabled: false },
  { id: 'openai/gpt-5-mini', provider: 'openrouter', enabled: true }];
var hits = function (html) { return (html.match(/<code>[^<]+<\/code>/g) || []).map(function (c) { return c.slice(6, -7); }); };
// a vendor's public catalog carries no enabled field: every row is sold
var pub = cat.map(function (x) { return { id: x.id, provider: x.provider }; });
is(hits(r.buyCatalog(pub, 'opus 5'))[0] === 'anthropic/claude-opus-5', 'the buyer\'s filter finds opus 5 first');
is(hits(r.buyCatalog(pub, 'gpt mini')).length === 1, 'and gpt mini alone');
is(hits(r.buyCatalog(pub, 'pro')).length === 0, 'a word strewn through the provider\'s name is no match');
is(hits(r.buyCatalog(pub, 'openrouter')).length === 3, 'the provider\'s name, whole, finds its models');
is(hits(r.buyCatalog(cat, 'openrouter')).indexOf('anthropic/claude-opus-5') < 0, 'a ship\'s own row switched off is not offered');
is(r.buyCatalog(cat, 'zzz').indexOf('No model fits') > 0, 'nothing fits nonsense, and says so');
is(r.catalog(cat, 'opus 5').indexOf('1 of 3 rows') > 0 || r.catalog(cat, 'opus 5').indexOf('2 of 3 rows') > 0, 'the vendor\'s filter counts what fits');
// a word a word in the id starts with ranks above one inside a word,
// and a tie goes to the shorter id
var op = ['anthropic/claude-opus-4.5', 'anthropic/claude-opus-5.5:batch', 'anthropic/claude-opus-5.5', 'anthropic/claude-opus-5'].map(function (i) { return { id: i }; });
var ord = r.rankModels('opus 5', op).map(function (m) { return m.id; });
is(ord[0] === 'anthropic/claude-opus-5' && ord[1] === 'anthropic/claude-opus-5.5' && ord[3] === 'anthropic/claude-opus-4.5', 'opus 5 ranks 5 and 5.5 above 4.5, the shorter id first');
var cv = r.catalog(cat, 'opus');
is(cv.indexOf('cat-filter') > cv.indexOf('Brave search') && cv.indexOf('cat-filter') < cv.indexOf('<table'), 'the catalog filter sits on its own table, below the two cards');
// the Data view: a rate a day leaves today out, the balance's runway
// is in words, and each view draws its charts and tables
var days = []; for (var di = 0; di < 10; di++) days.push({ day: '2026-10-0' + di, spent: di === 9 ? 999000000 : 1000000, requests: 2, 'in': 10, out: 5, credited: 0, cost: 400000 });
is(r.rateOf(days, 'spent', 7) === 1000000, 'the rate a day leaves out today, which is not over');
is(r.runway(30000000, 1000000).n === '30 days' && r.runway(0, 1).n === 'empty' && r.runway(5, 0).n === 'no spend', 'the runway says how long the balance lasts');
is(r.runway(1500000, 1000000).n === '1 day' && r.runway(500000, 1000000).n === 'under a day', 'one day is a day, and less is under a day');
var md = r.myData({ vendor: '~nisfeb', balance: 30000000, daily: { days: 10, series: days, models: [{ model: 'a/x', spent: 3000000, requests: 6, 'in': 30, out: 15 }] }, lease: { usage: 1000000, limit: 5000000 } });
is(md.indexOf('<svg') > 0 && md.indexOf('a/x') > 0 && md.indexOf('30 days') > 0 && md.indexOf('of a $5.00 cap') > 0, 'the customer\'s Data view charts its days, its models, its runway and its lease');
is(r.myData({ vendor: '~nisfeb' }).indexOf('version 25') > 0, 'a vendor not yet on 25 is named as the reason');
var vd = r.vendorData({ totals: { series: days, models: [] }, accounts: [{ account: { ship: '~lur', balance: '5000000' }, usage: { series: days }, lease: { usage_seen: 100000, limit: 900000 } }],
  providers: [{ id: 'or', name: 'OpenRouter', credits: { total: '50', used: '10.5' } }, { id: 'x', name: 'Other', credits: null }] }, 30);
is(vd.indexOf('~lur') > 0 && vd.indexOf('$39.50') > 0 && vd.indexOf('Other') < 0 && vd.indexOf('$0.10 of $0.90') > 0, 'the provider\'s Data view lists customers, leases and what OpenRouter has left');
var short = r.vendorData({ totals: { series: days }, accounts: [{ account: { ship: '~lur', balance: '0' }, usage: { series: days }, lease: { provider: 'or', usage_seen: 1000000, limit: 51000000 } }],
  providers: [{ id: 'or', name: 'OpenRouter', credits: { total: '50', used: '10' } }] }, 30);
is(short.indexOf('the leases may spend $50.00 but the account has $40.00 left') > 0, 'leases that may spend more than the provider account has are called out');
is(vd.indexOf('may spend') > 0 && vd.indexOf('leases may spend $') < 0, 'and a provider with room for its leases is not');
// a lease's charge has no token counts, and says so rather than zeros
var lg = r.ledger([{ kind: 'debit', amount: 1000, model: 'openrouter', 'in': 0, out: 0, mode: 'lease', ref: 'lease-1', at: '2026-10-09T00:00:00Z' },
  { kind: 'debit', amount: 2000, model: 'a/x', 'in': 12, out: 7, mode: 'proxy', ref: 'r1', at: '2026-10-09T00:00:00Z' }]);
is(lg.indexOf('12 in, 7 out') > 0 && lg.indexOf('0 in, 0 out') < 0, 'a charge with counts shows them, one without shows none');
var leaseOnly = r.ledger([{ kind: 'debit', amount: 1000, model: 'openrouter', 'in': 0, out: 0, mode: 'lease', ref: 'lease-1', at: '2026-10-09T00:00:00Z' }]);
is(leaseOnly.indexOf('Tokens') < 0, 'a ledger with no counts at all has no Tokens column');
var noTok = days.map(function (x) { return { day: x.day, spent: x.spent, requests: 1, 'in': 0, out: 0, credited: 0 }; });
var mdl = r.myData({ vendor: '~nisfeb', balance: 1, daily: { days: 10, series: noTok, models: [{ model: 'openrouter', spent: 1, requests: 1, 'in': 0, out: 0 }] }, lease: { usage: 1, limit: 2 } });
is(mdl.indexOf('Tokens') < 0 && mdl.indexOf('>tokens<') < 0, 'a Data view with no counts shows no tokens anywhere');
is(r.usageCard({ ledger: [{ kind: 'debit', amount: 5, model: 'openrouter', 'in': 0, out: 0, mode: 'lease', at: new Date().toISOString() }] }).indexOf('>tokens<') < 0, 'the Usage card shows no tokens when none were counted');
var rcard = r.suggestedCard([{ id: 'a/b', enabled: true }], true);
is(rcard.indexOf('typesafe/jev-1.13') > 0 && pickIds('tier-decision')[0] === 'typesafe/jev-1.13', 'with one it offers Jev first');
var bcard = r.suggestedCard([{ id: 'a/b', enabled: true }]);
var bsel = bcard.slice(bcard.indexOf('id="feat-orrery_browsing"'), bcard.indexOf('</select>', bcard.indexOf('id="feat-orrery_browsing"')));
is(bsel.indexOf('value="zdr"') > 0 && bsel.indexOf('value="frontier"') < 0, 'the browsing reader can be put on the zdr tier only');
var jsrow = r.checkoutRows({ n1: { url: 'javascript:alert(1)', status: 'pending', amount: 1 }, n2: { url: 'https://pay.example/x', status: 'pending', amount: 1 } });
is(jsrow.indexOf('javascript:') < 0 && jsrow.indexOf('https://pay.example/x') > 0, 'a checkout url that is not a web address is never linked');
var pay = r.payments({ public_url: 'https://x.io', own_free: false }, [], [], null, [], [], { vendor: '~nisfeb', self: '~syx' });
is(pay.indexOf('data-use-this-ship="~syx"') > 0 && pay.indexOf('to do</span> My own ship') > 0, 'the own use card offers this ship and says what is left');
var pay2 = r.payments({ public_url: 'https://x.io', own_free: true }, [], [], null, [], [], { vendor: '~syx', self: '~syx' });
is(pay2.indexOf('data-use-this-ship') < 0 && (pay2.match(/class="pos">done/g) || []).length === 3, 'and says all three done when they are');
var freeAcct = r.myAccount({ vendor: '~syx', self: '~syx', free: true, balance: 0, ledger: [] }, []);
is(freeAcct.indexOf('Top up') < 0 && freeAcct.indexOf('nothing is charged') > 0, 'a free ship is offered no top-up');
// reins awareness and provider UI
var reinsUp = { available: true, note: '', hosts: [{ ship: '~syx', harness: 'up', agents: [] }], models: [{ id: 'claude-code/claude-opus-5-5' }, { id: 'antigravity/gemini-4-neon-high' }], accounts: ['personal'] };
var reinsOff = { available: false, note: '%reins is not installed on this ship', hosts: [], models: [], accounts: [] };
var pNoReins = r.providers([], {}, null, reinsOff);
is(pNoReins.indexOf('id="reins-card"') < 0 && pNoReins.indexOf('value="reins"') > 0, 'providers hides banner when reins is absent but still lists kind reins');
var pWithReins = r.providers([], {}, null, reinsUp);
is(pWithReins.indexOf('id="reins-card"') > 0 && pWithReins.indexOf('data-add-reins="1"') > 0 && pWithReins.indexOf('2 models across 1 online host (~syx)') > 0, 'providers shows reins banner and quick add button when reins is available');
var reinsRow = { id: 'reins', name: 'Reins', kind: 'reins', base_url: '', api_key: '', provisioning_key: '', host: '~syx', account: 'personal' };
var pConfigured = r.providers([reinsRow], {}, 'reins', reinsUp);
is(pConfigured.indexOf('Configured as a provider') > 0 && pConfigured.indexOf('data-add-reins') < 0, 'configured reins banner stops offering add');
is(pConfigured.indexOf('id="p-url-wrap" hidden') > 0 && pConfigured.indexOf('id="p-rhost-wrap"') > 0 && pConfigured.indexOf('value="~syx"') > 0, 'editing a reins provider hides url/key and shows host/account');
var acctReins = r.myAccount({ vendor: '~nisfeb', self: '~syx', balance: 0, ledger: [] }, [], reinsUp, []);
is(acctReins.indexOf('data-use-reins="1"') > 0 && acctReins.indexOf('Use Reins models') > 0, 'customer account offers Use Reins models when reins is installed with models');
var reinsEmpty = { available: true, note: 'no online %reins host with a running harness', hosts: [], models: [], accounts: [] };
var acctReinsEmpty = r.myAccount({ vendor: '~nisfeb', self: '~syx', balance: 0, ledger: [] }, [], reinsEmpty, []);
is(acctReinsEmpty.indexOf('data-use-reins') < 0 && acctReinsEmpty.indexOf('no online %reins host') > 0, 'customer account hides Use Reins button when no inference models are online');
var acctReinsDisabled = r.myAccount({ vendor: '~syx', self: '~syx', free: true, balance: 0, ledger: [] }, [], reinsUp, [reinsRow], [{ id: 'claude-code/default', provider: 'reins', enabled: false }]);
is(acctReinsDisabled.indexOf('Active') < 0 && acctReinsDisabled.indexOf('data-use-reins="1"') > 0, 'customer account does not show Active when reins rows are all disabled');
var acctReinsActive = r.myAccount({ vendor: '~syx', self: '~syx', free: true, balance: 0, ledger: [] }, [], reinsUp, [reinsRow], [{ id: 'claude-code/default', provider: 'reins', enabled: true }]);
is(acctReinsActive.indexOf('data-use-reins') < 0 && acctReinsActive.indexOf('Active') > 0, 'customer account shows Active once reins free inference has an enabled row');
var payReins = r.payments({ public_url: 'https://x.io', own_free: false }, [], [], null, [], [], { vendor: '~nisfeb', self: '~syx' }, reinsUp);
is(payReins.indexOf('data-use-reins="1"') > 0, 'own use card offers Use Reins models when reins is available with models');
var payReinsEmpty = r.payments({ public_url: 'https://x.io', own_free: false }, [], [], null, [], [], { vendor: '~nisfeb', self: '~syx' }, reinsEmpty);
is(payReinsEmpty.indexOf('data-use-reins') < 0, 'own use card omits Use Reins button when no models are online');
// unreachable vendor regressions: vendor switcher + Use Reins render immediately and local flows use ?own=1
var staleAcct = r.myAccount({ vendor: '~nisfeb', self: '~syx', stale: 99999, balance: -76195, ledger: [] }, [], reinsUp, []);
is(staleAcct.indexOf('id="v-ship"') > 0 && staleAcct.indexOf('data-set-vendor="1"') > 0 && staleAcct.indexOf('data-use-reins="1"') > 0,
  'stale unreachable vendor still renders vendor switcher and Use Reins button without plans');
is(r.myData({ vendor: '~nisfeb' }, 'loading').indexOf('Reading daily usage from') > 0 && r.myData({ vendor: '~nisfeb' }, 'loading').indexOf('version 25') < 0,
  'Data view shows loading placeholder instead of version 25 while fetching remote history');
is(r.myData({ vendor: '~nisfeb' }, 'unreachable').indexOf('Could not read daily usage') > 0,
  'Data view shows unreachable notice when remote history fails');
is(r.myKeys([{ id: 'k1', name: 'k', made: '2026-10-08T00:00:00Z' }], 'loading', null, null).indexOf('Reading inference config') > 0,
  'Keys view draws keys immediately with loading placeholder while /inference is pending');
var jsSrc = fs.readFileSync(__dirname + '/../code/nex/armillary/armillary.js', 'utf8');
var useReinsBlock = jsSrc.slice(jsSrc.indexOf('} else if (d.useReins)'), jsSrc.indexOf('} else if (d.useThisShip)'));
is(useReinsBlock.indexOf("api('/catalog')") < 0 && useReinsBlock.indexOf("api('/catalog?own=1')") > 0,
  'useReins reads local catalog (?own=1) and never blocks on a remote vendor');
var refreshBlock = jsSrc.slice(jsSrc.indexOf('function refresh()'), jsSrc.indexOf('function later()'));
is(refreshBlock.indexOf("api('/plans?own=1'") > 0 && refreshBlock.indexOf("api('/catalog?own=1'") > 0,
  'provider mode views read local plans and catalog (?own=1)');
is(refreshBlock.indexOf('if (refreshing)') < 0 && refreshBlock.indexOf('++refreshGen') > 0 && refreshBlock.indexOf('viewAbort.abort()') > 0,
  'refresh uses generation counter and AbortController instead of a blocking lock');

// redesigned UI: usage gauge, Grubbery visual tokens, stored-card vs Stripe checkout
var gd = r.usageGaugeData({ balance: 3500000, ledger: [
  { kind: 'credit', amount: 50000000, at: '2026-01-01T00:00:00Z' },
  { kind: 'debit', amount: 1500000, in: 1000, out: 500, at: '2026-09-20T00:00:00Z' },
] }, now);
is(gd.percent === 70 && gd.tone === 'ok' && gd.statusLabel === 'Healthy', 'gauge computes 70% healthy remaining share without lifetime-credit drift');
var gdLow = r.usageGaugeData({ balance: 500000, ledger: [{ kind: 'credit', amount: 5000000, at: '2026-09-01T00:00:00Z' }] }, now);
is(gdLow.tone === 'low' && gdLow.statusLabel === 'Low balance', 'under $1 balance is marked low');
var gdEmpty = r.usageGaugeData({ balance: 0, ledger: [] }, now);
is(gdEmpty.percent === 0 && gdEmpty.tone === 'empty', 'zero balance renders empty gauge');
var gdClosed = r.usageGaugeData({ balance: 5000000, closed: true, ledger: [] }, now);
is(gdClosed.percent === 0 && gdClosed.tone === 'closed', 'closed account tone aligns with Hoon');
var gdFree = r.usageGaugeData({ free: true, balance: 0, ledger: [] }, now);
is(gdFree.percent === 100 && gdFree.tone === 'free', 'free self-hosted ship renders unlimited gauge');
var gdDaily = r.usageGaugeData({
  balance: 6000000, ledger: fifty,
  daily: { days: 2, series: [{ day: '2026-09-20', spent: 4000000, 'in': 700, out: 300 }] },
}, now);
is(gdDaily.percent === 60 && gdDaily.floor === false && gdDaily.tokens30 === 1000,
  'usageGaugeData uses daily.series for spent30, tokens30, and floor=false when present');
var gaugeHtml = r.usageGauge({ balance: 3500000, lease: { usage: 500000, limit: 3500000 }, ledger: rows }, now);
is(gaugeHtml.indexOf('role="meter"') > 0 && gaugeHtml.indexOf('Direct lease:') > 0, 'usageGauge renders accessible meter and lease summary');
var acctLinked = r.myAccount({
  vendor: '~nisfeb', balance: 3500000, ledger: rows,
  host_billing: { linked: true, provider: 'infinitum', label: 'Infinitum Systems', card_hint: 'Visa 4242' },
}, []);
is(acctLinked.indexOf('role="meter"') > 0 && acctLinked.indexOf('Token usage history') > 0, 'redesigned Account renders usage gauge and token usage history');
is(acctLinked.indexOf('Infinitum Systems') > 0 && acctLinked.indexOf('Visa 4242') > 0 && acctLinked.indexOf('value="stored-card" checked') > 0,
  'linked host billing defaults to Saved card in-situ top-up with card hint');
var acctUnlinked = r.myAccount({ vendor: '~nisfeb', balance: 3500000, ledger: rows }, []);
is(acctUnlinked.indexOf('value="stored-card"') < 0 && acctUnlinked.indexOf('value="stripe" checked') > 0,
  'unlinked ship falls back to Stripe Card checkout rail by default');

// embeddable widget (Grubbery Ask Jake usage + in-situ top-up hooks)
var w = require('../code/nex/armillary/widget.js');
is(w.formatUsd(3500000, false) === '$3.50' && w.formatUsd(500, false) === '<$0.01' && w.formatUsd(0, true) === 'Free', 'widget formats USD cleanly');
is(w.parseDollarsToMicro('$10.50') === 10500000 && w.parseDollarsToMicro('abc') === null && w.parseDollarsToMicro('-5') === null, 'widget parses dollar input safely');
is(w.webUrl('https://checkout.stripe.com/c/pay/cs_1') === 'https://checkout.stripe.com/c/pay/cs_1' && w.webUrl('javascript:alert(1)') === '', 'widget rejects non-http URLs');
var wSample = {
  configured: true, free: false, closed: false, funded: true,
  balance: 3500000, balance_text: '$3.50', status: 'ok', app_url: '/apps/armillary',
  gauge: { percent: 70, spent_30d: 1500000, tokens_30d: 12500, tone: 'ok' },
  topup: {
    available: true, method: 'stored-card', presets: [5000000, 10000000, 25000000],
    stored_card: { linked: true, provider: 'infinitum', label: 'Infinitum Systems', card_hint: 'Visa 4242' },
  },
};
var badge = w.renderBadge(wSample, { open: false });
is(badge.indexOf('$3.50') > 0 && badge.indexOf('role="meter"') > 0 && badge.indexOf('data-armw-toggle="1"') > 0, 'widget badge renders balance, mini gauge, and top-up trigger');
var popLinked = w.renderPopover(wSample, { rail: 'stored-card', amountText: '12.50' });
is(popLinked.indexOf('Infinitum Systems') > 0 && popLinked.indexOf('Visa 4242') > 0 && popLinked.indexOf('Charge card') > 0 && popLinked.indexOf('data-armw-preset="5000000"') > 0 && popLinked.indexOf('value="12.50"') > 0,
  'widget popover renders Infinitum saved-card instant top-up and preserves typed amount');
var wFloor = JSON.parse(JSON.stringify(wSample));
wFloor.gauge.floor = true;
is(w.renderPopover(wFloor, { rail: 'stored-card' }).indexOf('$1.50+ used (30d)') > 0,
  'widget popover appends + when 30-day usage is a ledger floor');
var wUnlinked = JSON.parse(JSON.stringify(wSample));
wUnlinked.topup.method = 'checkout';
wUnlinked.topup.stored_card.linked = false;
var popFallback = w.renderPopover(wUnlinked, { rail: 'stripe', statusText: 'Declined', statusTone: 'bad', fallbackAmount: 5000000 });
is(popFallback.indexOf('Saved card') < 0 && popFallback.indexOf('Top up') > 0 && popFallback.indexOf('data-armw-fallback="5000000"') > 0,
  'widget popover falls back to Stripe checkout rail and renders fallback CTA on decline');
is(popLinked.indexOf('role="group"') > 0 && popLinked.indexOf('aria-pressed="true"') > 0,
  'widget rail selector carries ARIA group role and pressed state');
var popArmed = w.renderPopover(wSample, { rail: 'stored-card', armedPreset: 10000000 });
is(popArmed.indexOf('armw-preset armed') > 0 && popArmed.indexOf('Charge $10.00?') > 0,
  'widget popover arms saved-card preset for two-click confirmation');
var errBadge = w.renderBadge(null, { loadError: true });
is(errBadge.indexOf('Billing unavailable') > 0 && errBadge.indexOf('data-armw-retry="1"') > 0 && errBadge.indexOf('Set up AI') < 0,
  'widget shows error state instead of setup prompt when usage fetch fails');

// remote vendor usage_30d and 20-row remote status floor checks
var gU30 = r.usageGaugeData({ vendor: '~nisfeb', balance: 2000000, usage_30d: { spent: 8000000, requests: 42, tokens: 12000 }, ledger: [] }, now);
is(gU30.percent === 20 && gU30.tone === 'low' && gU30.spent30 === 8000000 && gU30.tokens30 === 12000 && gU30.floor === false,
  'usageGaugeData prefers compact usage_30d from remote status.json');
var twenty = []; for (var j = 0; j < 20; j++) twenty.push(rows[1]);
var gRem20 = r.usageGaugeData({ vendor: '~nisfeb', balance: 2000000, ledger: twenty }, now);
is(gRem20.floor === true, 'usageGaugeData marks 20-row recent remote ledger as a floor');

// double-charge, shared localStorage idempotency, mount cleanup & popover-dismissal checks
var widgetSrc = fs.readFileSync(__dirname + '/../code/nex/armillary/widget.js', 'utf8');
is(widgetSrc.indexOf('ev._armwInside') > 0 && widgetSrc.indexOf('composedPath') > 0,
  'widget protects in-popover clicks from closing the popover on re-render');
is(widgetSrc.indexOf('!err.data.ambiguous') > 0 && widgetSrc.indexOf('nextIdemKey') > 0 && widgetSrc.indexOf('IDEM_TTL_MS') > 0 && widgetSrc.indexOf('armillary-topup-idem') > 0,
  'widget guards fallback against ambiguous failures and shares localStorage idempotency keys');
is(widgetSrc.indexOf('container.__armw') > 0 && widgetSrc.indexOf('armw-sr-live') > 0 && widgetSrc.indexOf('armedPreset') > 0 && widgetSrc.indexOf('closePopover') > 0,
  'widget cleans up prior mounts, keeps a persistent aria-live region, confirms saved-card presets, and restores toggle focus');
is(jsSrc.indexOf('var topupBusy') > 0 && jsSrc.indexOf('!e.data.ambiguous') > 0 && jsSrc.indexOf('nextTopupIdem') > 0 && jsSrc.indexOf('TOPUP_IDEM_TTL_MS') > 0 && jsSrc.indexOf('armillary-topup-idem') > 0,
  'armillary.js guards concurrent top-ups, shares localStorage idempotency keys, and suppresses fallback on ambiguous errors');
is(jsSrc.indexOf('grubbery-theme-sync') > 0 && jsSrc.indexOf('/grubbery/tiles/launcher') > 0 && jsSrc.indexOf('armedPreset') > 0,
  'armillary.js syncs Grubbery theme bidirectionally and confirms saved-card presets');

// Grubbery visual language & smoke-test markup invariants
var htmlSrc = fs.readFileSync(__dirname + '/../code/nex/armillary/armillary.html', 'utf8');
var cssSrc = fs.readFileSync(__dirname + '/../code/nex/armillary/armillary.css', 'utf8');
var retSrc = fs.readFileSync(__dirname + '/../code/nex/armillary/return.html', 'utf8');
is(htmlSrc.indexOf('grubbery-theme') > 0 && htmlSrc.indexOf('id="theme-toggle"') > 0 && htmlSrc.indexOf('id="mode"') > 0 && htmlSrc.indexOf('id="admin-note"') > 0,
  'armillary.html syncs Grubbery theme and preserves navigation/provider controls');
is(cssSrc.indexOf('#f5f4f0') > 0 && cssSrc.indexOf('#5b46c4') > 0 && cssSrc.indexOf('html[data-theme="dark"]') > 0 && cssSrc.indexOf('prefers-color-scheme') < 0,
  'armillary.css uses Grubbery visual tokens and defaults to light like Grubbery');
is(retSrc.indexOf('href="/apps/armillary"') < 0 && retSrc.indexOf('prefers-color-scheme') < 0,
  'return.html omits vendor-origin owner link and defaults to light like Grubbery');

// inline checkout timer UI: no blank tab/redirect on click, renders inline in Armillary
is(jsSrc.indexOf("window.open('', '_blank')") < 0 && jsSrc.indexOf('TAB_STYLE') < 0,
  'armillary.js never opens a blank loading tab for checkout generation');
is(widgetSrc.indexOf("window.open('', '_blank')") < 0 && widgetSrc.indexOf('openWindow') < 0,
  'widget.js never opens a blank loading tab for checkout generation');
is(cssSrc.indexOf('prefers-reduced-motion: reduce') > 0,
  'armillary.css respects prefers-reduced-motion for checkout spinner');
is(widgetSrc.indexOf('statusLive') > 0 && widgetSrc.indexOf("tone === 'ok' || tone === 'bad'") > 0,
  'widget.js separates live announcements from 1s counter ticks and omits counter on terminal tones');
is(jsSrc.indexOf('planButtons(plans, coBusy)') > 0 && jsSrc.indexOf('dEl.textContent !== nextMsg') > 0,
  'armillary.js disables plan buttons during checkout generation and avoids live-region churn');
var coWork = r.checkoutProgressBox({ rail: 'btcpay', amount: 5000000, phase: 'working', msg: 'Waiting for ~nisfeb', elapsed: 4 });
is(coWork.indexOf('id="checkout-progress"') > 0 && coWork.indexOf('Generating $5.00 Bitcoin invoice') > 0 && coWork.indexOf('4 s') > 0 && coWork.indexOf('Waiting for ~nisfeb') > 0,
  'inline checkout progress box shows rail, amount, step message, and ticking seconds');
var coReady = r.checkoutProgressBox({ rail: 'btcpay', amount: 5000000, phase: 'ready', url: 'https://btcpay.example/i/1', elapsed: 2 });
is(coReady.indexOf('is-ready') > 0 && coReady.indexOf('https://btcpay.example/i/1') > 0 && coReady.indexOf('Open invoice') > 0 && coReady.indexOf('Generated in 2 s') > 0,
  'ready checkout progress box shows inline Open invoice button and elapsed time');
var coXss = r.checkoutProgressBox({ rail: 'stripe', amount: 5000000, phase: 'ready', url: 'javascript:alert(1)', elapsed: 1 });
is(coXss.indexOf('javascript:') < 0, 'inline checkout box refuses non-http checkout URLs');
var coErr = r.checkoutProgressBox({ rail: 'stripe', amount: 5000000, phase: 'error', error: 'below minimum', elapsed: 3 });
is(coErr.indexOf('is-bad') > 0 && coErr.indexOf('below minimum') > 0 && coErr.indexOf('data-dismiss-checkout="1"') > 0,
  'error checkout progress box shows inline refusal with Dismiss button');
is(r.checkoutProgressBox(null) === '', 'null checkout state renders nothing');

// decisions-only provider UI: provider table, form, lease filter, tier picker, and catalog
var decProv = { id: 'clef', name: 'Clef-2', kind: 'decisions', base_url: 'https://litellm.lan/decision/v1', api_key: '', model: 'clef-2' };
var orProv = { id: 'open', name: 'OpenRouter', kind: 'openrouter', base_url: 'https://openrouter.ai/api/v1', api_key: '••••1234' };
var pvDec = r.providers([decProv, orProv], {}, 'clef');
is(pvDec.indexOf('data-test="clef"') > 0 && pvDec.indexOf('data-import="clef"') < 0 && pvDec.indexOf('data-import="open"') > 0,
  'decisions provider row shows Test and omits Import');
is(pvDec.indexOf('clef-2') > 0 && pvDec.indexOf('id="p-dmodel"') > 0 && pvDec.indexOf('id="p-dmodel-wrap">') > 0,
  'editing a decisions provider shows its model input');
var lsHtml = r.leaseSetting({ lease_provider: '' }, [decProv, orProv]);
is(lsHtml.indexOf('value="open"') > 0 && lsHtml.indexOf('value="clef"') < 0,
  'leaseSetting excludes decisions providers');
var decCard = r.suggestedCard([{ id: 'a/b', enabled: true }], true, [decProv, orProv], 'clef');
is(pickIds('tier-decision')[0] === 'clef-2' && pickIds('tier-decision')[1] === 'typesafe/jev-1.13' && pickIds('tier-decision')[2] === 'a/b',
  'decision tier picker lists decisions provider model before Jev and chat models');
is(decCard.indexOf('id="tier-decision-provider"') > 0 && decCard.indexOf('value="clef" selected') > 0 && decCard.indexOf('value="open"') > 0,
  'decision provider selector lists decisions and openrouter providers with current choice selected');
var blankDec = { id: 'gen', name: 'Generic', kind: 'decisions', base_url: 'https://gen.lan/v1', api_key: '', model: '' };
var autoCard = r.suggestedCard([{ id: 'a/b', enabled: true }], true, [blankDec, orProv], '', 'open');
is(autoCard.indexOf('auto (OpenRouter)') > 0,
  'auto option shows the resolved provider when a blank-model decisions provider sits beside OpenRouter');
var emptyDecCat = r.catalog([], '', [decProv], 'clef');
is(emptyDecCat.indexOf('data-tier="decision"') > 0 && emptyDecCat.indexOf('tier-decision-provider') > 0,
  'catalog still renders tiers card when only a decisions provider exists with no chat catalog rows');
is(jsSrc.indexOf("api('/settings').then(function (st)") > 0 && jsSrc.indexOf('Tiers saved, but decision provider failed:') > 0,
  'saveSuggested fetches fresh settings before PUT and surfaces partial failure clearly');

// default ~nisfeb provider, lenient @p input normalization, and automated billing UI
is(r.normalizeShipInput('nisfeb') === '~nisfeb' && r.normalizeShipInput('  ~RICSUL-BILWYT ') === '~ricsul-bilwyt' && r.normalizeShipInput('') === '',
  'normalizeShipInput trims, lowercases, and adds leading ~ when omitted');
var vcDef = r.vendorCard({ vendor: '~nisfeb', default_vendor: '~nisfeb', vendor_is_default: true }, '~nisfeb');
is(vcDef.indexOf('default</span>') > 0 && vcDef.indexOf('data-reset-vendor') < 0,
  'vendorCard marks ~nisfeb as default and omits reset button');
var vcCustom = r.vendorCard({ vendor: '~syx', default_vendor: '~nisfeb', vendor_is_default: false }, '~syx');
is(vcCustom.indexOf('custom override') > 0 && vcCustom.indexOf('data-reset-vendor="1"') > 0 && vcCustom.indexOf('Use default (~nisfeb)') > 0,
  'vendorCard shows custom override badge and reset button for alternative providers');
var vcEmpty = r.vendorCard({ vendor: '', default_vendor: '~nisfeb', vendor_is_default: false }, '');
is(vcEmpty.indexOf('data-reset-vendor="1"') > 0, 'vendorCard offers Use default when vendor is cleared');
var abHtml = r.autoBillingCard({
  config: {
    auto_topup: { enabled: true, threshold_micro: 2000000, amount_micro: 10000000, cooldown_minutes: 60 },
    replenish: { enabled: true, mode: 'top_to', interval: 'monthly', interval_days: 30, amount_micro: 25000000, pause_when_subscribed: true },
    caps: { max_single_micro: 50000000, max_daily_micro: 100000000, max_daily_count: 3, max_monthly_micro: 500000000, max_monthly_count: 20, max_consecutive_failures: 3 },
  },
  state: {
    paused: true, pause_reason: 'card requires 3DS confirmation', pending_idem: 'autotop_1_2_1000', pending_amount: 10000000,
    action_url: 'https://checkout.stripe.com/3ds', next_replenish_at: '2027-01-20T00:00:00Z', last_outcome: 'requires_action',
    history: [{ at: '2026-12-21T12:00:00Z', kind: 'auto-topup', amount: 10000000, status: 'paid', note: '$10.00' }],
  },
  decision: { action: 'none', reason: 'card requires 3DS confirmation' },
  host_billing: { linked: true },
}, { vendor: '~nisfeb', free: false });
is(abHtml.indexOf('id="auto-billing-card"') > 0 && abHtml.indexOf('Paused') > 0 && abHtml.indexOf('https://checkout.stripe.com/3ds') > 0 && abHtml.indexOf('data-resume-autobill="1"') > 0 && abHtml.indexOf('autotop_1_2_1000') > 0,
  'autoBillingCard renders paused banner, safe 3DS link, pending key, and resume button');
var abXss = r.autoBillingCard({
  state: { paused: true, pause_reason: 'x', action_url: 'javascript:alert(1)' },
  host_billing: { linked: true },
}, { vendor: '~nisfeb', free: false });
is(abXss.indexOf('javascript:') < 0, 'autoBillingCard rejects non-http action URLs');
var abOff = r.autoBillingCard({ host_billing: { linked: true } }, { vendor: '~nisfeb', free: false });
is(abOff.indexOf('status-pill is-off">Off<') > 0 && abOff.indexOf('is-empty') < 0,
  'autoBillingCard renders neutral Off pill instead of red error pill when disabled');
var abPend = r.autoBillingCard({
  state: { paused: false, pending_idem: 'autotop_9_1_1000', pending_amount: 10000000 },
  host_billing: { linked: true },
}, { vendor: '~nisfeb', free: false });
is(abPend.indexOf('Pending automated charge:') > 0 && abPend.indexOf('data-resume-autobill="1"') > 0,
  'autoBillingCard surfaces pending alert and Resume button even before pause flag is set');
is(r.autoBillingCard({}, { vendor: '~syx', free: true }) === '', 'autoBillingCard hides on free self-hosted ships');

// Advanced section: simplified customer nav, routing, embedded views, loading/duplicate-view guards
is(htmlSrc.indexOf('<a href="#account">Account</a>') > 0 && htmlSrc.indexOf('<a href="#advanced">Advanced</a>') > 0,
  'customer nav shows Account and Advanced');
var custNav = htmlSrc.slice(htmlSrc.indexOf('id="nav-customer"'), htmlSrc.indexOf('</nav>', htmlSrc.indexOf('id="nav-customer"')));
var vendNav = htmlSrc.slice(htmlSrc.indexOf('id="nav-vendor"'), htmlSrc.indexOf('</nav>', htmlSrc.indexOf('id="nav-vendor"')));
is(custNav.indexOf('#data') < 0 && custNav.indexOf('#keys') < 0 && custNav.indexOf('#catalog') < 0,
  'Data, Keys, and Catalog moved out of top-level customer nav into Advanced');
is(vendNav.indexOf('#providers') > 0 && vendNav.indexOf('#catalog') > 0 && vendNav.indexOf('#accounts') > 0 && vendNav.indexOf('#payments') > 0 && vendNav.indexOf('#data') > 0 && vendNav.indexOf('#report') > 0,
  'provider nav carries all vendor views independently of customer nav');
is(r.route('#advanced').name === 'advanced' && r.route('#advanced').tab === 'data', 'bare #advanced defaults to data tab');
is(r.route('#advanced/keys').name === 'advanced' && r.route('#advanced/keys').tab === 'keys', '#advanced/keys routes to keys tab');
is(r.route('#advanced/catalog').name === 'advanced' && r.route('#advanced/catalog').tab === 'catalog', '#advanced/catalog routes to catalog tab');
is(r.route('#advanced/bogus').name === 'advanced' && r.route('#advanced/bogus').tab === 'data', 'unknown advanced subtab falls back to data');
is(r.route('#keys').name === 'advanced' && r.route('#keys').tab === 'keys', 'legacy #keys deep-link routes into Advanced keys');
var advKeys = r.advancedShell('keys', r.myKeys([{ id: 'k1', name: 'k', made: '2026-10-08T00:00:00Z' }], 'unavailable', null, null, { embedded: true }));
is((advKeys.match(/<h1>/g) || []).length === 1 && advKeys.indexOf('href="#advanced/keys" aria-current="page"') > 0 && advKeys.indexOf('Could not read inference config right now') > 0,
  'advancedShell renders single h1, marks active subtab, and surfaces unavailable inference config');
var advCat = r.advancedShell('catalog', r.buyCatalog(pub, '', { embedded: true }));
is((advCat.match(/<h1>/g) || []).length === 1 && advCat.indexOf('href="#advanced/catalog" aria-current="page"') > 0 && advCat.indexOf('data-advanced-tab="catalog"') > 0,
  'advancedShell embeds Catalog without duplicate h1 and tags active advanced tab');
var advCatLoad = r.advancedShell('catalog', r.advancedLoading('catalog'));
var advCatErr = r.advancedShell('catalog', r.advancedError('catalog', 'vendor unreachable'));
is(advCatLoad.indexOf('Loading vendor catalog') > 0 && advCatLoad.indexOf('API keys') < 0,
  'Catalog loading state replaces Keys cleanly instead of duplicating Keys');
is(advCatErr.indexOf('Could not load catalog') > 0 && advCatErr.indexOf('data-retry-advanced="catalog"') > 0,
  'Catalog error state renders Retry button instead of leaving stale tab DOM');
is(refreshBlock.indexOf('lastViewKey') > 0 && refreshBlock.indexOf('if (switched) draw(advancedShell(eff.tab, advancedLoading(eff.tab)))') > 0,
  'refresh clears prior tab immediately on view switch');
is(jsSrc.indexOf("if (!(eff.name === 'advanced' && eff.tab === 'keys')) custMinted = null;") > 0,
  'custMinted survives refresh inside Advanced keys tab');
is(jsSrc.indexOf("advBody && advBody.dataset.advancedTab === 'catalog'") > 0,
  'Catalog live filter updates advanced-body without stripping Advanced tabs');

// live balance refresh in Armillary UI and embeddable Grubbery widget
is(r.freshness({ stale: 0, fetched: 'x', fetch_ms: 400 }).indexOf('Just now, in 0.4 s') === 0,
  'freshness shows Just now immediately after a live refresh');
is(jsSrc.indexOf('function refreshBalanceLive') > 0 && jsSrc.indexOf('dd && dd.refreshed === false') > 0 && jsSrc.indexOf('lastAutoBalanceRefreshAt') > 0 && jsSrc.indexOf('liveBalanceVendor') > 0 && jsSrc.indexOf('autoRefreshCooldownMs') > 0 && jsSrc.indexOf('manualBalanceRefreshing') > 0 && jsSrc.indexOf('manualRefreshSeq') > 0 && jsSrc.indexOf('myAutoBilling = null;') > 0,
  'armillary.js deduplicates live balance refresh per vendor, backs off on failures, persists busy button across redraws, guards stale refresh sequence, clears myAutoBilling on vendor switch, and reports unreachable vendor honestly');
is(typeof w.getBalance === 'function' && typeof w.refreshBalance === 'function',
  'ArmillaryWidget exposes getBalance and refreshBalance for Grubbery AI interface');
is(popLinked.indexOf('data-armw-refresh="1"') > 0 && popLinked.indexOf('Refresh') > 0,
  'widget popover includes live Refresh button');
var popRefreshing = w.renderPopover(wSample, { rail: 'stored-card', refreshing: true });
is(popRefreshing.indexOf('data-armw-refresh="1"') > 0 && popRefreshing.indexOf('Refreshing...') > 0 && popRefreshing.indexOf('disabled') > 0,
  'widget popover disables Refresh button while live refresh is in flight');
is(widgetSrc.indexOf("'/balance/refresh'") > 0 && widgetSrc.indexOf('armillary:balance') > 0 && widgetSrc.indexOf('balanceDetail(d)') > 0 && widgetSrc.indexOf('refreshBalance: function') > 0,
  'widget.js wires POST /balance/refresh, normalized armillary:balance event, and controller refreshBalance');

console.log('render-check ok');
