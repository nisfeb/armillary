// armillary's vendor page: providers, the catalog and accounts over
// /apps/armillary/api. Pure render functions first, then the app that
// wires them to the API and the beacon stream.
(function () {
  'use strict';
  var API = '/apps/armillary/api';
  var V1 = '/apps/armillary/v1';
  var KEEP = '/grubbery/api/keep/apps/shell/desks/armillary.desk/desk/data/armillary.armillary_app/beacon/rev';

  // ---- render, pure ----
  function esc(s) {
    return String(s === null || s === undefined ? '' : s).replace(/[<>&"']/g, function (c) {
      return { '<': '&lt;', '>': '&gt;', '&': '&amp;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  // every amount on the ship is an integer of microdollars: one dollar
  // is a million. The page is the only place dollars exist.
  function dollars(micro, places) {
    var n = Number(micro || 0) / 1000000;
    return n.toFixed(places === undefined ? 2 : places);
  }
  function micro(text) {
    var n = parseFloat(String(text === null || text === undefined ? '' : text).replace(/[$,\s]/g, ''));
    if (!isFinite(n)) return null;
    return Math.round(n * 1000000);
  }
  function fmtTime(t) { return t ? esc(String(t).replace('T', ' ').replace('Z', '')) : ''; }
  function signed(micro) {
    var n = Number(micro || 0);
    return '<span class="' + (n < 0 ? 'neg' : '') + '">' + esc(dollars(n)) + '</span>';
  }
  // the margin a row earns, when the upstream cost is known
  function margin(row) {
    var cost = Number(row.cost_in || 0) + Number(row.cost_out || 0);
    var price = Number(row.in || 0) + Number(row.out || 0);
    if (!cost) return '';
    return Math.round(((price - cost) / cost) * 100) + '%';
  }
  function thead(cols) {
    return '<table><thead><tr>' + cols.map(function (c) {
      return '<th scope="col"' + (c.num ? ' class="num"' : '') + '>' + esc(c.name || c) + '</th>';
    }).join('') + '</tr></thead><tbody>';
  }
  function cell(label, html, cls) {
    return '<td data-label="' + esc(label) + '"' + (cls ? ' class="' + cls + '"' : '') + '>' + html + '</td>';
  }

  function reinsSummary(reins) {
    if (!reins || !reins.available) return '';
    var hs = reins.hosts || [];
    var ms = reins.models || [];
    if (!hs.length) return reins.note || 'no online host with a running harness';
    var ships = hs.map(function (h) { return h.ship; }).join(', ');
    return ms.length + ' model' + (ms.length === 1 ? '' : 's') + ' across ' +
      hs.length + ' online host' + (hs.length === 1 ? '' : 's') + ' (' + ships + ')';
  }
  function reinsBanner(reins, rows) {
    if (!reins || !reins.available) return '';
    var hasReins = (rows || []).some(function (p) { return p.kind === 'reins'; });
    var sum = reinsSummary(reins);
    var out = '<div class="card" id="reins-card"><h2>Reins on this ship</h2>' +
      '<p class="muted">' + esc(sum) + '.</p>';
    if (hasReins) {
      out += '<p><span class="pos">Configured as a provider.</span> Use Import on its row to refresh models.</p></div>';
    } else {
      out += '<p>Add Reins as a provider to expose its models through Armillary with no API keys.</p>' +
        '<button data-add-reins="1">Add Reins as a provider</button></div>';
    }
    return out;
  }

  function providers(rows, tests, edit, reins) {
    reins = reins || myReins;
    var out = '<h1>Providers</h1>';
    out += reinsBanner(reins, rows || []);
    if (!rows.length) out += '<p class="muted">No providers yet. Add one below.</p>';
    else {
      out += '<div class="card">' + thead(['Id', 'Name', 'Kind', 'Base URL', 'Key', '']);
      rows.forEach(function (p) {
        var t = tests[p.id];
        var isReins = p.kind === 'reins';
        var isDec = p.kind === 'decisions';
        var urlCell = isReins
          ? (p.host ? '<code>' + esc(p.host) + '</code>' : '<span class="muted">auto (%reins)</span>')
          : esc(p.base_url);
        var keyCell = isReins
          ? (p.account ? '<code>' + esc(p.account) + '</code>' : '<span class="muted">local (%reins)</span>')
          : '<code>' + esc(p.api_key || 'not set') + '</code>';
        var kindCell = esc(p.kind) + (isDec && p.model ? ' <span class="muted">· <code>' + esc(p.model) + '</code></span>' : '');
        out += '<tr>' +
          cell('Id', '<code>' + esc(p.id) + '</code>') +
          cell('Name', esc(p.name)) +
          cell('Kind', kindCell) +
          cell('URL', urlCell) +
          cell('Key', keyCell) +
          cell('', '<button data-test="' + esc(p.id) + '">Test</button>' +
            (isDec ? '' : '<button data-import="' + esc(p.id) + '">Import</button>') +
            '<button data-edit="' + esc(p.id) + '">Edit</button>' +
            '<button class="danger" data-drop="' + esc(p.id) + '">Delete</button>' +
            (t ? '<div class="result' + (t.bad ? ' bad' : '') + '">' + esc(t.text) + '</div>' : '')) +
          '</tr>';
      });
      out += '</tbody></table></div>';
    }
    var cur = edit ? (rows.filter(function (p) { return p.id === edit; })[0] || null) : null;
    out += form(cur, reins);
    return out;
  }
  // the add form, or the same form filled for an edit. On an edit the id
  // is fixed and the two secrets read as their masks: blank keeps them.
  function form(p, reins) {
    reins = reins || myReins;
    var open = p || { id: '', name: '', kind: 'openai-compatible', base_url: '', host: '', account: '', model: '' };
    var or = open.kind === 'openrouter';
    var dc = open.kind === 'decisions';
    var re = open.kind === 'reins';
    var hold = p ? ' placeholder="leave blank to keep"' : '';
    var urlHold = dc ? ' placeholder="https://host/alpha/decisions or .../v1"' : '';
    var hostOpts = ((reins && reins.hosts) || []).map(function (h) {
      return '<option value="' + esc(h.ship) + '">';
    }).join('');
    var acctOpts = ((reins && reins.accounts) || []).map(function (a) {
      return '<option value="' + esc(a) + '">';
    }).join('');
    return '<div class="card" id="provider-form">' +
      '<h2>' + (p ? 'Edit ' + esc(p.id) : 'Add a provider') + '</h2>' +
      '<div class="inline">' +
      '<div class="field"><label for="p-id">Id</label><input id="p-id" name="id" value="' + esc(open.id) + '"' + (p ? ' readonly' : '') + '></div>' +
      '<div class="field"><label for="p-name">Name</label><input id="p-name" name="name" value="' + esc(open.name) + '"></div>' +
      '<div class="field"><label>Kind</label>' +
      '<label><input type="radio" name="kind" value="openai-compatible"' + (!or && !dc && !re ? ' checked' : '') + '> openai-compatible</label> ' +
      '<label><input type="radio" name="kind" value="openrouter"' + (or ? ' checked' : '') + '> openrouter</label> ' +
      '<label><input type="radio" name="kind" value="decisions"' + (dc ? ' checked' : '') + '> decisions</label> ' +
      '<label><input type="radio" name="kind" value="reins"' + (re ? ' checked' : '') + '> reins</label></div>' +
      '<div class="field wide" id="p-url-wrap"' + (re ? ' hidden' : '') + '><label for="p-url">Base URL</label><input id="p-url" name="base_url" value="' + esc(open.base_url) + '"' + urlHold + '></div>' +
      '<div class="field" id="p-key-wrap"' + (re ? ' hidden' : '') + '><label for="p-key">API key</label><input id="p-key" name="api_key" type="password"' + hold + '></div>' +
      '<div class="field" id="p-prov"' + (or ? '' : ' hidden') + '><label for="p-pkey">Provisioning key</label><input id="p-pkey" name="provisioning_key" type="password"' + hold + '></div>' +
      '<div class="field" id="p-dmodel-wrap"' + (dc ? '' : ' hidden') + '><label for="p-dmodel">Model (optional)</label><input id="p-dmodel" name="model" value="' + esc(open.model || '') + '" placeholder="model id, e.g. clef-2"></div>' +
      '<div class="field" id="p-rhost-wrap"' + (re ? '' : ' hidden') + '><label for="p-rhost">Reins host (optional)</label>' +
      '<input id="p-rhost" name="host" value="' + esc(open.host || '') + '" placeholder="auto (best online host)" list="reins-hosts-list">' +
      '<datalist id="reins-hosts-list">' + hostOpts + '</datalist></div>' +
      '<div class="field" id="p-racct-wrap"' + (re ? '' : ' hidden') + '><label for="p-racct">Account (optional)</label>' +
      '<input id="p-racct" name="account" value="' + esc(open.account || '') + '" placeholder="harness default" list="reins-accts-list">' +
      '<datalist id="reins-accts-list">' + acctOpts + '</datalist></div>' +
      '</div>' +
      (re && reins && !reins.available && reins.note ? '<p class="muted">' + esc(reins.note) + '.</p>' : '') +
      '<button data-save-provider="' + esc(open.id) + '">' + (p ? 'Save' : 'Add') + '</button>' +
      (p ? '<button data-cancel-edit="1">Cancel</button>' : '') +
      '</div>';
  }

  // the five tiers a vendor fills, and the features of its customers'
  // apps it maps onto them; a feature stored that is not here still shows.
  // The transcription tier names the speech to text model, and no
  // feature maps onto it
  var TIERS = [
    ['frontier', 'Frontier'],
    ['decision', 'Decision (Jev, a decisions provider, or any chat model)'],
    ['zdr', 'ZDR (keeps no data)'],
    ['private', 'Private'],
    ['transcription', 'Transcription (speech to text)'],
  ];
  // the same names as the lib's +feature-names, which render-check.js
  // holds this list to. Left at none, a feature takes the frontier model,
  // except orrery_browsing, which takes the zdr model, and dictation,
  // which Talon runs on the customer's assistant model
  var FEATURES = [
    ['catch_up', 'Talon catch-up'],
    ['assistant', 'Talon assistant'],
    ['decision', 'Talon decision gate'],
    ['dictation', "Talon dictation (none: the assistant's model)"],
    ['orrery_generator', 'Orrery generator, refine and brief'],
    ['orrery_mail', 'Orrery mail reader'],
    ['orrery_chat', 'Orrery chat reader'],
    ['orrery_telegram', 'Orrery Telegram reader'],
    ['orrery_read', 'Orrery read channel'],
    ['orrery_decider', 'Orrery decider'],
    ['orrery_browsing', 'Orrery browsing reader (ZDR only)'],
  ];
  // features only a model that keeps nothing may run: the server refuses
  // any other tier for them, so their pickers offer only zdr
  var ZDR_ONLY = ['orrery_browsing'];
  // +fuzzyScore, +rankModels: Talon's model search (its rankModels): each
  // word of the query in the id, its name or the part after the last
  // slash, fuzzily (its letters in order, gaps allowed); a word the id
  // starts with ranks before one inside it, before letters strewn through
  function fuzzyScore(q, names) {
    var best = null;
    names.forEach(function (n) {
      // a word the name starts with, then one a word in it starts with
      // (after - / _ or a space: "5" fits opus-5.5 before opus-4.5), then
      // one inside a word, then letters strewn through it
      var at = n.indexOf(q), s = null;
      if (at === 0) s = 0;
      else if (at > 0) {
        s = 1;
        for (var j = at; j >= 0 && s === 1; j = n.indexOf(q, j + 1)) if ('-/_ '.indexOf(n[j - 1]) >= 0) s = 0.5;
      }
      if (s === null) {
        var i = 0, k = 0;
        for (; k < q.length && i >= 0; k++) { i = n.indexOf(q[k], i); if (i >= 0) i++; }
        if (i >= 0) s = 2;
      }
      if (s !== null && (best === null || s < best)) best = s;
    });
    return best;
  }
  function rankModels(query, models) {
    var words = String(query || '').toLowerCase().split(/\s+/).filter(Boolean);
    if (!words.length) return models.slice();
    return models.map(function (m) {
      var id = String(m.id).toLowerCase(), name = String(m.name || m.id).toLowerCase();
      var names = [id, name, id.slice(id.lastIndexOf('/') + 1)], score = 0;
      // the provider counts whole or in part, never letters strewn
      // through it: "pro" strewn through "openrouter" took every model
      var prov = String(m.provider || '').toLowerCase();
      for (var w = 0; w < words.length; w++) {
        var sc = fuzzyScore(words[w], names);
        var ps = prov.indexOf(words[w]) === 0 ? 0 : prov.indexOf(words[w]) > 0 ? 1 : null;
        if (ps !== null && (sc === null || ps < sc)) sc = ps;
        if (sc === null) return null;
        score += sc;
      }
      return [m, score];
    }).filter(Boolean).sort(function (a, b) { return a[1] - b[1] || String(a[0].id).length - String(b[0].id).length; }).map(function (x) { return x[0]; });
  }
  // +modelBox: a model id, searched or typed. The box keeps whatever is
  // typed; the list under it is the models that fit, best first, and a
  // click or Enter on one takes it
  var pickModels = {};   // each model box's candidates, by the box's id
  function modelBox(id, attrs, value, models, placeholder) {
    pickModels[id] = models;
    return '<div class="pick"><input id="' + id + '" ' + attrs + ' value="' + esc(value) +
      '" placeholder="' + esc(placeholder || 'search, or type a model id') +
      '" autocomplete="off" spellcheck="false" data-pick="1" role="combobox" aria-autocomplete="list" aria-expanded="false" aria-controls="' + id + '-list">' +
      '<ul class="pick-list" id="' + id + '-list" role="listbox" hidden></ul></div>';
  }
  function pickList(input) {
    var list = document.getElementById(input.id + '-list');
    if (!list) return null;
    var hits = rankModels(input.value, pickModels[input.id] || []).slice(0, 40);
    list.innerHTML = hits.length ? hits.map(function (m, i) {
      return '<li role="option" id="' + input.id + '-o' + i + '" aria-selected="' + (i === 0) + '" data-pick-id="' + esc(m.id) + '"' + (i === 0 ? ' class="on"' : '') + '>' + esc(m.id) +
        (m.note ? ' <span class="muted">' + esc(m.note) + '</span>' : '') + '</li>';
    }).join('') : '<li class="muted none">No model fits; Save keeps what you typed.</li>';
    list.hidden = false;
    input.setAttribute('aria-expanded', 'true');
    if (hits.length) input.setAttribute('aria-activedescendant', input.id + '-o0');
    else input.removeAttribute('aria-activedescendant');
    return list;
  }
  function pickClose(input) {
    var list = document.getElementById(input.id + '-list');
    if (list) list.hidden = true;
    input.setAttribute('aria-expanded', 'false');
    input.removeAttribute('aria-activedescendant');
  }
  // what the owner typed and has not saved, so a redraw (the catalog
  // filter, the minute's refresh) does not lose it
  var sgDraft = { tiers: {}, features: {}, decision_provider: undefined };
  // +suggestedCard: the tiers this vendor fills and the tier each feature
  // of its customers' apps uses. An app following it switches when the
  // revision moves.
  // .router: this ship has an OpenRouter provider, which Jev and the
  // decisions API need; .provs: configured providers so any decisions
  // provider's model is suggested and the owner can pick which provider
  // serves decisions.
  // mirror pick-decision-provider (without explicit override) so the "auto"
  // option shows which provider live decisions-API calls will hit
  function autoDecisionProvider(provs, model, leaseProv) {
    var all = (provs || []).slice().sort(function (a, b) { return String(a.id).localeCompare(String(b.id)); });
    var decs = all.filter(function (p) { return p.kind === 'decisions'; });
    if (model) {
      var exact = decs.filter(function (p) { return p.model === model; })[0];
      if (exact) return exact;
    }
    if (leaseProv) {
      var lp = all.filter(function (p) { return p.id === leaseProv && p.kind === 'openrouter'; })[0];
      if (lp) return lp;
    }
    var router = all.filter(function (p) { return p.kind === 'openrouter'; })[0];
    if (router) return router;
    var open = decs.filter(function (p) { return !p.model; })[0];
    if (open) return open;
    return decs[0] || null;
  }
  function suggestedCard(rows, router, provs, decProv, leaseProv) {
    provs = provs || [];
    var decProvs = provs.filter(function (p) { return p.kind === 'decisions' || p.kind === 'openrouter'; });
    var hasRouter = !!router || provs.some(function (p) { return p.kind === 'openrouter'; });
    var decModels = [];
    var seenDec = Object.create(null);
    provs.forEach(function (p) {
      if (p.kind === 'decisions' && p.model && !seenDec[p.model]) {
        seenDec[p.model] = true;
        decModels.push({ id: p.model, provider: p.id, note: 'decisions (' + (p.name || p.id) + ')' });
      }
    });
    var zdrNote = function (r) { return (r.tags || []).indexOf('zdr') >= 0 ? 'ZDR' : ''; };
    var stt = function (r) { return (r.tags || []).indexOf('transcription') >= 0; };
    var sold = rows.filter(function (r) { return r.enabled; }).map(function (r) { return { id: r.id, name: r.name, provider: r.provider, note: zdrNote(r), stt: stt(r) }; });
    // a model the catalog holds but does not sell is listed too, marked,
    // so the search never says a model is not there when it is; saving
    // one is refused until it is switched on
    var unsold = rows.filter(function (r) { return !r.enabled; }).map(function (r) { return { id: r.id, name: r.name, provider: r.provider, note: (zdrNote(r) ? 'ZDR, ' : '') + 'not for sale: switch it on in the catalog below', stt: stt(r) }; });
    var tiers = Object.assign({}, mySuggested.tiers || {}, sgDraft.tiers);
    var feats = Object.assign({}, mySuggested.features || {}, sgDraft.features);
    var curDp = sgDraft.decision_provider !== undefined ? sgDraft.decision_provider : (decProv || '');
    var out = '<div class="card"><h2>Your customers\' AI</h2>' +
      '<p class="muted">Every paying customer\'s apps use these unless the customer picks a model of their own for a feature. A change reaches each customer ship within five minutes. Revision ' +
      esc(mySuggested.rev || 0) + '.</p>' +
      '<p class="muted">Every feature below reads your customers\' own messages, mail or notes. A feature on a tier whose model keeps data sends that content to the model\'s provider; the ZDR and private tiers are for them.</p>' +
      '<h3>Tiers</h3><div class="inline">';
    TIERS.forEach(function (t) {
      var cur = tiers[t[0]] || '';
      // the decision tier names a model for the decisions route, which no
      // chat catalog sells: decisions providers' models, Jev, then what is sold
      // the transcription tier offers the speech to text models and no
      // other tier offers them
      var speech = t[0] === 'transcription';
      var fits = function (m) { return !!m.stt === speech; };
      var chats = sold.filter(function (m) { return m.id !== 'typesafe/jev-1.13' && !seenDec[m.id] && !m.stt; });
      var decList = decModels.slice();
      if (hasRouter && !seenDec['typesafe/jev-1.13']) decList.push({ id: 'typesafe/jev-1.13', note: 'decisions' });
      var models = t[0] !== 'decision' ? sold.concat(unsold).filter(fits) : decList.concat(chats);
      var decHolder = decModels.length ? decModels[0].id : hasRouter ? 'typesafe/jev-1.13' : decProvs.length ? 'search, or type a decision model id' : 'a chat model the catalog sells';
      var field = modelBox('tier-' + t[0], 'data-tier="' + t[0] + '"', cur, models,
        t[0] !== 'decision' ? 'search, or type a model id' : decHolder);
      out += '<div class="field wide"><label for="tier-' + t[0] + '">' + esc(t[1]) + '</label>' + field + '</div>';
      if (t[0] === 'decision' && decProvs.length) {
        var autoP = autoDecisionProvider(provs, cur, leaseProv);
        var autoLabel = autoP ? 'auto (' + (autoP.name || autoP.id) + ')' : 'auto';
        out += '<div class="field"><label for="tier-decision-provider">Decision provider</label>' +
          '<select id="tier-decision-provider" data-decision-provider="1"><option value=""' + (!curDp ? ' selected' : '') + '>' + esc(autoLabel) + '</option>' +
          decProvs.map(function (p) {
            return '<option value="' + esc(p.id) + '"' + (p.id === curDp ? ' selected' : '') + '>' +
              esc((p.name || p.id) + ' (' + p.kind + ')') + '</option>';
          }).join('') + '</select></div>';
      }
    });
    out += '</div><h3>Features</h3><div class="inline">';
    var feList = FEATURES.slice();
    Object.keys(feats).forEach(function (k) {
      if (!feList.some(function (f) { return f[0] === k; })) feList.push([k, k]);
    });
    feList.forEach(function (f) {
      var cur = feats[f[0]] || '';
      out += '<div class="field"><label for="feat-' + esc(f[0]) + '">' + esc(f[1]) + '</label>' +
        '<select id="feat-' + esc(f[0]) + '" data-feature="' + esc(f[0]) + '"><option value="">none</option>' +
        TIERS.filter(function (t) { return ZDR_ONLY.indexOf(f[0]) < 0 || t[0] === 'zdr'; }).map(function (t) {
          return '<option value="' + t[0] + '"' + (t[0] === cur ? ' selected' : '') + '>' + esc(t[0]) + '</option>';
        }).join('') + '</select></div>';
    });
    return out + '</div><p><button data-save-suggested="1">Save</button></p></div>';
  }
  // +braveCard: the vendor's Brave key, never shown, and the searches
  // each customer ship made through it, by month
  function braveCard(b) {
    b = b || {};
    var counts = b.searches || {};
    var rows = Object.keys(counts).map(function (ship) {
      var months = counts[ship] || {};
      var line = Object.keys(months).sort().reverse().map(function (mo) { return esc(mo) + ': ' + esc(months[mo]); }).join(', ');
      return '<tr>' + cell('Ship', '<code>' + esc(ship) + '</code>') + cell('Searches', line) + '</tr>';
    }).join('');
    // cost is microdollars a search; the field reads Brave's own terms,
    // dollars per thousand searches
    var per1k = (Number(b.cost == null ? 5000 : b.cost) / 1000).toFixed(2);
    return '<div class="card"><h2>Brave search</h2>' +
      '<p class="muted">Your customers\' apps search through you: Talon\'s web search and Orrery\'s place lookups. The key stays on this ship. Each search needs credit and is charged to the account that made it at Brave\'s price times your markup; your own searches are free.</p>' +
      '<div class="inline"><div class="field"><label for="brave-key">Brave API key</label>' +
      '<input id="brave-key" type="password" placeholder="' + (b.key_set ? 'a key is set; blank keeps it' : 'no key set') + '"></div>' +
      '<div class="field"><label>&nbsp;</label><button data-save-brave="1">Save key</button>' +
      (b.key_set ? ' <button class="danger" data-clear-brave="1">Remove key</button>' : '') + '</div>' +
      '<div class="field"><label for="brave-cost">Brave\'s price, dollars per 1,000 searches</label>' +
      '<input id="brave-cost" inputmode="decimal" value="' + esc(per1k) + '"></div>' +
      '<div class="field"><label>&nbsp;</label><button data-save-brave-cost="1">Save price</button></div></div>' +
      (rows ? thead(['Ship', 'Searches']) + rows + '</tbody></table>' : '<p class="muted">No searches yet.</p>') + '</div>';
  }
  function catalog(rows, filter, provs, decProv, leaseProv) {
    var plist = provs !== undefined ? provs : myProvs;
    var dp = decProv !== undefined ? decProv : myDecProv;
    var lp = leaseProv !== undefined ? leaseProv : myLeaseProv;
    var hasDec = (plist || []).some(function (p) { return p.kind === 'decisions' || p.kind === 'openrouter'; });
    // the filter is the model search's: fuzzy, best first
    var kept = rankModels(filter, rows);
    var out = '<h1>Catalog</h1>';
    if (!rows.length && !hasDec) return out + '<p class="muted">Nothing in the catalog. Import from a provider first.</p>';
    out += suggestedCard(rows, myRouter, plist, dp, lp);
    out += braveCard(myBrave);
    if (!rows.length) return out + '<div class="card"><h2>Models</h2><p class="muted">Nothing in the catalog. Import from a chat provider to list chat models here.</p></div>';
    // the filter sits on its own table: above the two cards, what it found
    // was two screens down, and typing seemed to do nothing
    out += '<div class="card"><h2>Models</h2><div class="inline">' +
      '<div class="field"><label for="cat-filter">Filter</label>' +
      '<input id="cat-filter" type="search" value="' + esc(filter || '') + '" placeholder="search: opus 5, gpt mini, kimi" autocomplete="off" spellcheck="false"></div>' +
      '<div class="field"><button data-save-catalog="1">Save catalog</button>' +
      '<span class="muted"> ' + kept.length + ' of ' + rows.length + ' rows</span></div></div>' +
      thead(['Id', 'Provider',
      { name: 'In $/M', num: true }, { name: 'Out $/M', num: true },
      { name: 'Cost in', num: true }, { name: 'Cost out', num: true },
      { name: 'Margin', num: true }, 'On', 'Tags']);
    kept.forEach(function (r) {
      out += '<tr>' +
        cell('Id', '<code>' + esc(r.id) + '</code>') +
        cell('Provider', esc(r.provider)) +
        cell('In', '<input class="price" aria-label="' + esc(r.id) + ' input price, dollars per million tokens" data-row="' + esc(r.id) + '" data-field="in" value="' + esc(dollars(r.in, 4)) + '">', 'num') +
        cell('Out', '<input class="price" aria-label="' + esc(r.id) + ' output price, dollars per million tokens" data-row="' + esc(r.id) + '" data-field="out" value="' + esc(dollars(r.out, 4)) + '">', 'num') +
        cell('Cost in', esc(dollars(r.cost_in, 4)), 'num') +
        cell('Cost out', esc(dollars(r.cost_out, 4)), 'num') +
        cell('Margin', esc(margin(r)), 'num') +
        cell('On', '<input type="checkbox" aria-label="sell ' + esc(r.id) + '" data-row="' + esc(r.id) + '" data-field="enabled"' + (r.enabled ? ' checked' : '') + '>') +
        cell('Tags', '<input class="tags" aria-label="' + esc(r.id) + ' tags" data-row="' + esc(r.id) + '" data-field="tags" value="' + esc((r.tags || []).join(', ')) + '">') +
        '</tr>';
    });
    return out + '</tbody></table></div>';
  }

  function accounts(rows, search) {
    var f = String(search || '').toLowerCase();
    var kept = rows.filter(function (a) { return !f || String(a.ship).toLowerCase().indexOf(f) >= 0; });
    // an account opens when its ship says hello over ames, which it does
    // when it names this ship its vendor; the owner opens none
    var open_form = '<div class="card"><h2>Open an account</h2>' +
      '<div class="inline"><div class="field"><label for="acct-open">Ship</label>' +
      '<input id="acct-open" value="" placeholder="~feb"></div>' +
      '<div class="field"><label>&nbsp;</label><button data-open="1">Open</button></div></div></div>';
    var out = '<h1>Accounts</h1><div class="card">' +
      '<div class="field"><label for="acct-search">Search</label>' +
      '<input id="acct-search" type="search" value="' + esc(search || '') + '" placeholder="a ship"></div></div>';
    if (!kept.length) return out + open_form + '<p class="muted">' + (rows.length ? 'No account matches.' : 'No accounts yet. One opens when a ship names this one its vendor.') + '</p>';
    out += '<div class="card">' + thead(['Ship', { name: 'Balance', num: true }, { name: 'Keys', num: true }, 'Lease', 'Last seen', 'State']);
    kept.forEach(function (a) {
      var ls = a.lease_state || 'none';
      var lcls = ls === 'disabled' || ls === 'stale' ? 'neg' : (ls === 'active' ? 'pos' : 'muted');
      out += '<tr' + (a.closed ? ' class="closed"' : '') + '>' +
        cell('Ship', '<a href="#accounts/' + esc(a.ship) + '">' + esc(a.ship) + '</a>') +
        cell('Balance', signed(a.balance), 'num') +
        cell('Keys', esc(a.keys), 'num') +
        cell('Lease', '<span class="' + lcls + '">' + esc(ls) + '</span>') +
        cell('Seen', fmtTime(a.seen)) +
        cell('State', a.closed ? 'closed' : 'open') +
        '</tr>';
    });
    return out + '</tbody></table></div>' + open_form;
  }

  // d is null when the ship has no account yet: the view still draws,
  // and says the ship has to name this one its vendor first
  function account(ship, d, minted) {
    var fresh = !d;
    var a = (d && d.account) || { ship: ship, balance: 0, closed: false };
    var keys = (d && d.keys) || [];
    var rows = (d && d.ledger) || [];
    var out = '<h1>' + esc(ship) + '</h1>' +
      '<p><a href="#accounts">All accounts</a></p>' +
      '<div class="card"><h2>Balance</h2><p style="font-size:1.6rem;margin:.2rem 0">' + signed(a.balance) + '</p>' +
      '<p class="muted">' + (fresh ? 'No account yet. It opens when this ship names yours its vendor, which says hello over ames.'
        : 'Opened ' + fmtTime(a.made) + (a.closed ? ' &middot; closed' : '')) + '</p>' +
      // one Stripe Customer per ship, whether or not it ever subscribed
      (a.stripe_customer
        ? '<p class="muted">Stripe customer <code>' + esc(a.stripe_customer) + '</code></p>' : '') +
      '<div class="inline">' +
      '<div class="field"><label for="c-amount">Credit, dollars</label><input id="c-amount" value=""></div>' +
      '<div class="field"><label for="c-note">Note</label><input id="c-note" value=""></div>' +
      '<div class="field"><label>&nbsp;</label><button data-credit="1">Credit</button></div>' +
      '<div class="field"><label for="r-amount">Refund, dollars</label><input id="r-amount" value=""></div>' +
      '<div class="field"><label for="r-note">Note</label><input id="r-note" value=""></div>' +
      '<div class="field"><label>&nbsp;</label><button data-refund="1">Refund</button></div>' +
      '</div>' +
      (a.closed ? '' : '<button class="danger" data-close="1">Close account</button>') +
      '</div>';
    // the owner's own read, so the Stripe ids are here; the customer's
    // view of the same account never carries them
    var sub = (d && d.subscription) || {};
    if (sub.active) {
      out += '<div class="card"><h2>Subscription</h2><p>Plan <code>' +
        esc((d && d.plan) || '') + '</code>' +
        (sub.renews ? ', renews ' + fmtTime(sub.renews).slice(0, 10) : '') + '</p>' +
        '<p class="muted">Stripe <code>' + esc(sub.id || '') + '</code></p>' +
        '<button class="danger" data-clear-sub="1">Clear</button></div>';
    }
    out += '<div class="card"><h2>Keys</h2>';
    if (minted) {
      out += '<div class="secret"><p>Copy this now. The ship keeps only a salted hash of it.</p>' +
        '<code>' + esc(minted.secret) + '</code>' +
        '<p><button data-dismiss="1">Done</button></p></div>';
    }
    if (!keys.length) out += '<p class="muted">No keys.</p>';
    else {
      out += thead(['Id', 'Name', 'Made', 'Last used', '']);
      keys.forEach(function (k) {
        out += '<tr>' +
          cell('Id', '<code>' + esc(k.id) + '</code>') +
          cell('Name', esc(k.name)) +
          cell('Made', fmtTime(k.made)) +
          cell('Used', fmtTime(k.used)) +
          cell('', '<button class="danger" data-revoke="' + esc(k.id) + '" data-name="' + esc(k.name) + '">Revoke</button>') +
          '</tr>';
      });
      out += '</tbody></table>';
    }
    if (!a.closed) {
      out += '<div class="inline"><div class="field"><label for="k-name">New key name</label>' +
        '<input id="k-name" value=""></div>' +
        '<div class="field"><label>&nbsp;</label><button data-mint="1">Mint a key</button></div></div>';
    }
    out += '</div>';
    out += leaseCard(d);
    // the same renderer the customer reads, so the owner sees each
    // checkout's rail and where it got to
    out += checkoutRows(d && d.checkouts);
    out += '<div class="card"><h2>Ledger</h2>';
    if (!rows.length) out += '<p class="muted">Nothing yet.</p>';
    else {
      var tok = rows.some(hasTokens);
      out += thead(['At', 'Kind', { name: 'Amount', num: true }, 'Model'].concat(tok ? [{ name: 'Tokens', num: true }] : [], ['Ref']));
      rows.forEach(function (r) {
        out += '<tr>' +
          cell('At', fmtTime(r.at)) +
          cell('Kind', esc(r.kind)) +
          cell('Amount', esc(dollars(r.amount)), 'num') +
          cell('Model', esc(r.model)) +
          (tok ? cell('Tokens', tokenCell(r), 'num') : '') +
          cell('Ref', '<code>' + esc(r.ref) + '</code>') +
          '</tr>';
      });
      out += '</tbody></table>';
    }
    return out + '</div>';
  }

  // the owner's half of a lease: the hash and the figures, never the
  // key. The key lives on the vendor and in that ship's own view.
  // the live read of a lease's key from the provider, kept per ship
  // until the next read; drawn beside the ship's own figures
  var liveLease = {};
  function ageWord(iso) {
    if (!iso) return '';
    var ms = Date.now() - Date.parse(iso);
    if (isNaN(ms)) return '';
    var m = Math.round(ms / 60000);
    return m < 1 ? 'just now' : (m < 60 ? m + ' min ago' : Math.round(m / 60) + ' h ago');
  }
  function leaseCard(d) {
    var l = d && d.lease;
    var err = (d && d.lease_error) || '';
    var out = '<div class="card"><h2>Lease</h2>';
    if (err) out += '<p class="neg">' + esc(err) + '</p>';
    if (!l) return out + '<p class="muted">No lease.</p></div>';
    var pct = (d && d.markup_pct) || 130;
    var stale = l.checked && (Date.now() - Date.parse(l.checked)) > 20 * 60000;
    var state = l.disabled ? '<span class="neg">disabled</span>' : (stale ? '<span class="neg">stale</span>' : '<span class="pos">active</span>');
    var left = Math.max(0, (l.limit || 0) - (l.usage_seen || 0));
    out += '<p>' + state + ' &middot; key <code>' + esc(l.hash) + '</code> on <code>' + esc(l.provider) + '</code>' +
      ' &middot; made ' + fmtTime(l.made) + '</p>';
    // cell() carries each column's name, which a phone shows in place of
    // the header row it hides
    var money = function (what, prov) {
      return '<tr>' + cell('', esc(what)) + cell('Provider', '$' + esc(dollars(prov)), 'num') +
        cell('Customer', '$' + esc(dollars(Math.ceil((prov || 0) * pct / 100))), 'num') + '</tr>';
    };
    out += thead(['', { name: 'Provider dollars', num: true }, { name: 'Customer dollars', num: true }]) +
      money('Spent, as billed', l.usage_seen) + money('Cap', l.limit) + money('Left under the cap', left) +
      '</tbody></table>';
    out += '<p class="muted">Last reconciled ' + fmtTime(l.checked) + (l.checked ? ' (' + esc(ageWord(l.checked)) + ')' : '') +
      '. The tick reads the key every ten minutes; the cap follows the balance at ' + esc(String(pct)) + ' percent.</p>';
    var lv = liveLease[d.ship];
    if (lv && lv.error) out += '<p class="neg">' + esc(lv.error) + '</p>';
    else if (lv) {
      var o = lv.openrouter || {};
      var drift = lv.unbilled || 0;
      var line = function (what, html) { return '<tr>' + cell('', esc(what)) + cell(what, html, 'num') + '</tr>'; };
      out += '<h3>From the provider, read ' + esc(ageWord(lv.at)) + '</h3>' +
        '<table class="pairs"><tbody>' +
        line('Usage now', '$' + esc(dollars(o.usage))) +
        line('Today / this week / this month', '$' + esc(dollars(o.usage_daily)) + ' / $' + esc(dollars(o.usage_weekly)) + ' / $' + esc(dollars(o.usage_monthly))) +
        line('Cap on the key', '$' + esc(dollars(o.limit))) +
        line('Provider says remaining', o.limit_remaining == null ? '<span class="muted">no cap</span>' : '$' + esc(dollars(o.limit_remaining))) +
        line('Disabled at the provider', o.disabled ? '<span class="neg">yes</span>' : 'no') +
        line('Not yet billed', drift > 0 ? '<span class="neg">$' + esc(dollars(drift)) + ' (bills $' + esc(dollars(Math.ceil(drift * pct / 100))) + ' at the next reconcile)</span>' : '$0.00') +
        line('Key made / last changed', fmtTime(o.created_at) + ' / ' + fmtTime(o.updated_at)) +
        '</tbody></table>';
    }
    var debits = ((d && d.ledger) || []).filter(function (r) { return r.kind === 'debit' && r.mode === 'lease'; });
    if (debits.length) {
      out += '<h3>Lease charges, newest first</h3>' + thead(['When', { name: 'Charged', num: true }, { name: 'Provider cost', num: true }, 'Ref']);
      debits.slice(0, 20).forEach(function (r) {
        out += '<tr>' + cell('When', fmtTime(r.at)) + cell('Charged', '$' + esc(dollars(r.amount)), 'num') +
          cell('Cost', '$' + esc(dollars(r.cost)), 'num') + cell('Ref', '<code>' + esc(r.ref) + '</code>') + '</tr>';
      });
      out += '</tbody></table>';
    }
    return out + '<p><button data-lease-live="1">Read from the provider now</button> ' +
      '<button data-reconcile="1">Reconcile now</button> ' +
      '<button class="danger" data-drop-lease="1">Drop lease</button></p></div>';
  }

  // ---- payments, the vendor's half ----
  var STRIPE_DEFAULT = 'https://api.stripe.com';
  function planRows(plans, withStripe) {
    var out = thead(['Id', 'Name', 'Kind', { name: 'Price', num: true },
      { name: 'Credit', num: true }, 'Interval', 'Stripe price', '']);
    plans.forEach(function (p) {
      var sp = p.stripe_price
        ? '<code>' + esc(p.stripe_price) + '</code>'
        : (p.kind === 'subscription' && withStripe
          ? '<button data-plan-stripe="' + esc(p.id) + '">Create on Stripe</button>'
          : '<span class="muted">not needed</span>');
      out += '<tr>' +
        cell('Id', '<code>' + esc(p.id) + '</code>') +
        cell('Name', esc(p.name)) +
        cell('Kind', esc(p.kind)) +
        cell('Price', esc(dollars(p.price)), 'num') +
        cell('Credit', esc(dollars(p.credit)), 'num') +
        cell('Interval', esc(p.interval || '')) +
        cell('Stripe', sp) +
        cell('', '<button data-plan-edit="' + esc(p.id) + '">Edit</button>' +
          '<button class="danger" data-plan-drop="' + esc(p.id) + '">Delete</button>') +
        '</tr>';
    });
    return out + '</tbody></table>';
  }
  function planForm(p) {
    var open = p || { id: '', name: '', kind: 'topup', price: 0, credit: 0, interval: 'month' };
    var sub = open.kind === 'subscription';
    return '<div class="card" id="plan-form"><h2>' +
      (p ? 'Edit ' + esc(p.id) : 'Add a plan') + '</h2><div class="inline">' +
      '<div class="field"><label for="pl-id">Id</label><input id="pl-id" value="' + esc(open.id) + '"' + (p ? ' readonly' : '') + '></div>' +
      '<div class="field"><label for="pl-name">Name</label><input id="pl-name" value="' + esc(open.name) + '"></div>' +
      '<div class="field"><label>Kind</label>' +
      '<label><input type="radio" name="plan-kind" value="topup"' + (sub ? '' : ' checked') + '> top-up</label> ' +
      '<label><input type="radio" name="plan-kind" value="subscription"' + (sub ? ' checked' : '') + '> subscription</label></div>' +
      '<div class="field"><label for="pl-price">Price, dollars</label><input id="pl-price" value="' + esc(dollars(open.price)) + '"></div>' +
      '<div class="field"><label for="pl-credit">Credit, dollars</label><input id="pl-credit" value="' + esc(dollars(open.credit)) + '"></div>' +
      '<div class="field"><label for="pl-interval">Interval</label>' +
      '<select id="pl-interval"><option value="month"' + (open.interval === 'year' ? '' : ' selected') + '>month</option>' +
      '<option value="year"' + (open.interval === 'year' ? ' selected' : '') + '>year</option></select></div>' +
      '</div><button data-plan-save="' + esc(open.id) + '">' + (p ? 'Save' : 'Add') + '</button>' +
      (p ? '<button data-plan-cancel="1">Cancel</button>' : '') + '</div>';
  }
  // which provider's provisioning key mints leases. Only an OpenRouter
  // provider can: no other kind has a per-customer capped key.
  function leaseSetting(s, provs) {
    var rows = (provs || []).filter(function (p) { return p.kind === 'openrouter'; });
    var out = '<div class="card"><h2>Leases</h2>' +
      '<p class="muted">A lease is a real provider key capped at the customer\'s balance, so a client calls the provider directly. Pick the OpenRouter provider whose provisioning key mints them, and every paying customer is given one within ten minutes; none means this vendor offers no leases and customers go through the proxy.</p>';
    if (!rows.length) {
      return out + '<p class="muted">No OpenRouter provider yet. Add one with a provisioning key under Providers.</p></div>';
    }
    out += '<div class="inline"><div class="field"><label for="ls-prov">Lease provider</label>' +
      '<select id="ls-prov"><option value=""' + (s.lease_provider ? '' : ' selected') + '>none</option>';
    rows.forEach(function (p) {
      out += '<option value="' + esc(p.id) + '"' +
        (s.lease_provider === p.id ? ' selected' : '') + '>' + esc(p.name || p.id) + '</option>';
    });
    return out + '</select></div><div class="field"><label>&nbsp;</label>' +
      '<button data-save-lease="1">Save</button></div></div></div>';
  }
  function payments(st, plans, log, editing, provs, refunds, me, reins) {
    var s = st || {};
    var pub = s.public_url || '';
    var hook = (pub || 'your public URL') + '/apps/armillary/hooks/stripe';
    var out = '<h1>Payments</h1><div class="card"><h2>Stripe</h2>' +
      '<p class="muted">The key and the signing secret are shown masked. Leave a field blank to keep what is stored.</p>' +
      '<div class="inline">' +
      '<div class="field"><label for="st-key">Secret key</label>' +
      '<input id="st-key" type="password" placeholder="rk_live_..."></div>' +
      '<div class="field"><label for="st-hook">Webhook signing secret</label>' +
      '<input id="st-hook" type="password" placeholder="leave blank to keep">' +
      '<span class="muted">Live mode will not save without it.</span></div>' +
      '<div class="field"><label for="st-pub">Public URL</label>' +
      '<input id="st-pub" value="' + esc(pub) + '" placeholder="https://your.ship"></div>' +
      '<div class="field"><label>Mode</label>' +
      '<label><input type="radio" name="st-mode" value="stub"' + (s.mode === 'live' ? '' : ' checked') + '> stub</label> ' +
      '<label><input type="radio" name="st-mode" value="live"' + (s.mode === 'live' ? ' checked' : '') + '> live</label></div>' +
      '</div>' +
      '<p>Key <code>' + esc(s.stripe_key || 'not set') + '</code>, ' +
      'signing secret <code>' + esc(s.stripe_webhook_secret || 'not set') + '</code></p>' +
      (s.stripe_url && s.stripe_url !== STRIPE_DEFAULT
        ? '<p class="muted">API base <code>' + esc(s.stripe_url) + '</code>, not Stripe itself.</p>' : '') +
      '<p class="muted">Paste this into Stripe as the endpoint: <code>' + esc(hook) + '</code></p>' +
      '<button data-save-stripe="1">Save</button></div>';
    var bhook = (pub || 'your public URL') + '/apps/armillary/hooks/btcpay';
    out += '<div class="card"><h2>BTCPay Server</h2>' +
      '<p class="muted">One invoice offers on chain and Lightning. The api key and the webhook secret are shown masked. Leave a field blank to keep what is stored.</p>' +
      '<div class="inline">' +
      '<div class="field"><label for="bt-url">Instance URL</label>' +
      '<input id="bt-url" value="' + esc(s.btcpay_url || '') + '" placeholder="https://btcpay.example.com"></div>' +
      '<div class="field"><label for="bt-store">Store id</label>' +
      '<input id="bt-store" value="' + esc(s.btcpay_store || '') + '"></div>' +
      '<div class="field"><label for="bt-key">API key</label>' +
      '<input id="bt-key" type="password" placeholder="leave blank to keep"></div>' +
      '<div class="field"><label for="bt-hook">Webhook secret</label>' +
      '<input id="bt-hook" type="password" placeholder="leave blank to keep"></div>' +
      '</div>' +
      '<p>Key <code>' + esc(s.btcpay_key || 'not set') + '</code>, ' +
      'webhook secret <code>' + esc(s.btcpay_webhook_secret || 'not set') + '</code></p>' +
      '<p class="muted">Add a webhook on the store pointing at <code>' + esc(bhook) + '</code> ' +
      'with the events InvoiceSettled, InvoiceProcessing, InvoiceExpired and InvoiceInvalid.</p>' +
      '<p class="muted">Subscriptions are card only. A bitcoin customer tops up.</p>' +
      '<button data-save-btcpay="1">Save</button></div>';
    out += '<div class="card"><h2>Plans</h2>' +
      (plans.length ? planRows(plans, !!s.stripe_key) : '<p class="muted">No plans yet.</p>') +
      '</div>';
    var cur = editing ? (plans.filter(function (p) { return p.id === editing; })[0] || null) : null;
    out += planForm(cur);
    out += leaseSetting(s, provs);
    out += ownUse(s, me, reins, provs);
    out += refundsCard(refunds || []);
    out += ringCard('Recent Stripe outcomes', 'stripe.', log);
    out += ringCard('Recent BTCPay outcomes', 'btcpay.', log);
    return out;
  }
  // whether this ship pays for its own use when it is its own customer
  // .me is this ship's account read: who it buys from and who it is.
  // Running your own inference takes the three lines below, each said
  // done or not, and one button sets the vendor and mints a fresh key.
  function ownUse(s, me, reins, provs) {
    me = me || {};
    reins = reins || myReins;
    var self = me.self || '';
    var mine = !!self && me.vendor === self;
    var hasReins = (provs || []).some(function (p) { return p.kind === 'reins'; });
    var hasModels = !!((reins && reins.models) || []).length;
    var step = function (ok, text) { return '<li>' + (ok ? '<span class="pos">done</span> ' : '<span class="muted">to do</span> ') + text + '</li>'; };
    return '<div class="card"><h2>Your own use</h2>' +
      '<p class="muted">For running your own inference: with this ship as its own vendor, calls on its own keys need no balance and are not charged, and its own searches neither. Leave it off to test the payment rails on yourself.</p>' +
      '<ul class="steps">' +
      step(mine, 'This ship is its own vendor' + (mine || !self ? '' : ' <button data-use-this-ship="' + esc(self) + '">Use this ship</button>')) +
      step(!!s.public_url, 'A public URL your phone can reach (Stripe card above)') +
      step(!!s.own_free, 'My own ship is not charged') +
      '</ul>' +
      (reins && reins.available && !hasReins
        ? '<p class="muted">Reins is installed on this ship (' + esc(reinsSummary(reins)) + ').' +
          (hasModels ? ' <button data-use-reins="1">Use Reins models</button>' : '') + '</p>'
        : '') +
      '<div class="inline"><div class="field"><label><input id="own-free" type="checkbox"' + (s.own_free ? ' checked' : '') + '> My own ship is not charged</label></div>' +
      '<div class="field"><button data-save-own="1">Save</button></div></div></div>';
  }
  // bitcoin payments that landed on accounts being deleted: the owner
  // refunds each from BTCPay and says so here
  function refundsCard(rows) {
    if (!rows.length) return '';
    var out = '<div class="card"><h2>Refunds due</h2>' +
      '<p class="muted">A payment that landed on an account as it was deleted. Refund it from the invoice on BTCPay Server, then mark it done.</p>' +
      thead(['Invoice', { name: 'Amount', num: true }, 'When', '']);
    rows.forEach(function (r) {
      out += '<tr>' + cell('Invoice', '<code>' + esc(r.id) + '</code>') + cell('Amount', '$' + esc(dollars(r.amount)), 'num') +
        cell('When', fmtTime(r.at)) + cell('', '<button data-refund-done="' + esc(r.id) + '">Done</button>') + '</tr>';
    });
    return out + '</tbody></table></div>';
  }
  // the last ten ring rows whose op starts with one rail's name
  function ringCard(title, prefix, log) {
    var rows = (log || []).filter(function (r) {
      return String(r.op || '').indexOf(prefix) === 0;
    }).slice(0, 10);
    var out = '<div class="card"><h2>' + esc(title) + '</h2>';
    if (!rows.length) return out + '<p class="muted">Nothing yet.</p></div>';
    out += thead(['At', 'What', 'Ok', 'Why']);
    rows.forEach(function (r) {
      out += '<tr>' +
        cell('At', fmtTime(r.at)) +
        cell('What', esc(r.op)) +
        cell('Ok', r.ok ? 'yes' : 'no') +
        cell('Why', esc(r.why || '')) +
        '</tr>';
    });
    return out + '</tbody></table></div>';
  }

  // ---- the report ----
  // one window of the ledger, in dollars. No charts: a table of eleven
  // numbers reads faster than any picture of them.
  // ==  the Data view (version 25): use by day as charts, by model, and
  // what it comes to. A customer sees its own, from the ninety days its
  // vendor puts in its view; a provider sees every account, its leases
  // and what its OpenRouter account has left.
  //
  // +bars: a series of days as bars scaled to the largest day, each
  // titled with its day and value, first and last day under it
  function bars(series, key, fmt, label) {
    var vals = (series || []).map(function (d) { return Number(d[key] || 0); });
    var max = Math.max.apply(null, vals.concat([0]));
    var n = vals.length || 1, W = 600, H = 120, gap = n > 60 ? 1 : 2, bw = (W - gap * (n - 1)) / n;
    var out = '<figure class="chart"><figcaption>' + esc(label) +
      ' <span class="muted">' + (max ? 'most in a day ' + esc(fmt(max)) : 'nothing yet') + '</span></figcaption>' +
      '<svg viewBox="0 0 ' + W + ' ' + H + '" preserveAspectRatio="none" role="img" aria-label="' + esc(label) + '">';
    vals.forEach(function (v, i) {
      var h = max ? Math.max(v ? 1.5 : 0, v / max * H) : 0;
      out += '<rect rx="2.5" x="' + (i * (bw + gap)).toFixed(2) + '" y="' + (H - h).toFixed(2) + '" width="' + bw.toFixed(2) +
        '" height="' + h.toFixed(2) + '"><title>' + esc(series[i].day + ': ' + fmt(v)) + '</title></rect>';
    });
    var first = series && series.length ? series[0].day : '', last = series && series.length ? series[series.length - 1].day : '';
    return out + '</svg><div class="chart-days"><span>' + esc(first) + '</span><span>' + esc(last) + '</span></div></figure>';
  }
  function sumOf(series, key, n) {
    return (series || []).slice(-n).reduce(function (a, d) { return a + Number(d[key] || 0); }, 0);
  }
  // +rateOf: the average a day over the .n whole days before today
  // (today is not over), or over fewer when the series is shorter
  function rateOf(series, key, n) {
    var done = (series || []).slice(0, -1).slice(-n);
    return done.length ? sumOf(done, key, n) / done.length : 0;
  }
  function tokens(n) {
    n = Number(n || 0);
    return n >= 1e9 ? (n / 1e9).toFixed(1) + 'B' : n >= 1e6 ? (n / 1e6).toFixed(1) + 'M' : n >= 1e4 ? Math.round(n / 1e3) + 'k' : String(n);
  }
  function stat(n, l) { return '<div><span class="n">' + esc(String(n)) + '</span><span class="l">' + esc(l) + '</span></div>'; }
  function money$(m) { return '$' + dollars(m); }
  // +runway: how long .balance lasts at .rate a day, in words
  function runway(balance, rate) {
    if (balance <= 0) return { n: 'empty', l: 'balance' };
    if (!(rate > 0)) return { n: 'no spend', l: 'lately, so the balance holds' };
    var days = balance / rate;
    if (days > 365) return { n: 'over a year', l: 'the balance lasts at that rate' };
    var when = new Date(Date.now() + days * 86400000).toISOString().slice(0, 10);
    var whole = Math.floor(days);
    return { n: whole < 1 ? 'under a day' : whole + (whole === 1 ? ' day' : ' days'), l: 'the balance lasts at that rate, to ' + when };
  }
  function modelRows(models) {
    if (!models || !models.length) return '<p class="muted">Nothing used yet.</p>';
    var tok = models.some(function (m) { return Number(m['in'] || 0) + Number(m.out || 0) > 0; });
    return thead(['Model', { name: 'Spent', num: true }, { name: 'Requests', num: true }].concat(tok ? [{ name: 'Tokens', num: true }] : [])) +
      models.map(function (m) {
        return '<tr>' + cell('Model', '<code>' + esc(m.model) + '</code>') + cell('Spent', esc(money$(m.spent)), 'num') +
          cell('Requests', esc(m.requests), 'num') + (tok ? cell('Tokens', esc(tokens(Number(m['in'] || 0) + Number(m.out || 0))), 'num') : '') + '</tr>';
      }).join('') + '</tbody></table>';
  }
  var LEASE_NOTE = '<p class="muted">Under a lease your calls go straight to the provider, which reports what was spent every ten minutes but not the tokens or the model; that spend shows as <code>openrouter</code>.</p>';
  var ADVANCED_TABS = [
    ['data', 'Data'],
    ['keys', 'Keys'],
    ['catalog', 'Catalog'],
  ];
  function advancedShell(tab, bodyHtml) {
    var cur = (tab === 'keys' || tab === 'catalog') ? tab : 'data';
    var tabs = ADVANCED_TABS.map(function (t) {
      var on = t[0] === cur;
      return '<a href="#advanced/' + t[0] + '"' + (on ? ' aria-current="page"' : '') + '>' + esc(t[1]) + '</a>';
    }).join('');
    return '<div class="advanced-head"><h1>Advanced</h1>' +
      '<nav class="subnav" aria-label="Advanced sections">' + tabs + '</nav></div>' +
      '<div id="advanced-body" data-advanced-tab="' + cur + '">' + bodyHtml + '</div>';
  }
  function advancedLoading(tab) {
    var msg = tab === 'keys' ? 'Loading keys and inference config...'
      : tab === 'catalog' ? 'Loading vendor catalog...'
      : 'Loading usage data...';
    return '<div class="card"><p class="muted">' + esc(msg) + '</p></div>';
  }
  function advancedError(tab, msg) {
    var what = tab === 'keys' ? 'keys' : tab === 'catalog' ? 'catalog' : 'usage data';
    return '<div class="card"><p class="neg">Could not load ' + esc(what) + ': ' + esc(msg || 'request failed') + '.</p>' +
      '<p><button type="button" data-retry-advanced="' + esc(tab) + '">Retry</button></p></div>';
  }
  // +myData: a customer's own use, from its account view
  function myData(d, status, opts) {
    var out = (opts && opts.embedded) ? '' : '<h1>Data</h1>';
    if (!d || !d.vendor) return out + '<div class="card"><p class="muted">Name a vendor on Account first; your use shows here once you buy from one.</p></div>';
    var u = d.daily;
    if (!u || !u.series) {
      if (status === 'loading') return out + '<div class="card"><p class="muted">Reading daily usage from <code>' + esc(d.vendor) + '</code>...</p></div>';
      if (status === 'unreachable') return out + '<div class="card"><p class="muted">Could not read daily usage from <code>' + esc(d.vendor) + '</code>.</p></div>';
      return out + '<div class="card"><p class="muted">Your vendor\'s Armillary does not send use by day yet. It will once it runs version 25.</p></div>';
    }
    var s = u.series, bal = Number(d.balance || 0);
    var rate = rateOf(s, 'spent', 7) || rateOf(s, 'spent', 30);
    var run = runway(bal, rate);
    var tok = sumOf(s, 'in', s.length) + sumOf(s, 'out', s.length) > 0;
    out += '<div class="card"><h2>The last 30 days</h2><div class="stats">' +
      stat(money$(sumOf(s, 'spent', 30)), 'spent') + stat(sumOf(s, 'requests', 30), 'requests') +
      (tok ? stat(tokens(sumOf(s, 'in', 30) + sumOf(s, 'out', 30)), 'tokens') : '') + stat(money$(sumOf(s, 'credited', 30)), 'credited') + '</div></div>';
    out += '<div class="card"><h2>Ahead</h2>' + usageGauge(d) + '<div class="stats">' +
      stat(money$(bal), 'balance now') + stat(money$(rate), 'a day lately') + stat(money$(rate * 30), 'the next 30 days at that rate') +
      stat(run.n, run.l) + '</div>' +
      '<p class="muted">"Lately" is the average of the last seven whole days, or of the last thirty when the week was idle.</p>';
    var l = d.lease;
    if (l && l.limit !== undefined) {
      out += '<p>Lease: spent $' + esc(dollars(l.usage)) + ' of a $' + esc(dollars(l.limit)) + ' cap' +
        (l.disabled ? ' <span class="neg">(disabled: top up to spend again)</span>' : '') + '.</p>';
    }
    out += '</div><div class="card"><h2>By day, the last ' + esc(u.days) + ' days</h2>' +
      bars(s, 'spent', money$, 'Spent') + bars(s, 'requests', String, 'Requests') +
      (tok ? bars(s.map(function (x) { return { day: x.day, t: Number(x['in'] || 0) + Number(x.out || 0) }; }), 't', tokens, 'Tokens') : '') + '</div>';
    out += '<div class="card"><h2>By model, the last ' + esc(u.days) + ' days</h2>' + modelRows(u.models) + (l && !tok ? LEASE_NOTE : '') + '</div>';
    return out;
  }
  // +vendorData: every account's use, the leases' caps, the day totals
  // with the provider's cost, and what each provider has left
  function vendorData(d, days) {
    d = d || {};
    var pick = [7, 30, 90].map(function (n) {
      return '<button data-data-days="' + n + '"' + (Number(days) === n ? ' class="on"' : '') + '>' + n + ' days</button>';
    }).join(' ');
    var t = d.totals || {}, s = t.series || [];
    var spent = sumOf(s, 'spent', s.length), cost = sumOf(s, 'cost', s.length);
    var rate = rateOf(s, 'spent', 7) || rateOf(s, 'spent', 30), costRate = rateOf(s, 'cost', 7) || rateOf(s, 'cost', 30);
    var out = '<h1>Data</h1><div class="card"><p>' + pick + '</p><div class="stats">' +
      stat(money$(spent), 'charged') + stat(money$(cost), 'cost') + stat(money$(spent - cost), 'margin') +
      stat(sumOf(s, 'requests', s.length), 'requests') +
      (sumOf(s, 'in', s.length) + sumOf(s, 'out', s.length) > 0 ? stat(tokens(sumOf(s, 'in', s.length) + sumOf(s, 'out', s.length)), 'tokens') : '') +
      stat(money$(sumOf(s, 'credited', s.length)), 'credited') + '</div>' +
      '<div class="stats">' + stat(money$(rate), 'charged a day lately') + stat(money$(rate * 30), 'charged the next 30 days') +
      stat(money$(costRate * 30), 'cost the next 30 days') + '</div></div>';
    // what each provider's account has left, against what the leases on
    // it may still spend. OpenRouter's figures are the whole account's,
    // which may pay for keys outside Armillary too, so no "lasts": a
    // rate from Armillary's cost alone said thousands of days.
    var provs = (d.providers || []).filter(function (p) { return p.credits; });
    if (provs.length) {
      var headroom = function (pid) {
        return (d.accounts || []).reduce(function (sum, x) {
          var l = x.lease;
          if (!l || l.provider !== pid || l.disabled || (x.account || {}).closed) return sum;
          return sum + Math.max(0, Number(l.limit || 0) - Number(l.usage_seen || 0));
        }, 0);
      };
      var short = [];
      out += '<div class="card"><h2>Provider credits</h2>' +
        thead(['Provider', { name: 'Bought', num: true }, { name: 'Used', num: true }, { name: 'Left', num: true }, { name: 'Leases may spend', num: true }]) +
        provs.map(function (p) {
          var c = p.credits;
          if (c.error) return '<tr>' + cell('Provider', esc(p.name || p.id)) + '<td colspan="4" class="neg">' + esc(c.error) + '</td></tr>';
          var left = (Number(c.total || 0) - Number(c.used || 0)) * 1000000, may = headroom(p.id);
          if (may > left) short.push((p.name || p.id) + ': the leases may spend ' + money$(may) + ' but the account has ' + money$(left) + ' left');
          return '<tr>' + cell('Provider', esc(p.name || p.id)) + cell('Bought', esc(money$(Number(c.total || 0) * 1000000)), 'num') +
            cell('Used', esc(money$(Number(c.used || 0) * 1000000)), 'num') + cell('Left', '<strong>' + esc(money$(left)) + '</strong>', 'num') +
            cell('Leases may spend', '<span class="' + (may > left ? 'neg' : '') + '">' + esc(money$(may)) + '</span>', 'num') + '</tr>';
        }).join('') + '</tbody></table>' +
        short.map(function (t) { return '<p class="neg">' + esc(t) + '. Top up the provider account, or customers\' calls are refused before their caps stop them.</p>'; }).join('') +
        '<p class="muted">Read live from the provider with its provisioning key. Its figures are the whole provider account\'s, which may also pay for keys outside Armillary. "Leases may spend" is each open lease\'s cap less what it has spent, in the provider\'s dollars.</p></div>';
    }
    out += '<div class="card"><h2>By day</h2>' + bars(s, 'spent', money$, 'Charged') + bars(s, 'cost', money$, 'Cost') +
      bars(s, 'requests', String, 'Requests') + '</div>';
    var accts = (d.accounts || []).slice().sort(function (a, b) {
      return sumOf((b.usage || {}).series, 'spent', 999) - sumOf((a.usage || {}).series, 'spent', 999);
    });
    out += '<div class="card"><h2>Customers</h2>';
    if (!accts.length) out += '<p class="muted">No accounts yet.</p>';
    else {
      var atok = accts.some(function (x) { var us = (x.usage || {}).series || []; return sumOf(us, 'in', us.length) + sumOf(us, 'out', us.length) > 0; });
      out += thead(['Ship', { name: 'Balance', num: true }, { name: 'Spent', num: true }, { name: 'Requests', num: true }]
        .concat(atok ? [{ name: 'Tokens', num: true }] : [], ['Lease cap', 'Lasts', 'Last used'])) +
        accts.map(function (x) {
          var a = x.account || {}, us = (x.usage || {}).series || [], l = x.lease;
          var r = rateOf(us, 'spent', 7) || rateOf(us, 'spent', 30), run = runway(Number(a.balance || 0), r);
          var lastDay = us.slice().reverse().filter(function (dd) { return Number(dd.spent || 0) > 0; })[0];
          var cap = l ? '$' + dollars(l.usage_seen) + ' of $' + dollars(l.limit) + (l.disabled ? ' <span class="neg">off</span>' : '') : '<span class="muted">none</span>';
          return '<tr' + (a.closed ? ' class="closed"' : '') + '>' +
            cell('Ship', '<a href="#accounts/' + esc(a.ship) + '"><code>' + esc(a.ship) + '</code></a>') +
            cell('Balance', esc(money$(a.balance)), 'num') + cell('Spent', esc(money$(sumOf(us, 'spent', us.length))), 'num') +
            cell('Requests', esc(sumOf(us, 'requests', us.length)), 'num') + (atok ? cell('Tokens', esc(tokens(sumOf(us, 'in', us.length) + sumOf(us, 'out', us.length))), 'num') : '') +
            cell('Lease cap', cap) + cell('Lasts', esc(run.n)) + cell('Last used', esc(lastDay ? lastDay.day : 'not in these days')) + '</tr>';
        }).join('') + '</tbody></table>' +
        '<p class="muted">A lease\'s cap and spend are in the provider\'s dollars, before your markup. "Lasts" is the balance at the account\'s spend lately.</p>';
    }
    out += '</div><div class="card"><h2>By model</h2>' + modelRows(t.models) + '</div>';
    return out;
  }
  function report(d, days) {
    var r = d || {};
    var c = r.credits || {};
    var pick = [7, 30, 90].map(function (n) {
      return '<button data-days="' + n + '"' +
        (Number(days) === n ? ' class="on"' : '') + '>' + n + ' days</button>';
    }).join(' ');
    var out = '<h1>Report</h1><div class="card"><p>' + pick + '</p>' +
      '<p class="muted">Accounts that moved money: ' + esc(r.accounts || 0) + '</p></div>';
    out += '<div class="card"><h2>Money</h2>' +
      thead(['What', { name: 'Dollars', num: true }]) +
      money('Credit by card', c.stripe) +
      money('Credit by bitcoin', c.btcpay) +
      money('Credit by the owner', c.owner) +
      money('Credit through the stub', c.stub) +
      (Number(c.other || 0) ? money('Credit by another rail', c.other) : '') +
      money('Refunded', r.refunds) +
      money('Charged', r.charged) +
      money('Cost upstream', r.cost) +
      '<tr>' + cell('What', 'Margin') +
      cell('Dollars', signed(r.margin), 'num') + '</tr>' +
      money('Spent on leases', r.lease_spend) +
      '</tbody></table></div>';
    out += '<div class="card"><h2>Work</h2>' +
      thead(['What', { name: 'Count', num: true }]) +
      count('Proxy requests', r.requests) +
      count('Tokens in', r.tokens_in) +
      count('Tokens out', r.tokens_out) +
      '</tbody></table></div>';
    out += '<div class="card"><h2>Top models</h2>';
    var tops = r.top_models || [];
    if (!tops.length) return out + '<p class="muted">Nothing charged yet.</p></div>';
    out += thead(['Model', { name: 'Charged', num: true },
      { name: 'Cost', num: true }, { name: 'Requests', num: true }]);
    tops.forEach(function (t) {
      out += '<tr>' +
        cell('Model', '<code>' + esc(t.model) + '</code>') +
        cell('Charged', esc(dollars(t.charged)), 'num') +
        cell('Cost', esc(dollars(t.cost)), 'num') +
        cell('Requests', esc(t.requests), 'num') +
        '</tr>';
    });
    return out + '</tbody></table></div>';
  }
  function money(label, micros) {
    return '<tr>' + cell('What', esc(label)) +
      cell('Dollars', esc(dollars(micros)), 'num') + '</tr>';
  }
  function count(label, n) {
    return '<tr>' + cell('What', esc(label)) +
      cell('Count', esc(Number(n || 0)), 'num') + '</tr>';
  }

  // ---- the customer's own views ----
  // the ledger table is the same one the owner reads, so one renderer
  // serves both sides
  // +tokenCell: a charge's tokens, when it has counts. A lease's charge
  // is what the provider says the key spent over ten minutes, with no
  // tokens or model, and printed "0 in, 0 out" as if it were a count.
  // A table none of whose rows has counts shows no Tokens column at all
  // (sneagan: "if the value will always be empty don't even show it").
  function hasTokens(r) { return r.kind === 'debit' && (Number(r['in'] || 0) > 0 || Number(r.out || 0) > 0); }
  function tokenCell(r) { return hasTokens(r) ? esc(r['in'] + ' in, ' + r.out + ' out') : ''; }
  function ledger(rows) {
    if (!rows.length) return '<p class="muted">Nothing yet.</p>';
    var tok = rows.some(hasTokens);
    var out = thead(['At', 'Kind', { name: 'Amount', num: true }, 'Model'].concat(tok ? [{ name: 'Tokens', num: true }] : [], ['Ref']));
    rows.forEach(function (r) {
      var k = String(r.kind || '');
      var kcls = k === 'credit' ? 'kind-credit' : (k === 'refund' ? 'kind-refund' : 'kind-debit');
      var amtPrefix = k === 'credit' ? '+$' : (k === 'debit' ? '-$' : '$');
      var amtCls = k === 'credit' ? 'pos' : '';
      out += '<tr>' +
        cell('At', fmtTime(r.at)) +
        cell('Kind', '<span class="badge ' + kcls + '">' + esc(k) + '</span>') +
        cell('Amount', '<span class="' + amtCls + '">' + amtPrefix + esc(dollars(r.amount)) + '</span>', 'num') +
        cell('Model', r.model ? '<code>' + esc(r.model) + '</code>' : '') +
        (tok ? cell('Tokens', tokenCell(r), 'num') : '') +
        cell('Ref', '<code>' + esc(r.ref) + '</code>') +
        '</tr>';
    });
    return out + '</tbody></table>';
  }
  // a rail as a person names it, rather than as the ship stores it
  function railName(r) {
    if (r === 'stripe') return 'Card';
    if (r === 'btcpay') return 'Bitcoin';
    return r || '';
  }
  // processing is the on-chain wait: the money is seen and not yet
  // confirmed, so the row says why it has not become a credit
  function statusLine(c) {
    var s = c.status || '';
    if (s === 'processing') return 'processing &middot; waiting for confirmations';
    if (c.note && s !== 'cancelled') return esc(s) + ' &middot; ' + esc(c.note);
    return esc(s);
  }
  // .mine: the customer's own rows, which a pending one can cancel; the
  // owner's view of an account shows them without the button
  // a vendor's checkout url, if it is a web address, else ''
  function webUrl(u) { return /^https?:\/\//i.test(String(u || '')) ? String(u) : ''; }
  function checkoutRows(obj, mine) {
    var keys = Object.keys(obj || {});
    if (!keys.length) return '';
    var out = '<div class="card"><h2>Checkouts</h2>' +
      thead(['Order', 'Rail', { name: 'Amount', num: true }, 'Status', '']);
    keys.forEach(function (n) {
      var c = obj[n] || {};
      var open = webUrl(c.url) ? '<a href="' + esc(webUrl(c.url)) + '" target="_blank" rel="noopener">Open</a>' : '';
      var cancel = mine && c.status === 'pending'
        ? ' <button data-cancel-checkout="' + esc(n) + '">Cancel</button>' : '';
      out += '<tr>' +
        cell('Order', '<code>' + esc(n) + '</code>') +
        cell('Rail', esc(railName(c.rail))) +
        cell('Amount', esc(dollars(c.amount)), 'num') +
        cell('Status', statusLine(c)) +
        cell('', open + cancel) +
        '</tr>';
    });
    return out + '</tbody></table></div>';
  }
  // the plans the vendor sells, as buttons. A top-up plan credits what
  // it costs; a subscription says how often it charges.
  function planButtons(plans, dis) {
    if (!plans || !plans.length) return '';
    var d = dis ? ' disabled' : '';
    return '<div class="field wide"><label>Plans</label><div>' +
      plans.map(function (p) {
        var how = p.kind === 'subscription'
          ? ' per ' + esc(p.interval || 'month')
          : ' for $' + esc(dollars(p.credit)) + ' of credit';
        return '<button data-buy="' + esc(p.id) + '"' + d + '>' + esc(p.name) +
          ' &middot; $' + esc(dollars(p.price)) + how + '</button> ';
      }).join('') + '</div></div>';
  }
  function subscriptionLine(d, plans) {
    var sub = (d && d.subscription) || {};
    if (!sub.active) return '';
    var named = (plans || []).filter(function (p) { return p.id === d.plan; })[0];
    var name = named ? named.name : (d.plan || 'a plan');
    var when = sub.renews ? ', renews ' + fmtTime(sub.renews).slice(0, 10) : '';
    return '<p>Subscribed to ' + esc(name) + esc(when) +
      ' <button class="danger" data-cancel-sub="1">Cancel</button></p>';
  }
  // +usage: what the ledger says about spending. The view carries the
  // newest fifty rows, so the month figure is exact while a month holds
  // fewer than fifty charges and a floor after that; the all-time
  // figures come from the balance instead, which the ship keeps whole.
  function usage(rows, now) {
    var t = now || Date.now();
    var month = t - 30 * 86400000;
    var u = { month: 0, charges: 0, tokens: 0, models: [], credited: 0, spent: 0, floor: false };
    var by = Object.create(null);
    (rows || []).forEach(function (r) {
      if (r.kind === 'credit') { u.credited += (r.amount || 0); return; }
      if (r.kind !== 'debit') return;
      u.spent += (r.amount || 0);
      var at = Date.parse(r.at || '') || 0;
      if (at < month) return;
      u.month += (r.amount || 0);
      u.charges += 1;
      u.tokens += (r.in || 0) + (r.out || 0);
      var m = r.model || (r.mode === 'lease' ? 'lease' : 'other');
      by[m] = (by[m] || 0) + (r.amount || 0);
    });
    var list = rows || [];
    var oldestAt = list.length ? (Date.parse(list[list.length - 1].at || '') || 0) : 0;
    u.floor = list.length >= 50 || (list.length >= 20 && oldestAt >= month);
    u.models = Object.keys(by).map(function (m) { return { model: m, amount: by[m] }; })
      .sort(function (a, b) { return b.amount - a.amount; }).slice(0, 5);
    return u;
  }
  // +usageGaugeData: simple remaining-credit gauge matching the backend
  // /api/usage formula so Armillary and Grubbery's Ask Jake agree.
  function usageGaugeData(d, now) {
    d = d || {};
    var u = usage((d && d.ledger) || [], now);
    var bal = Number(d.balance || 0);
    var remaining = bal > 0 ? bal : 0;
    var hasU30 = !!(d.usage_30d && typeof d.usage_30d === 'object' && d.usage_30d.spent !== undefined);
    var hasDaily = !!(d.daily && Array.isArray(d.daily.series) && d.daily.series.length);
    var spent30 = hasU30 ? Number(d.usage_30d.spent || 0)
      : hasDaily ? sumOf(d.daily.series, 'spent', 30)
      : u.month;
    var tokens30 = hasU30 ? Number(d.usage_30d.tokens !== undefined ? d.usage_30d.tokens : ((d.usage_30d['in'] || 0) + (d.usage_30d.out || 0)))
      : hasDaily ? (sumOf(d.daily.series, 'in', 30) + sumOf(d.daily.series, 'out', 30))
      : u.tokens;
    var floor = (hasU30 || hasDaily) ? false : u.floor;
    var credited = u.credited;
    var reference = remaining + spent30;
    var free = !!d.free;
    var closed = !!d.closed;
    var configured = d.vendor === undefined ? true : !!d.vendor;
    var percent = free ? 100
      : (!configured || closed || remaining <= 0) ? 0
      : reference <= 0 ? 100
      : Math.max(1, Math.min(100, Math.round((remaining * 100) / reference)));
    var tone = free ? 'free'
      : !configured ? 'unconfigured'
      : closed ? 'closed'
      : remaining <= 0 ? 'empty'
      : (remaining < 1000000 || percent <= 20) ? 'low'
      : 'ok';
    var statusLabel = free ? 'Free · self-hosted'
      : !configured ? 'Not set up'
      : closed ? 'Closed'
      : remaining <= 0 ? 'Empty'
      : tone === 'low' ? 'Low balance'
      : 'Healthy';
    var l = d.lease;
    var leaseText = '';
    if (l && Number(l.limit || 0) > 0) {
      leaseText = 'Direct lease: $' + dollars(l.usage) + ' spent of $' + dollars(l.limit) + ' cap' +
        (l.disabled ? ' (paused until top-up)' : '');
    }
    return {
      percent: percent,
      remaining: remaining,
      spent30: spent30,
      credited: credited,
      reference: reference,
      tokens30: tokens30,
      floor: floor,
      tone: tone,
      statusLabel: statusLabel,
      leaseText: leaseText,
    };
  }
  function usageGauge(d, now) {
    var g = usageGaugeData(d, now);
    var cls = 'is-' + g.tone;
    var leftText = g.tone === 'free'
      ? 'Unlimited local credits'
      : (g.remaining > 0 ? '$' + dollars(g.remaining) + ' remaining' : 'Balance empty');
    var rightText = '$' + dollars(g.spent30) + (g.floor ? '+' : '') + ' used (30d)' +
      (g.tokens30 ? ' · ' + tokens(g.tokens30) + ' tokens' : '');
    return '<div class="gauge-panel">' +
      '<div class="gauge-head"><span class="gauge-title">Credit gauge</span>' +
      '<span class="gauge-pct">' + esc(g.tone === 'free' ? 'Unlimited' : (g.percent + '% left')) + '</span></div>' +
      '<div class="gauge-track" role="meter" aria-label="Remaining AI credit" aria-valuemin="0" aria-valuemax="100" aria-valuenow="' + g.percent + '">' +
      '<div class="gauge-fill ' + cls + '" style="width:' + g.percent + '%"></div></div>' +
      '<div class="gauge-foot"><span>' + esc(leftText) + '</span><span>' + esc(rightText) + '</span></div>' +
      (g.leaseText ? '<div class="gauge-lease">' + esc(g.leaseText) + '</div>' : '') +
      '</div>';
  }
  function usageCard(d, now) {
    var u = usage((d && d.ledger) || [], now);
    var out = '<div class="card"><h2>Usage</h2><div class="stats">' +
      '<div><span class="n">$' + esc(dollars(u.month)) + (u.floor ? '+' : '') + '</span><span class="l">spent, last 30 days</span></div>' +
      '<div><span class="n">' + u.charges + (u.floor ? '+' : '') + '</span><span class="l">requests</span></div>' +
      (u.tokens ? '<div><span class="n">' + esc(tokens(u.tokens)) + (u.floor ? '+' : '') + '</span><span class="l">tokens</span></div>' : '') +
      '</div>';
    if (u.models.length) {
      var maxAmt = u.models[0].amount || 1;
      out += thead(['Model', 'Share', { name: 'Spent', num: true }]);
      u.models.forEach(function (m) {
        var pct = Math.max(4, Math.round((m.amount / maxAmt) * 100));
        out += '<tr>' +
          cell('Model', '<code>' + esc(m.model) + '</code>') +
          cell('Share', '<div class="model-bar-wrap"><div class="model-bar-track"><div class="model-bar-fill" style="width:' + pct + '%"></div></div></div>') +
          cell('Spent', '$' + esc(dollars(m.amount)), 'num') + '</tr>';
      });
      out += '</tbody></table>';
    } else out += '<p class="muted">No requests in the last 30 days.</p>';
    if (u.floor) out += '<p class="muted">The ledger below shows the newest fifty rows, so these figures are a floor.</p>';
    return out + '</div>';
  }
  // +freshness: how old this ship's copy of the balance is, and how long
  // its last read from the vendor took
  function freshness(d) {
    if (!d || d.stale === undefined || !d.fetched) return 'Not read from the vendor yet. Refresh reads it now.';
    var s = Number(d.stale), age = s < 90 ? s + ' s' : Math.round(s / 60) + ' min';
    var took = d.fetch_ms ? ', in ' + (Number(d.fetch_ms) / 1000).toFixed(1) + ' s' : '';
    var when = s < 5 ? 'Just now' : ('As of ' + esc(age) + ' ago');
    return when + took + '. Your ship rereads it every five minutes; Refresh reads it now.';
  }
  function reinsAccountCard(d, reins, provs, cat) {
    if (!reins || !reins.available) return '';
    var rids = (provs || []).filter(function (p) { return p.kind === 'reins'; }).map(function (p) { return p.id; });
    var enabled = cat
      ? (cat || []).some(function (r) { return r.enabled && rids.indexOf(r.provider) >= 0; })
      : rids.length > 0;
    var usingReins = !!(d && d.free && enabled);
    var hasModels = (reins.models || []).length > 0;
    var sum = reinsSummary(reins);
    if (usingReins) {
      return '<div class="card" id="reins-account-card"><h2>Reins models</h2>' +
        '<p><span class="pos">Active</span> &middot; ' + esc(sum) + '.</p></div>';
    }
    if (!hasModels) {
      return '<div class="card" id="reins-account-card"><h2>Reins on this ship</h2>' +
        '<p class="muted">' + esc(sum) + '.</p></div>';
    }
    return '<div class="card" id="reins-account-card"><h2>Use Reins models</h2>' +
      '<p>Reins is installed on this ship (' + esc(sum) + '). Use your Reins models for this ship\'s own free inference with no API keys or per-token billing.</p>' +
      '<button data-use-reins="1">Use Reins models</button></div>';
  }
  var DEFAULT_VENDOR = '~nisfeb';
  function normalizeShipInput(raw) {
    var s = String(raw === null || raw === undefined ? '' : raw).trim().toLowerCase();
    if (!s) return '';
    return s.charAt(0) === '~' ? s : '~' + s;
  }
  function vendorCard(d, vendor) {
    var defV = (d && d.default_vendor) || DEFAULT_VENDOR;
    var isDef = !!(vendor && (d && d.vendor_is_default !== undefined ? d.vendor_is_default : vendor === defV));
    var badge = !vendor
      ? '<span class="muted">none set</span>'
      : '<code>' + esc(vendor) + '</code> ' + (isDef ? '<span class="badge zdr">default</span>' : '<span class="badge">custom override</span>');
    var rDis = manualBalanceRefreshing ? ' disabled' : '';
    var rLbl = manualBalanceRefreshing ? 'Refreshing…' : 'Refresh';
    return '<div class="card"><h2>Vendor connection</h2><p>' +
      badge +
      (vendor && d && d.stale !== undefined ? ' <span class="muted">read ' + esc(d.stale) + 's ago</span>' : '') +
      '</p><div class="inline">' +
      '<div class="field"><label for="v-ship">Vendor ship <span class="muted">(default ' + esc(defV) + ', leading ~ optional)</span></label>' +
      '<input id="v-ship" value="' + esc(vendor) + '" placeholder="' + esc(defV) + '"></div>' +
      '<div class="field"><label>&nbsp;</label><button data-set-vendor="1">Save</button>' +
      (!isDef ? '<button data-reset-vendor="1">Use default (' + esc(defV) + ')</button>' : '') +
      '<button data-refresh-view="1"' + rDis + '>' + rLbl + '</button></div></div></div>';
  }
  function autoBillingCard(ab, d) {
    if (!d || d.free || !d.vendor) return '';
    var data = ab || {};
    var cfg = data.config || {};
    var tp = cfg.auto_topup || { enabled: false, threshold_micro: 2000000, amount_micro: 10000000, cooldown_minutes: 60 };
    var rp = cfg.replenish || { enabled: false, mode: 'fixed', interval: 'monthly', interval_days: 30, amount_micro: 20000000, pause_when_subscribed: true };
    var cp = cfg.caps || { max_single_micro: 50000000, max_daily_micro: 100000000, max_daily_count: 3, max_monthly_micro: 500000000, max_monthly_count: 20, max_consecutive_failures: 3 };
    var st = data.state || {};
    var dec = data.decision || {};
    var hb = data.host_billing || (d && d.host_billing) || {};
    var linked = !!hb.linked;
    var anyOn = !!(tp.enabled || rp.enabled);
    var hasPending = !!(st.pending_idem);
    var pillCls = (st.paused || hasPending) ? 'is-low' : (!anyOn ? 'is-off' : (linked ? 'is-ok' : 'is-low'));
    var pillText = st.paused ? 'Paused' : (hasPending ? 'Pending' : (!anyOn ? 'Off' : (linked ? 'Active' : 'Saved card required')));
    var out = '<div class="card" id="auto-billing-card">' +
      '<div class="ab-head"><h2>Automated billing &amp; replenishment</h2>' +
      '<span class="status-pill ' + pillCls + '">' + esc(pillText) + '</span></div>';
    if (!linked) {
      out += '<p class="muted">Link a stored card via host billing to enable automatic charges. You can configure your rules and safety caps now.</p>';
    }
    if (st.paused || hasPending) {
      var safeAct = webUrl(st.action_url);
      out += '<div class="ab-alert" role="alert"><p><strong>' + (st.paused ? 'Automated billing is paused:' : 'Pending automated charge:') + '</strong> ' + esc(st.pause_reason || 'verify your balance before resuming') + '</p>' +
        (hasPending ? '<p class="muted">Pending charge key: <code>' + esc(st.pending_idem) + '</code> ($' + esc(dollars(st.pending_amount || 0)) + '). Verify your balance before resuming.</p>' : '') +
        (safeAct ? '<p><a class="btn primary" href="' + esc(safeAct) + '" target="_blank" rel="noopener">Complete card verification</a></p>' : '') +
        '<button type="button" class="primary" data-resume-autobill="1">Resume automated billing</button></div>';
    }
    out += '<div class="ab-section">' +
      '<label class="ab-toggle"><input type="checkbox" id="ab-topup-on"' + (tp.enabled ? ' checked' : '') + '> <strong>Auto top-up on low balance</strong></label>' +
      '<div class="inline">' +
      '<div class="field"><label for="ab-topup-threshold">When balance below ($)</label><input id="ab-topup-threshold" class="price" value="' + esc(dollars(tp.threshold_micro)) + '" inputmode="decimal"></div>' +
      '<div class="field"><label for="ab-topup-amount">Top up amount ($)</label><input id="ab-topup-amount" class="price" value="' + esc(dollars(tp.amount_micro)) + '" inputmode="decimal"></div>' +
      '<div class="field"><label for="ab-topup-cooldown">Cooldown (min, 15+)</label><input id="ab-topup-cooldown" type="number" min="15" max="10080" value="' + esc(tp.cooldown_minutes) + '"></div>' +
      '</div></div>';
    var isCustom = rp.interval === 'custom';
    out += '<div class="ab-section">' +
      '<label class="ab-toggle"><input type="checkbox" id="ab-rep-on"' + (rp.enabled ? ' checked' : '') + '> <strong>Scheduled replenishment / subscription refill</strong></label>' +
      '<div class="inline">' +
      '<div class="field"><label for="ab-rep-mode">Rule mode</label><select id="ab-rep-mode">' +
      '<option value="fixed"' + (rp.mode === 'fixed' ? ' selected' : '') + '>Fixed credit each period</option>' +
      '<option value="top_to"' + (rp.mode === 'top_to' ? ' selected' : '') + '>Top up to target balance</option></select></div>' +
      '<div class="field"><label for="ab-rep-interval">Cadence</label><select id="ab-rep-interval">' +
      '<option value="weekly"' + (rp.interval === 'weekly' ? ' selected' : '') + '>Weekly (7 days)</option>' +
      '<option value="monthly"' + (rp.interval === 'monthly' ? ' selected' : '') + '>Monthly (30 days)</option>' +
      '<option value="custom"' + (isCustom ? ' selected' : '') + '>Custom days</option></select></div>' +
      '<div class="field" id="ab-rep-days-wrap"' + (isCustom ? '' : ' hidden') + '><label for="ab-rep-days">Every N days</label><input id="ab-rep-days" type="number" min="1" max="365" value="' + esc(rp.interval_days) + '"></div>' +
      '<div class="field"><label for="ab-rep-amount">' + (rp.mode === 'top_to' ? 'Target balance ($)' : 'Credit amount ($)') + '</label><input id="ab-rep-amount" class="price" value="' + esc(dollars(rp.amount_micro)) + '" inputmode="decimal"></div>' +
      '</div>' +
      '<label class="ab-toggle"><input type="checkbox" id="ab-rep-pws"' + (rp.pause_when_subscribed !== false ? ' checked' : '') + '> Skip scheduled refill while a vendor Stripe subscription is active</label>' +
      (rp.enabled && st.next_replenish_at ? '<p class="muted">Next scheduled replenishment: ' + esc(fmtTime(st.next_replenish_at)) + '</p>' : '') +
      '</div>';
    out += '<details class="ab-caps"><summary>Safety caps &amp; circuit breaker</summary><div class="inline">' +
      '<div class="field"><label for="ab-cap-single">Max per charge ($)</label><input id="ab-cap-single" class="price" value="' + esc(dollars(cp.max_single_micro)) + '" inputmode="decimal"></div>' +
      '<div class="field"><label for="ab-cap-daily">24h spend cap ($)</label><input id="ab-cap-daily" class="price" value="' + esc(dollars(cp.max_daily_micro)) + '" inputmode="decimal"></div>' +
      '<div class="field"><label for="ab-cap-daily-cnt">24h max charges</label><input id="ab-cap-daily-cnt" type="number" min="1" max="10" value="' + esc(cp.max_daily_count) + '"></div>' +
      '<div class="field"><label for="ab-cap-monthly">30d spend cap ($)</label><input id="ab-cap-monthly" class="price" value="' + esc(dollars(cp.max_monthly_micro)) + '" inputmode="decimal"></div>' +
      '<div class="field"><label for="ab-cap-monthly-cnt">30d max charges</label><input id="ab-cap-monthly-cnt" type="number" min="1" max="100" value="' + esc(cp.max_monthly_count) + '"></div>' +
      '<div class="field"><label for="ab-cap-fails">Pause after failures</label><input id="ab-cap-fails" type="number" min="1" max="10" value="' + esc(cp.max_consecutive_failures) + '"></div>' +
      '</div></details>';
    out += '<div class="ab-actions">' +
      '<button type="button" class="primary" data-save-autobill="1">Save rules</button>' +
      (st.paused ? '<button type="button" data-resume-autobill="1">Resume</button>' : (anyOn ? '<button type="button" data-pause-autobill="1">Pause</button>' : '')) +
      (anyOn && linked && !st.paused ? '<button type="button" data-run-autobill="1">Run check now</button>' : '') +
      '</div>';
    if (dec && dec.reason) {
      out += '<p class="muted">Status: ' + esc(dec.reason) + (st.last_outcome ? ' &middot; Last outcome: ' + esc(st.last_outcome) : '') + '</p>';
    }
    var hist = Array.isArray(st.history) ? st.history : [];
    if (hist.length) {
      out += thead(['Time', 'Rule', { name: 'Amount', num: true }, 'Status', 'Note']);
      hist.slice(0, 10).forEach(function (h) {
        out += '<tr>' +
          cell('Time', fmtTime(h.at)) +
          cell('Rule', esc(h.kind === 'replenish' ? 'Replenishment' : 'Auto top-up')) +
          cell('Amount', '$' + esc(dollars(h.amount)), 'num') +
          cell('Status', esc(h.status)) +
          cell('Note', esc(h.note || h.charge_id || '')) +
          '</tr>';
      });
      out += '</tbody></table>';
    }
    return out + '</div>';
  }
  // +checkoutProgressBox: inline invoice generation timer and ready/error
  // UI rendered directly inside the Account top-up panel so the user
  // never leaves Armillary while waiting for a checkout link.
  function checkoutLabel(co) {
    var kind = co.rail === 'btcpay' ? 'Bitcoin invoice' : 'checkout';
    if (co.planName) return co.planName + ' ' + kind;
    if (co.amount > 0) return '$' + dollars(co.amount) + ' ' + kind;
    return co.rail === 'btcpay' ? 'Bitcoin invoice' : 'Checkout';
  }
  function checkoutProgressBox(co) {
    if (!co) return '';
    var lbl = checkoutLabel(co);
    var secs = Math.max(0, Math.round(Number(co.elapsed || 0)));
    if (co.phase === 'working') {
      return '<div id="checkout-progress" class="checkout-progress is-working" role="status" aria-live="polite">' +
        '<div class="checkout-progress-main">' +
        '<span class="checkout-spinner" aria-hidden="true"></span>' +
        '<div class="checkout-progress-copy">' +
        '<div class="checkout-progress-title" id="checkout-progress-title">Generating ' + esc(lbl) + '</div>' +
        '<div class="checkout-progress-detail" id="checkout-progress-detail">' + esc(co.msg || 'Placing the order on your ship') + '</div>' +
        '</div></div>' +
        '<div class="checkout-progress-meta">' +
        '<span class="checkout-timer" id="checkout-progress-timer" aria-hidden="true">' + esc(secs + ' s') + '</span>' +
        '</div></div>';
    }
    if (co.phase === 'ready') {
      var safe = webUrl(co.url);
      var openLbl = co.rail === 'btcpay' ? 'Open invoice' : 'Open checkout';
      return '<div id="checkout-progress" class="checkout-progress is-ready" role="status" aria-live="polite">' +
        '<div class="checkout-progress-main">' +
        '<div class="checkout-progress-copy">' +
        '<div class="checkout-progress-title">' + esc(lbl.charAt(0).toUpperCase() + lbl.slice(1) + ' ready') + '</div>' +
        '<div class="checkout-progress-detail">Generated in ' + esc(secs + ' s') + '. Balance updates automatically after payment.</div>' +
        '</div></div>' +
        '<div class="checkout-progress-actions">' +
        (safe ? '<a class="btn primary" href="' + esc(safe) + '" target="_blank" rel="noopener">' + esc(openLbl) + '</a>' : '') +
        '<button type="button" data-dismiss-checkout="1">Dismiss</button>' +
        '</div></div>';
    }
    return '<div id="checkout-progress" class="checkout-progress is-bad" role="alert">' +
      '<div class="checkout-progress-main">' +
      '<div class="checkout-progress-copy">' +
      '<div class="checkout-progress-title">Could not generate ' + esc(co.rail === 'btcpay' ? 'invoice' : 'checkout') + '</div>' +
      '<div class="checkout-progress-detail">' + esc(co.error || 'Checkout failed.') + '</div>' +
      '</div></div>' +
      '<div class="checkout-progress-actions">' +
      '<button type="button" data-dismiss-checkout="1">Dismiss</button>' +
      '</div></div>';
  }
  function myAccount(d, plans, reins, provs, cat, ab) {
    reins = reins || myReins;
    plans = plans || [];
    ab = ab || myAutoBilling;
    var vendor = (d && d.vendor) || '';
    myVendor = vendor;
    var out = '<h1>Account</h1>';
    if (!vendor) {
      return out + vendorCard(d, vendor) + reinsAccountCard(d, reins, provs, cat) +
        '<div class="card"><p class="muted">Armillary defaults to <code>' + esc((d && d.default_vendor) || DEFAULT_VENDOR) + '</code> unless overridden. Click "Use default" above or name an alternative provider ship.</p>' +
        '<p class="muted">Running a service of your own instead? Switch on Provider mode in the header.</p></div>';
    }
    myCheckouts = (d && d.checkouts) || {};
    // a ship that is its own vendor with its own use free pays nothing,
    // so a balance and a top-up would only confuse
    if (d && d.free) {
      return out +
        '<div class="card hero-card">' +
        '<div class="hero-top"><div class="hero-balance-wrap">' +
        '<span class="hero-kicker">Your own inference</span>' +
        '<div class="hero-balance-row"><p class="hero-balance">Free</p><span class="status-pill is-free">Free &middot; self-hosted</span></div>' +
        '</div><div class="hero-meta-right"><span class="vendor-pill">Vendor <code>' + esc(vendor) + '</code></span></div></div>' +
        '<p class="muted">This ship serves its own models and nothing is charged. Your apps use the providers set up under Provider mode.</p>' +
        '</div>' +
        reinsAccountCard(d, reins, provs, cat) +
        usageCard(d) +
        vendorCard(d, vendor);
    }
    var g = usageGaugeData(d);
    var hb = (d && d.host_billing) || {};
    var linked = !!hb.linked;
    var presets = [5000000, 10000000, 25000000];
    var coBusy = !!(activeCheckout && activeCheckout.phase === 'working');
    var dis = coBusy ? ' disabled' : '';
    out += '<div class="card hero-card">' +
      '<div class="hero-top">' +
      '<div class="hero-balance-wrap">' +
      '<span class="hero-kicker">AI Balance</span>' +
      '<div class="hero-balance-row">' +
      '<p class="hero-balance">$' + signed(d && d.balance) + '</p>' +
      '<span class="status-pill is-' + g.tone + '">' + esc(g.statusLabel) + '</span>' +
      '</div></div>' +
      '<div class="hero-meta-right">' +
      '<span class="vendor-pill">Vendor <code>' + esc(vendor) + '</code></span>' +
      '<button type="button" data-refresh-view="1"' + (manualBalanceRefreshing ? ' disabled' : '') + '>' + (manualBalanceRefreshing ? 'Refreshing…' : 'Refresh') + '</button>' +
      '</div></div>' +
      usageGauge(d) +
      '<p class="muted">' + freshness(d) + '</p>' +
      '<p id="pay-watch" class="watch ' + watchSaid.cls + '">' + esc(watchSaid.text) + '</p>' +
      subscriptionLine(d, plans) +
      '<div class="topup-panel">' +
      '<div class="topup-head"><span class="topup-title">Add credit</span>' +
      (linked ? '<span class="saved-card-pill">' + esc(hb.label || 'Infinitum Systems') + (hb.card_hint ? ' &middot; ' + esc(hb.card_hint) : ' &middot; Saved card') + '</span>' : '') +
      '</div>' +
      '<div class="preset-row">' +
      presets.map(function (amt) {
        return '<button type="button" class="preset-btn" data-quick-topup="' + amt + '"' + dis + '>$' + esc(dollars(amt, 0)) + '</button>';
      }).join('') +
      '</div>' +
      '<div class="inline">' +
      planButtons(plans, coBusy) +
      '<div class="field"><label for="t-amount">Top up, dollars</label><input id="t-amount" value="" placeholder="5.00" inputmode="decimal"></div>' +
      '<div class="field"><label>Rail</label>' +
      '<span class="rails">' +
      (linked ? '<label><input type="radio" name="rail" value="stored-card" checked> Saved card</label> ' : '') +
      '<label><input type="radio" name="rail" value="stripe"' + (linked ? '' : ' checked') + '> ' + (linked ? 'Stripe checkout' : 'Card') + '</label> ' +
      '<label><input type="radio" name="rail" value="btcpay"> Bitcoin</label></span>' +
      (plans.some(function (p) { return p.kind === 'subscription'; }) ? '<span class="muted">Subscriptions are card only.</span>' : '') + '</div>' +
      '<div class="field"><label>&nbsp;</label><button class="primary" data-topup="1"' + dis + '>Top up</button></div>' +
      '</div>' +
      checkoutProgressBox(activeCheckout) +
      '</div></div>';
    out += autoBillingCard(ab, d);
    out += reinsAccountCard(d, reins, provs, cat);
    out += checkoutRows(d && d.checkouts, true);
    out += usageCard(d);
    out += '<div class="card"><h2>Token usage history</h2>' + ledger((d && d.ledger) || []) + '</div>';
    return out + vendorCard(d, vendor);
  }
  // the customer's own half of a lease. The key is not shown here: the
  // inference config box below is where a client reads it.
  function myLease(d) {
    var l = d && d.lease;
    var err = (d && d.lease_error) || '';
    var out = '<div class="card"><h2>Lease</h2>' +
      '<p class="muted">A lease is a real provider key capped at your balance, so a client calls the provider directly: streaming, tools and the provider\'s own latency.</p>';
    if (err === 'given back') out += '<p class="muted">You gave your lease back, so your vendor will not give you another until you take one.</p>';
    else if (err === 'dropped by the owner') out += '<p class="muted">Your vendor took this lease back. You can take another.</p>';
    else if (err) out += '<p class="neg">' + esc(err) + '</p>';
    if (!l) {
      return out + '<p class="muted">No lease.</p>' +
        '<button data-take-lease="1">Take a lease</button></div>';
    }
    return out + '<p>On <code>' + esc(l.base_url) + '</code>' +
      (l.disabled ? ' &middot; <span class="neg">disabled, top up to spend again</span>' : '') + '</p>' +
      '<p>Spent $' + esc(dollars(l.usage)) + ' against a $' + esc(dollars(l.limit)) + ' cap</p>' +
      '<button data-take-lease="1">Refresh</button> ' +
      '<button class="danger" data-drop-my-lease="1">Drop</button></div>';
  }
  function myKeys(keys, cfg, minted, acct, opts) {
    var out = ((opts && opts.embedded) ? '' : '<h1>Keys</h1>') + '<div class="card"><h2>API keys</h2>';
    if (minted) {
      out += '<div class="secret"><p>Copy this now. The vendor keeps only a salted hash of it; your ship keeps it for your apps, under Inference config below.</p>' +
        '<code>' + esc(minted.secret) + '</code>' +
        '<p><button data-dismiss="1">Done</button></p></div>';
    }
    if (!keys.length) out += '<p class="muted">No keys yet.</p>';
    else {
      out += thead(['Id', 'Name', 'Made', '']);
      keys.forEach(function (k) {
        out += '<tr>' +
          cell('Id', '<code>' + esc(k.id) + '</code>') +
          cell('Name', esc(k.name)) +
          cell('Made', fmtTime(k.made)) +
          cell('', '<button class="danger" data-drop-key="' + esc(k.id) + '" data-name="' + esc(k.name) + '">Revoke</button>') +
          '</tr>';
      });
      out += '</tbody></table>';
    }
    out += '<div class="inline"><div class="field"><label for="my-k-name">New key name</label>' +
      '<input id="my-k-name" value=""></div>' +
      '<div class="field"><label>&nbsp;</label><button data-my-mint="1">Mint a key</button></div></div></div>';
    out += myLease(acct);
    out += '<div class="card"><h2>Inference config</h2>';
    if (cfg === 'loading') out += '<p class="muted">Reading inference config...</p>';
    else if (cfg === 'unavailable') out += '<p class="muted">Could not read inference config right now.</p>';
    else if (!cfg) out += '<p class="muted">No key yet, so there is nothing for a client to run on.</p>';
    else {
      out += '<p class="muted">This is what <code>GET /api/inference</code> answers.</p>' +
        '<p class="muted">Mode <code>' + esc(cfg.mode || '') + '</code>.</p>' +
        '<pre id="inference">' + esc(JSON.stringify(cfg, null, 2)) + '</pre>' +
        '<button data-copy-inference="1">Copy</button>';
    }
    return out + '</div>';
  }
  function buyCatalog(rows, filter, opts) {
    // a ship that is its own vendor reads its whole catalog here: only
    // the rows switched on are offered
    rows = (rows || []).filter(function (r) { return r.enabled !== false; });
    var kept = rankModels(filter, rows);
    var out = ((opts && opts.embedded) ? '' : '<h1>Catalog</h1>') + '<div class="card">' +
      '<div class="field"><label for="buy-filter">Filter</label>' +
      '<input id="buy-filter" type="search" value="' + esc(filter || '') + '" placeholder="search: opus 5, gpt mini, kimi" autocomplete="off" spellcheck="false"></div>' +
      '<span class="muted"> ' + kept.length + ' of ' + (rows || []).length + ' models</span></div>';
    if (!kept.length) return out + '<p class="muted">' + ((rows || []).length ? 'No model fits.' : 'The vendor offers nothing yet.') + '</p>';
    out += '<div class="card">' + thead(['Model', 'Provider',
      { name: 'In $/M', num: true }, { name: 'Out $/M', num: true }, 'Tags']);
    kept.forEach(function (r) {
      out += '<tr>' +
        cell('Model', '<code>' + esc(r.id) + '</code>') +
        cell('Provider', esc(r.provider)) +
        cell('In', esc(dollars(r.in, 4)), 'num') +
        cell('Out', esc(dollars(r.out, 4)), 'num') +
        cell('Tags', esc((r.tags || []).join(', '))) +
        '</tr>';
    });
    return out + '</tbody></table></div>';
  }

  function route(hash) {
    var h = String(hash || '').replace(/^#/, '') || 'providers';
    // #account is this ship's own account on its vendor; #accounts/~ship
    // is one of the accounts this ship sells to; #advanced holds Data,
    // Keys, and Catalog for customers
    if (h === 'account') return { name: 'my-account' };
    if (h === 'advanced') return { name: 'advanced', tab: 'data' };
    if (h.indexOf('advanced/') === 0) {
      var sub = h.slice(9).split('/')[0];
      return { name: 'advanced', tab: (sub === 'keys' || sub === 'catalog') ? sub : 'data' };
    }
    if (h === 'keys') return { name: 'advanced', tab: 'keys' };
    if (h.indexOf('accounts/') === 0) return { name: 'account', ship: h.slice(9) };
    return { name: h };
  }
  // one block of the raw beacon stream: only its "event:" and "data:"
  // lines carry anything
  function sseEvent(block) {
    var name = '', data = '';
    String(block).split('\n').forEach(function (ln) {
      if (ln.indexOf('event: ') === 0) name = ln.slice(7).trim();
      else if (ln.indexOf('data: ') === 0) data = ln.slice(6).trim();
    });
    return { name: name, data: data };
  }

  // state the render functions read, declared before the node export so
  // scripts/render-check.js sees it too
  var myVendor = '';                   // the vendor the account view last named
  var myCheckouts = {};                // the checkout rows that view last held
  var mySuggested = { rev: 0, tiers: {}, features: {}, models: {} };   // the AI this vendor drives
  var myBrave = { key_set: false, searches: {} };   // the vendor's Brave settings, without the key
  var myRouter = false;                              // an OpenRouter provider is set up, for the decision tier
  var myProvs = [];                                  // configured providers, for the decision tier picker
  var myDecProv = '';                                // settings.decision_provider
  var myLeaseProv = '';                              // settings.lease_provider
  var myReins = { available: false, note: '', hosts: [], models: [], accounts: [] };
  var myReinsProvs = [];
  var myReinsCat = null;
  var myAutoBilling = null;
  var watchSaid = { text: '', cls: '' };    // the line the Balance card shows
  var activeCheckout = null;                 // inline checkout timer/result state
  var manualBalanceRefreshing = false;       // keeps Refresh button busy across redraws
  var render = {
    esc: esc, dollars: dollars, micro: micro, margin: margin,
    normalizeShipInput: normalizeShipInput, vendorCard: vendorCard, autoBillingCard: autoBillingCard,
    providers: providers, reinsSummary: reinsSummary, reinsBanner: reinsBanner, reinsAccountCard: reinsAccountCard, ownUse: ownUse,
    catalog: catalog, accounts: accounts, account: account,
    payments: payments, planRows: planRows, planButtons: planButtons,
    leaseCard: leaseCard, leaseSetting: leaseSetting, report: report,
    subscriptionLine: subscriptionLine,
    myAccount: myAccount, myKeys: myKeys, myLease: myLease, buyCatalog: buyCatalog,
    advancedShell: advancedShell, advancedLoading: advancedLoading, advancedError: advancedError,
    usage: usage, usageGaugeData: usageGaugeData, usageGauge: usageGauge, usageCard: usageCard,
    checkoutRows: checkoutRows, checkoutProgressBox: checkoutProgressBox, freshness: freshness, suggestedCard: suggestedCard, braveCard: braveCard, rankModels: rankModels, myData: myData, vendorData: vendorData, ledger: ledger, bars: bars, rateOf: rateOf, runway: runway,
    route: route, sseEvent: sseEvent, pickModels: pickModels,
  };
  if (typeof module !== 'undefined' && module.exports) { module.exports = render; }
  if (typeof document === 'undefined') { return; }

  // ---- the app ----
  var view = document.getElementById('view');
  var statusEl = document.getElementById('status');
  var lastRev = null;
  var tests = Object.create(null);     // a provider id to its last Test or Import line
  var editing = null;                  // the provider id whose form is open
  var minted = null;                   // a secret shown once, until dismissed
  var catRows = [];                    // the catalog as the page holds it, edited in place
  var catFilter = '';
  var acctSearch = '';
  // provider mode shows the views that run a service; off, the page is
  // a customer's balance and usage. The choice is kept in this browser.
  var providerMode = false;
  var VENDOR_VIEWS = { providers: 1, accounts: 1, account: 1, payments: 1, report: 1 };
  var buyFilter = '';
  var dataDays = 30;                   // the provider's Data window
  var buyRows = [];                    // what the vendor sells, as last read, for the live filter
  var custMinted = null;               // a fetched secret shown once
  var planEditing = null;              // the plan id whose form is open
  var st0 = null;                      // the settings the Payments view last read
  var reportDays = 30;                 // the Report view's window
  var myPlans = [];                    // the vendor's plans, as the customer reads them
  var held = null;                     // [html, class] the next redraw puts back

  function say(msg, bad) { statusEl.textContent = msg; statusEl.className = 'status' + (bad ? ' bad' : ''); }
  // +startInSituTopup: charge the linked Infinitum Systems stored card
  // without leaving the page. Guards against concurrent top-ups, sends a
  // stable idempotency key per intent, and only offers Stripe checkout
  // fallback on definite non-ambiguous declines.
  var topupBusy = false;
  var pendingTopupIdem = null;
  var armedPreset = null;
  var lastSeenBalance = null;
  var TOPUP_IDEM_KEY = 'armillary-topup-idem';
  var TOPUP_IDEM_TTL_MS = 10 * 60000;
  function noteBalance(bal) {
    var n = Number(bal);
    if (!isFinite(n)) return;
    if (lastSeenBalance !== null && n > lastSeenBalance) {
      writeStoredIdem(null);
    }
    lastSeenBalance = n;
  }
  function clearArmedPreset() {
    if (!armedPreset) return;
    if (armedPreset.btn) {
      armedPreset.btn.classList.remove('armed');
      armedPreset.btn.textContent = '$' + dollars(armedPreset.amt, 0);
    }
    armedPreset = null;
  }
  function setTopupButtonsDisabled(disabled) {
    view.querySelectorAll('[data-quick-topup],[data-topup],[data-buy]').forEach(function (el) {
      el.disabled = !!disabled;
    });
  }
  function readStoredIdem() {
    try {
      var raw = localStorage.getItem(TOPUP_IDEM_KEY);
      if (raw) {
        var parsed = JSON.parse(raw);
        if (parsed && parsed.key && parsed.amount && (Date.now() - parsed.at) < TOPUP_IDEM_TTL_MS) {
          return parsed;
        }
      }
    } catch (e) {}
    if (pendingTopupIdem && (Date.now() - pendingTopupIdem.at) < TOPUP_IDEM_TTL_MS) return pendingTopupIdem;
    return null;
  }
  function writeStoredIdem(obj) {
    pendingTopupIdem = obj;
    try {
      if (obj) localStorage.setItem(TOPUP_IDEM_KEY, JSON.stringify(obj));
      else localStorage.removeItem(TOPUP_IDEM_KEY);
    } catch (e) {}
  }
  function nextTopupIdem(amount) {
    var cur = readStoredIdem();
    if (cur && cur.amount === amount) {
      pendingTopupIdem = cur;
      return cur.key;
    }
    var key = 'arm_' + Date.now() + '_' + Math.random().toString(36).slice(2, 10);
    writeStoredIdem({ amount: amount, key: key, at: Date.now() });
    return key;
  }
  function startInSituTopup(amount, btn) {
    if (topupBusy) return;
    clearArmedPreset();
    topupBusy = true;
    var label = btn ? btn.textContent : '';
    setTopupButtonsDisabled(true);
    if (btn) { btn.textContent = 'Charging card…'; }
    var stop = busy('Charging your saved card for $' + dollars(amount));
    var idem = nextTopupIdem(amount);
    function finish() {
      stop();
      topupBusy = false;
      setTopupButtonsDisabled(false);
      if (btn) btn.textContent = label;
    }
    post('/topup', { rail: 'stored-card', amount: amount, idempotency_key: idem, wait: true }).then(function (r) {
      finish();
      if (r && r.status === 'paid') {
        writeStoredIdem(null);
        watchSaid = { text: 'Payment received: $' + dollars(r.credited || amount) + ' added.', cls: 'pos' };
        say('Added $' + dollars(r.credited || amount) + ' to your balance');
        held = [statusEl.innerHTML, statusEl.className];
        later();
      } else if (r && r.status === 'pending') {
        // keep idempotency key so a user retry while processing never double-charges
        watchSaid = { text: r.message || 'Charge is processing. Balance updates shortly.', cls: '' };
        say(r.message || 'Charge is processing; check your balance shortly');
        held = [statusEl.innerHTML, statusEl.className];
        later();
      } else if (r && r.status === 'requires_action' && webUrl(r.url)) {
        // keep idempotency key until confirmation resolves or TTL expires
        statusEl.innerHTML = esc(r.message || 'Card confirmation required.') +
          ' <a href="' + esc(webUrl(r.url)) + '" target="_blank" rel="noopener">Confirm payment</a>';
        statusEl.className = 'status';
        held = [statusEl.innerHTML, statusEl.className];
        later();
      } else {
        say((r && r.message) || 'Could not charge saved card', true);
      }
    }).catch(function (e) {
      finish();
      var definite = !!(e && e.data && e.data.ambiguous === false);
      var canFallback = !!(e && e.data && e.data.fallback_available === true && !e.data.ambiguous);
      if (definite) writeStoredIdem(null);
      if (canFallback) {
        statusEl.innerHTML = esc(e.message || 'Saved card charge failed') +
          ' <button type="button" data-fallback-checkout="' + esc(String(amount)) + '">Use Stripe checkout</button>';
        statusEl.className = 'status bad';
      } else {
        say((e && e.message) || 'Saved card charge failed; check your balance before retrying', true);
      }
    });
  }
  var wakeCheckoutPoll = null;
  var checkoutSeq = 0;
  function syncCheckoutBox(timerOnly) {
    var existing = document.getElementById('checkout-progress');
    if (!activeCheckout) {
      if (existing && existing.parentNode) existing.parentNode.removeChild(existing);
      return;
    }
    if (timerOnly && existing && activeCheckout.phase === 'working') {
      var tEl = document.getElementById('checkout-progress-timer');
      var dEl = document.getElementById('checkout-progress-detail');
      if (tEl) tEl.textContent = Math.max(0, Math.round(activeCheckout.elapsed || 0)) + ' s';
      var nextMsg = activeCheckout.msg || '';
      if (dEl && dEl.textContent !== nextMsg) dEl.textContent = nextMsg;
      return;
    }
    var html = checkoutProgressBox(activeCheckout);
    if (existing) {
      existing.outerHTML = html;
      return;
    }
    var panel = view.querySelector('.topup-panel');
    if (panel) panel.insertAdjacentHTML('beforeend', html);
  }
  // +startCheckout: generate a Stripe or BTCPay checkout inline inside
  // the Armillary UI without opening a blank loading tab or redirecting
  // the user away from the view they are in.
  function startCheckout(body, btn, meta) {
    if (topupBusy || (activeCheckout && activeCheckout.phase === 'working')) return;
    meta = meta || {};
    var who = myVendor || 'the vendor';
    var t0 = Date.now(), polls = 0, label = btn ? btn.textContent : '';
    var seq = ++checkoutSeq;
    var pollTimer = null;
    var polling = false;
    var finished = false;
    var noun = body.rail === 'btcpay' ? 'invoice' : 'checkout';
    setTopupButtonsDisabled(true);
    if (btn) btn.textContent = 'Generating…';
    activeCheckout = {
      id: seq,
      nonce: '',
      rail: body.rail || 'stripe',
      amount: Number(meta.amount || body.amount || 0),
      planName: meta.planName || '',
      phase: 'working',
      msg: 'Placing the order on your ship',
      startedAt: t0,
      elapsed: 0,
      url: '',
      error: '',
    };
    syncCheckoutBox(false);
    say('');
    var tick = setInterval(function () {
      if (finished || !activeCheckout || activeCheckout.id !== seq) return;
      activeCheckout.elapsed = Math.round((Date.now() - t0) / 1000);
      syncCheckoutBox(true);
    }, 1000);
    function finish() {
      if (finished) return;
      finished = true;
      clearInterval(tick);
      if (pollTimer) { clearTimeout(pollTimer); pollTimer = null; }
      wakeCheckoutPoll = null;
      setTopupButtonsDisabled(false);
      if (btn && document.contains(btn)) btn.textContent = label;
      later();
    }
    function fail(msg) {
      if (activeCheckout && activeCheckout.id === seq) {
        activeCheckout.phase = 'error';
        activeCheckout.elapsed = Math.round((Date.now() - t0) / 1000);
        activeCheckout.error = msg;
        syncCheckoutBox(false);
      }
      finish();
    }
    function land(p) {
      // the url is the vendor's: only a web address is followed, never a
      // javascript: one, which would run here with this ship's login
      if (!webUrl(p.url) || p.status === 'refused' || p.status === 'unavailable') {
        return fail(who + ' refused the ' + noun + ': ' + (p.note || p.status));
      }
      if (activeCheckout && activeCheckout.id === seq) {
        activeCheckout.nonce = p.nonce;
        activeCheckout.phase = 'ready';
        activeCheckout.elapsed = Math.round((Date.now() - t0) / 1000);
        activeCheckout.url = webUrl(p.url);
        syncCheckoutBox(false);
      }
      watch(p.nonce);
      finish();
    }
    body.wait = false;
    post('/checkout', body).then(function (r) {
      if (finished) return;
      if (activeCheckout && activeCheckout.id === seq) activeCheckout.nonce = r.nonce;
      var pollErrs = 0;
      function poll() {
        if (finished || polling) return;
        polling = true;
        polls++;
        var nudge = (polls === 5 || polls === 12 || polls === 25 || polls === 45) ? '?nudge=1' : '';
        api('/checkout/' + seg(r.nonce) + nudge).then(function (p) {
          polling = false;
          pollErrs = 0;
          if (finished) return;
          p.nonce = r.nonce;
          if (p.phase === 'answered') return land(p);
          if (Date.now() - t0 > 90000) {
            watch(r.nonce);
            return fail('No answer from ' + who + ' in 90 s. Your ship keeps asking; the ' + noun + ' will appear under Checkouts with an Open link.');
          }
          if (activeCheckout && activeCheckout.id === seq) {
            activeCheckout.elapsed = Math.round((Date.now() - t0) / 1000);
            activeCheckout.msg = p.phase === 'sent' ? 'Waiting for ' + who + ' to generate the ' + noun
              : p.phase === 'queued' ? 'Sending the order to ' + who
              : 'Placing the order on your ship';
            syncCheckoutBox(true);
          }
          pollTimer = setTimeout(poll, 1000);
        }).catch(function (e) {
          polling = false;
          if (finished) return;
          pollErrs++;
          if (pollErrs <= 3 && Date.now() - t0 <= 90000) {
            pollTimer = setTimeout(poll, 1500);
            return;
          }
          watch(r.nonce);
          fail((e && e.message) || 'Checkout failed; check Checkouts below before retrying.');
        });
      }
      wakeCheckoutPoll = function () {
        if (finished || polling) return;
        if (pollTimer) { clearTimeout(pollTimer); pollTimer = null; }
        poll();
      };
      poll();
    }).catch(function (e) { fail((e && e.message) || 'Checkout failed.'); });
  }
  // +busy: the status line saying .msg with its seconds counting, until
  // the function it answers is called
  // the seconds sit outside the screen reader's hearing: the message is
  // said once, not once a second
  function busy(msg) {
    var t0 = Date.now();
    statusEl.className = 'status';
    statusEl.innerHTML = esc(msg) + ' <span aria-hidden="true"></span>';
    var tick = statusEl.lastChild;
    function show() { tick.textContent = '(' + Math.round((Date.now() - t0) / 1000) + ' s)'; }
    show();
    var iv = setInterval(show, 1000);
    return function () { clearInterval(iv); };
  }
  // the checkouts this browser opened, nonce to the time it opened them,
  // kept across a reload. The vendor credits a payment the moment its
  // rail says so, but this ship only rereads the vendor every five
  // minutes, so a watched checkout is read fresh until it is paid or over.
  var WATCH_KEY = 'armillary.watch';
  function watched() {
    try { return JSON.parse(localStorage.getItem(WATCH_KEY) || '{}') || {}; } catch (e) { return {}; }
  }
  function setWatched(w) {
    try { localStorage.setItem(WATCH_KEY, JSON.stringify(w)); } catch (e) { /* a private window */ }
  }
  function watch(n) { var w = watched(); w[n] = Date.now(); setWatched(w); payWatch(); }
  function unwatch(n) { var w = watched(); delete w[n]; setWatched(w); }
  var watching = false;
  // +payWatch: one loop at a time. Each round reads the vendor fresh and
  // says what came of every watched checkout; between rounds the line
  // says when it last looked. A card checkout is watched for fifteen
  // minutes, a bitcoin one confirming for two hours.
  function payWatch() {
    if (watching || !Object.keys(watched()).length) return;
    watching = true;
    var checking = 0, last = 0, waiting = '';
    function secs(t) { return Math.round((Date.now() - t) / 1000); }
    function line(text, cls) { watchSaid = { text: text, cls: cls || '' }; show(); }
    function show() {
      if (checking) watchSaid = { text: 'Checking with ' + (myVendor || 'the vendor') + ' for your payment (' + secs(checking) + ' s)', cls: '' };
      else if (waiting) watchSaid = { text: waiting + ' Last checked ' + secs(last) + ' s ago.', cls: '' };
      var el = document.getElementById('pay-watch');
      if (el) { el.textContent = watchSaid.text; el.className = 'watch ' + watchSaid.cls; }
    }
    var tick = setInterval(show, 1000);
    function stop() { clearInterval(tick); watching = false; waiting = ''; show(); }
    (function round() {
      checking = Date.now(); show();
      api('/account?fresh=1').then(function (d) {
        if (d && d.balance !== undefined) noteBalance(d.balance);
        checking = 0; last = Date.now(); waiting = '';
        var w = watched(), rows = d.checkouts || {}, said = '', cls = '', clearedBox = false;
        Object.keys(w).forEach(function (n) {
          var r = rows[n] || {}, age = Date.now() - w[n], amt = r.amount ? ('$' + dollars(r.amount) + ' ') : '';
          if (r.status === 'paid') { said = 'Payment received: ' + (amt ? amt.trim() + ' added.' : 'balance updated.'); cls = 'pos'; delete w[n]; if (activeCheckout && activeCheckout.nonce === n) { activeCheckout = null; clearedBox = true; } }
          else if (r.status === 'failed') { said = 'The ' + amt + 'payment did not go through.'; cls = 'neg'; delete w[n]; if (activeCheckout && activeCheckout.nonce === n) { activeCheckout = null; clearedBox = true; } }
          else if (r.status === 'expired') { said = 'The ' + amt + 'checkout expired before it was paid.'; delete w[n]; if (activeCheckout && activeCheckout.nonce === n) { activeCheckout = null; clearedBox = true; } }
          else if (r.status === 'cancelled' || r.status === 'refused') { delete w[n]; if (activeCheckout && activeCheckout.nonce === n) { activeCheckout = null; clearedBox = true; } }
          else if (r.status === 'processing') {
            if (age > 2 * 3600000) delete w[n];
            else waiting = 'Bitcoin payment' + (amt ? ' of ' + amt.trim() : '') + ' seen; waiting for confirmations, usually ten to twenty minutes.';
          } else if (age > 15 * 60000) {
            said = 'Stopped watching the ' + amt + 'checkout after fifteen minutes. Refresh reads the balance again.'; delete w[n];
            if (activeCheckout && activeCheckout.nonce === n) { activeCheckout = null; clearedBox = true; }
          } else if (!waiting) waiting = 'Waiting for your ' + amt + 'payment. It shows here as soon as ' + (myVendor || 'the vendor') + ' has it.';
        });
        if (clearedBox) syncCheckoutBox(false);
        setWatched(w);
        // the fresh read stored the new balance; a redraw shows it, unless
        // the person is typing into the page
        if (route(location.hash).name === 'my-account' && !typing()) refresh();
        if (said) line(said, cls);
        if (Object.keys(w).length) return setTimeout(round, 10000);
        if (!said) line('', '');
        stop();
        // the last word stays two minutes, through any redraw
        setTimeout(function () { if (!watching) { watchSaid = { text: '', cls: '' }; show(); } }, 120000);
      }).catch(function () {
        checking = 0; last = Date.now();
        waiting = 'Could not reach ' + (myVendor || 'the vendor') + ' just now; trying again.';
        setTimeout(round, 15000);
      });
    })();
  }
  // +cancelCheckout: ask the vendor to stop a pending checkout, with the
  // ask's seconds counting until the row moves; the vendor answers by
  // rewriting the row, cancelled or with its reason
  function cancelCheckout(n, btn) {
    var who = myVendor || 'the vendor';
    var before = myCheckouts[n] || {};
    var t0 = Date.now(), polls = 0;
    btn.disabled = true; btn.textContent = 'Cancelling…';
    var stop = busy('Asking ' + who + ' to cancel the checkout');
    function end(msg, bad) {
      stop(); say(msg, bad);
      held = [statusEl.innerHTML, statusEl.className];
      later();
    }
    post('/checkout/' + seg(n) + '/cancel', { wait: false }).then(function () {
      (function poll() {
        polls++;
        api('/checkout/' + seg(n) + (polls % 2 ? '' : '?nudge=1')).then(function (p) {
          if (p.phase === 'answered' && (p.status !== before.status || p.note !== (before.note || ''))) {
            if (p.status === 'cancelled') { unwatch(n); return end('Checkout cancelled'); }
            return end(who + ' did not cancel it: ' + (p.note || p.status), true);
          }
          if (Date.now() - t0 > 60000) {
            return end('No answer from ' + who + ' in 60 s. Your ship keeps asking; the row updates when it answers', true);
          }
          setTimeout(poll, 1500);
        }).catch(function (e) { end(e.message, true); });
      })();
    }).catch(function (e) { end(e.message, true); });
  }
  // the settings PUT replaces the document whole, so a save from one
  // card carries the other card's stored fields back with it. Every
  // secret goes out blank, which is what keeps what the ship holds.
  // The Stripe card's own fields (mode, public URL) go only with that
  // card's save, so saving another card never carries an unsaved edit.
  function saveSettings(extra) {
    var was = st0 || {};
    var body = {
      markup_pct: was.markup_pct || 130,
      min_topup: was.min_topup === undefined ? 5000000 : was.min_topup,
      public_url: was.public_url || '',
      mode: was.mode || 'stub',
      refuse_comets: !!was.refuse_comets,
      stripe_key: '',
      stripe_webhook_secret: '',
      stripe_url: was.stripe_url || '',
      btcpay_url: was.btcpay_url || '',
      btcpay_store: was.btcpay_store || '',
      btcpay_key: '',
      btcpay_webhook_secret: '',
      lease_provider: was.lease_provider || '',
      decision_provider: was.decision_provider || '',
      stripe_minutes: was.stripe_minutes === undefined ? 1440 : was.stripe_minutes,
      btcpay_minutes: was.btcpay_minutes === undefined ? 60 : was.btcpay_minutes,
      own_free: !!was.own_free,
      stub_open: !!was.stub_open,
    };
    Object.keys(extra).forEach(function (k) { body[k] = extra[k]; });
    return post('/settings', body, 'PUT');
  }
  function api(path, opts) {
    return fetch(API + path, opts).then(function (r) {
      if (!r.ok) {
        return r.json().catch(function () { return {}; }).then(function (d) {
          var err = new Error((d.error && d.error.message) || ('http ' + r.status));
          err.status = r.status;
          err.data = d;
          throw err;
        });
      }
      return r.json();
    });
  }
  function post(path, bodyObj, method) {
    return api(path, {
      method: method || 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(bodyObj === undefined ? {} : bodyObj),
    });
  }
  function seg(s) { return encodeURIComponent(s); }

  // +drawer: a writer for the view, fixed to the hash and refresh generation
  // it was made at. A read that comes back after navigation or a newer refresh
  // is dropped.
  var refreshGen = 0;
  var viewAbort = null;
  var lastViewKey = '';
  var liveBalancePromise = null;
  var liveBalanceVendor = '';
  var manualRefreshSeq = 0;
  var lastAutoBalanceRefreshAt = 0;
  var autoRefreshCooldownMs = 30000;
  function drawer(gen) {
    var at = location.hash;
    return function (html) {
      if (location.hash !== at) return;
      if (gen !== undefined && gen !== refreshGen) return;
      view.innerHTML = html;
    };
  }
  function setRefreshButtonsBusy(busyNow) {
    view.querySelectorAll('[data-refresh-view]').forEach(function (el) {
      el.disabled = !!busyNow;
      el.textContent = busyNow ? 'Refreshing…' : 'Refresh';
    });
  }
  function refreshBalanceLive(opts) {
    opts = opts || {};
    var silent = !!opts.silent;
    var refreshVendor = myVendor;
    if (!refreshVendor) {
      if (!silent) say('Set a vendor ship first', true);
      return Promise.resolve(null);
    }
    if (!silent && manualBalanceRefreshing && liveBalanceVendor === refreshVendor) {
      return liveBalancePromise || Promise.resolve(null);
    }
    var at = location.hash;
    var stopRead = null;
    var myManualSeq = 0;
    if (!silent) {
      myManualSeq = ++manualRefreshSeq;
      manualBalanceRefreshing = true;
      setRefreshButtonsBusy(true);
      stopRead = busy('Refreshing your live balance from ' + refreshVendor);
    }
    var p = (liveBalancePromise && liveBalanceVendor === refreshVendor) ? liveBalancePromise : null;
    if (!p) {
      var reqVendor = refreshVendor;
      liveBalanceVendor = reqVendor;
      p = Promise.all([
        api('/account?fresh=1'),
        api('/plans').catch(function () { return myPlans; }),
      ]).then(function (xs) {
        if (liveBalancePromise === p) { liveBalancePromise = null; liveBalanceVendor = ''; }
        return xs;
      }, function (e) {
        if (liveBalancePromise === p) { liveBalancePromise = null; liveBalanceVendor = ''; }
        throw e;
      });
      liveBalancePromise = p;
    }
    return p.then(function (xs) {
      if (stopRead) stopRead();
      if (!silent && myManualSeq === manualRefreshSeq) {
        manualBalanceRefreshing = false;
        setRefreshButtonsBusy(false);
      }
      var dd = xs[0];
      if (dd && dd.balance !== undefined) noteBalance(dd.balance);
      if (dd && dd.refreshed === false) autoRefreshCooldownMs = 180000;
      else autoRefreshCooldownMs = 30000;
      var gotVendor = (dd && dd.vendor) || '';
      if (gotVendor !== myVendor || gotVendor !== refreshVendor) return dd;
      myPlans = xs[1] || [];
      if (location.hash === at && route(location.hash).name === 'my-account' && !typing() && !dirty) {
        view.innerHTML = myAccount(dd, myPlans, myReins, myReinsProvs, myReinsCat, myAutoBilling);
      }
      if (!silent && myManualSeq === manualRefreshSeq && location.hash === at && route(location.hash).name === 'my-account') {
        if (dd && dd.refreshed === false) {
          say('Could not reach ' + refreshVendor + '; showing cached balance', true);
        } else {
          say('Balance refreshed from ' + refreshVendor + ' just now');
        }
      }
      return dd;
    }).catch(function (e) {
      if (stopRead) stopRead();
      if (!silent && myManualSeq === manualRefreshSeq) {
        manualBalanceRefreshing = false;
        setRefreshButtonsBusy(false);
      }
      autoRefreshCooldownMs = 180000;
      if (!silent && myManualSeq === manualRefreshSeq && location.hash === at && route(location.hash).name === 'my-account' && myVendor === refreshVendor) {
        say(e.message || 'Could not refresh balance', true);
      }
      return null;
    });
  }
  function effectiveRoute(r) {
    if (r.name === 'advanced') return r;
    if (!providerMode && (r.name === 'data' || r.name === 'catalog')) {
      return { name: 'advanced', tab: r.name };
    }
    return r;
  }
  // the nav link of the view showing says so to a screen reader
  function markNav() {
    var eff = effectiveRoute(route(location.hash || '#account'));
    var inAdv = eff.name === 'advanced';
    var here = inAdv ? '#advanced' : (location.hash || '#account').split('/')[0];
    document.querySelectorAll('header nav a').forEach(function (a) {
      var href = a.getAttribute('href');
      var inVendorNav = !!(a.closest && a.closest('#nav-vendor'));
      var match = inAdv ? (!inVendorNav && href === '#advanced') : (href === here);
      if (match) a.setAttribute('aria-current', 'page');
      else a.removeAttribute('aria-current');
    });
  }
  function refresh() {
    dirty = false;
    if (typeof document !== 'undefined' && document.querySelectorAll) markNav();
    if (viewAbort) { try { viewAbort.abort(); } catch (_) {} }
    var ctrl = typeof AbortController !== 'undefined' ? new AbortController() : null;
    viewAbort = ctrl;
    var sig = ctrl ? { signal: ctrl.signal } : undefined;
    var gen = ++refreshGen;
    var isCurrent = function () { return gen === refreshGen; };
    var eff = effectiveRoute(route(location.hash));
    var viewKey = eff.name === 'advanced'
      ? ('advanced:' + eff.tab)
      : (eff.name === 'account' ? ('account:' + eff.ship) : ((providerMode ? 'vendor:' : '') + eff.name));
    var switched = viewKey !== lastViewKey;
    lastViewKey = viewKey;
    if (eff.name !== 'account') minted = null;
    if (!(eff.name === 'advanced' && eff.tab === 'keys')) custMinted = null;
    if (eff.name !== 'payments') planEditing = null;
    var p;
    // a read can take thirty seconds when it waits on the vendor, and
    // by then the person may be somewhere else: draw only what the view
    // is still showing
    var draw = drawer(gen);
    // fetch /reins in the background so customer and vendor pages draw
    // without waiting on scries; redraw only if status changed and idle
    function probeReins(onChange) {
      api('/reins', sig).then(function (rn) {
        if (!rn || !isCurrent()) return;
        var prev = JSON.stringify(myReins);
        var next = JSON.stringify(rn);
        myReins = rn;
        if (prev !== next && !typing() && !dirty) onChange(rn);
      }).catch(function () {});
    }
    if (eff.name === 'my-account') {
      p = api('/account', sig).then(function (d) {
        if (!isCurrent()) return;
        if (d && d.balance !== undefined) noteBalance(d.balance);
        var vendor = (d && d.vendor) || '';
        if (vendor !== myVendor) myPlans = [];
        draw(myAccount(d, myPlans, myReins, myReinsProvs, myReinsCat, myAutoBilling));
        payWatch();   // a checkout opened before a reload is still watched
        if (vendor && !(d && d.free) && !(liveBalancePromise && liveBalanceVendor === vendor) &&
            (!d.fetched || Number(d.stale || 0) >= 30) &&
            (Date.now() - lastAutoBalanceRefreshAt) >= autoRefreshCooldownMs) {
          lastAutoBalanceRefreshAt = Date.now();
          refreshBalanceLive({ silent: true });
        }
        // populate Reins and automated billing status from local endpoints immediately, never waiting on a remote vendor
        var prevKey = JSON.stringify([myReins, myReinsProvs, myReinsCat, myAutoBilling]);
        Promise.all([
          api('/reins', sig).catch(function () { return myReins; }),
          api('/providers', sig).catch(function () { return myReinsProvs; }),
          api('/catalog?own=1', sig).catch(function () { return myReinsCat; }),
          api('/auto-billing', sig).catch(function () { return myAutoBilling; }),
        ]).then(function (xs) {
          if (!isCurrent()) return;
          myReins = xs[0] || myReins;
          myReinsProvs = xs[1] || [];
          myReinsCat = xs[2];
          myAutoBilling = xs[3] || myAutoBilling;
          var nextKey = JSON.stringify([myReins, myReinsProvs, myReinsCat, myAutoBilling]);
          if (prevKey !== nextKey && !typing() && !dirty) {
            draw(myAccount(d, myPlans, myReins, myReinsProvs, myReinsCat, myAutoBilling));
          }
        });
        // fetch vendor plans in the background so an unreachable or slow vendor never blocks Account
        if (vendor && !(d && d.free)) {
          var prevPlans = JSON.stringify(myPlans);
          api('/plans', sig).then(function (pl) {
            if (!isCurrent()) return;
            myPlans = pl || [];
            if (JSON.stringify(myPlans) !== prevPlans && !typing() && !dirty) {
              draw(myAccount(d, myPlans, myReins, myReinsProvs, myReinsCat, myAutoBilling));
            }
          }).catch(function () {});
        }
      });
    } else if (eff.name === 'advanced') {
      // Switching into an Advanced sub-tab immediately replaces the previous
      // tab's DOM with a loading state so slow or failing requests (such as a
      // remote /catalog peek) never leave Keys duplicated under Catalog.
      if (switched) draw(advancedShell(eff.tab, advancedLoading(eff.tab)));
      if (eff.tab === 'data') {
        p = api('/account', sig).then(function (d) {
          if (!isCurrent()) return;
          var remote = !!(d && d.vendor && d.vendor !== d.self);
          draw(advancedShell('data', myData(d, remote ? 'loading' : '', { embedded: true })));
          if (remote) {
            api('/account?history=1', sig).then(function (full) {
              if (!isCurrent() || typing() || dirty) return;
              draw(advancedShell('data', myData(full, full && full.history_ok === false ? 'unreachable' : '', { embedded: true })));
            }).catch(function () {
              if (!isCurrent() || typing() || dirty) return;
              draw(advancedShell('data', myData(d, 'unreachable', { embedded: true })));
            });
          }
        }).catch(function (e) {
          if (!isCurrent()) return;
          draw(advancedShell('data', advancedError('data', e && e.message)));
        });
      } else if (eff.tab === 'keys') {
        // draw keys and account locally first; /inference can remote-peek the vendor's catalog
        p = Promise.all([
          api('/keys', sig),
          api('/account', sig).catch(function () { return null; }),
        ]).then(function (xs) {
          if (!isCurrent()) return;
          var keys = xs[0] || [];
          var acct = xs[1];
          var wantInf = keys.length > 0 || !!(acct && acct.lease);
          draw(advancedShell('keys', myKeys(keys, wantInf ? 'loading' : null, custMinted, acct, { embedded: true })));
          if (!wantInf) return;
          api('/inference', sig).then(function (cfg) {
            if (!isCurrent() || typing() || dirty) return;
            draw(advancedShell('keys', myKeys(keys, cfg, custMinted, acct, { embedded: true })));
          }).catch(function (e) {
            if (!isCurrent() || typing() || dirty) return;
            var state = (e && e.status === 404) ? null : 'unavailable';
            draw(advancedShell('keys', myKeys(keys, state, custMinted, acct, { embedded: true })));
          });
        }).catch(function (e) {
          if (!isCurrent()) return;
          draw(advancedShell('keys', advancedError('keys', e && e.message)));
        });
      } else {
        p = api('/catalog', sig).then(function (rows) {
          if (!isCurrent()) return;
          buyRows = rows || [];
          draw(advancedShell('catalog', buyCatalog(buyRows, buyFilter, { embedded: true })));
        }).catch(function (e) {
          if (!isCurrent()) return;
          draw(advancedShell('catalog', advancedError('catalog', e && e.message)));
        });
      }
    } else if (eff.name === 'payments') {
      p = api('/settings', sig).then(function (st) {
        if (!isCurrent()) return;
        st0 = st;
        return api('/plans?own=1', sig).then(function (pl) {
          if (!isCurrent()) return;
          return api('/log', sig).catch(function () { return []; }).then(function (lg) {
            if (!isCurrent()) return;
            return api('/providers', sig).catch(function () { return []; }).then(function (pv) {
              if (!isCurrent()) return;
              return api('/refunds-due', sig).catch(function () { return []; }).then(function (rd) {
                if (!isCurrent()) return;
                return api('/account', sig).catch(function () { return {}; }).then(function (me) {
                  if (!isCurrent()) return;
                  draw(payments(st, pl || [], lg || [], planEditing, pv || [], rd || [], me || {}, myReins));
                  probeReins(function (rn) {
                    draw(payments(st, pl || [], lg || [], planEditing, pv || [], rd || [], me || {}, rn));
                  });
                });
              });
            });
          });
        });
      });
    } else if (eff.name === 'data') {
      p = api('/data?days=' + encodeURIComponent(dataDays), sig).then(function (d) {
        if (!isCurrent()) return;
        draw(vendorData(d, dataDays));
      });
    } else if (eff.name === 'report') {
      p = api('/report?days=' + encodeURIComponent(reportDays), sig)
        .then(function (d) { if (!isCurrent()) return; draw(report(d, reportDays)); });
    } else if (eff.name === 'catalog') {
      p = api('/catalog?own=1', sig).then(function (rows) {
        if (!isCurrent()) return;
        catRows = rows || [];
        return api('/suggested', sig).catch(function () { return mySuggested; }).then(function (sg) {
          if (!isCurrent()) return;
          mySuggested = sg || mySuggested;
          return api('/brave', sig).catch(function () { return myBrave; }).then(function (bv) {
            if (!isCurrent()) return;
            myBrave = bv || myBrave;
            return Promise.all([
              api('/providers', sig).catch(function () { return null; }),
              api('/settings', sig).catch(function () { return null; }),
            ]).then(function (xs) {
              if (!isCurrent()) return;
              if (xs[0]) {
                myProvs = xs[0];
                myRouter = xs[0].some(function (p) { return p.kind === 'openrouter'; });
              }
              if (xs[1]) {
                st0 = xs[1];
                myDecProv = xs[1].decision_provider || '';
                myLeaseProv = xs[1].lease_provider || '';
              }
              draw(catalog(catRows, catFilter, myProvs, myDecProv, myLeaseProv));
            });
          });
        });
      });
    } else if (eff.name === 'accounts') {
      p = api('/accounts', sig).then(function (rows) {
        if (!isCurrent()) return;
        draw(accounts(rows || [], acctSearch));
      });
    } else if (eff.name === 'account') {
      // a ship with no account is a 404, and the view draws anyway
      p = api('/accounts/' + seg(eff.ship), sig).catch(function () { return null; })
        .then(function (d) { if (!isCurrent()) return; draw(account(eff.ship, d, minted)); });
    } else {
      p = api('/providers', sig).then(function (rows) {
        if (!isCurrent()) return;
        var list = rows || [];
        draw(providers(list, tests, editing, myReins));
        probeReins(function (rn) { draw(providers(list, tests, editing, rn)); });
      });
    }
    // a checkout's last word outlives the redraw that follows it
    p.then(function () {
      if (!isCurrent()) return;
      if (held) { statusEl.innerHTML = held[0]; statusEl.className = held[1]; } else say('');
      held = null;
    }).catch(function (e) {
      if (!isCurrent()) return;
      say(String(e.message || e), true);
    });
  }
  // a write answers before the writer applies, so the refetch waits
  function later() { setTimeout(refresh, 400); }
  // poll a check until an asynchronous writer op has landed (up to ~3s)
  function waitUntil(check, tries) {
    var left = tries === undefined ? 12 : tries;
    return Promise.resolve().then(check).then(function (val) {
      if (val) return val;
      if (left <= 0) return null;
      return new Promise(function (res) { setTimeout(res, 250); }).then(function () {
        return waitUntil(check, left - 1);
      });
    });
  }

  function providerForm() {
    function val(id) { var el = document.getElementById(id); return el ? el.value.trim() : ''; }
    var kindEl = view.querySelector('#provider-form input[name="kind"]:checked');
    var kind = kindEl ? kindEl.value : 'openai-compatible';
    var body = {
      id: val('p-id'), name: val('p-name'),
      kind: kind,
      base_url: kind === 'reins' ? '' : val('p-url'),
    };
    if (kind === 'reins') {
      body.host = val('p-rhost');
      body.account = val('p-racct');
      body.api_key = '';
      body.provisioning_key = '';
    } else if (kind === 'decisions') {
      body.api_key = val('p-key');
      body.provisioning_key = '';
      body.model = val('p-dmodel');
    } else {
      // a blank secret means keep, which is exactly what an untouched
      // field sends; on a fresh row it means there is none yet
      body.api_key = val('p-key');
      body.provisioning_key = val('p-pkey');
    }
    return body;
  }
  // the catalog rows as edited: the two price inputs are dollars, the
  // ship stores microdollars
  function readCatalog() {
    var bad = null;
    view.querySelectorAll('[data-row]').forEach(function (el) {
      var row = catRows.filter(function (r) { return r.id === el.dataset.row; })[0];
      if (!row) return;
      var f = el.dataset.field;
      if (f === 'enabled') row.enabled = el.checked;
      else if (f === 'tags') row.tags = el.value.split(',').map(function (t) { return t.trim(); }).filter(Boolean);
      else {
        var n = micro(el.value);
        if (n === null || n < 0) { bad = row.id + ' ' + f + ': not a price'; return; }
        row[f] = n;
      }
    });
    return bad;
  }

  view.addEventListener('input', function (ev) {
    var el = ev.target;
    // the switches and prices typed so far go into catRows before the
    // table is drawn again from it
    if (el.id === 'cat-filter') { readCatalog(); catFilter = el.value; view.innerHTML = catalog(catRows, catFilter, myProvs, myDecProv, myLeaseProv); var f = document.getElementById('cat-filter'); if (f) { f.focus(); f.setSelectionRange(f.value.length, f.value.length); } }
    else if (el.id === 'buy-filter') {
      buyFilter = el.value;
      var advBody = document.getElementById('advanced-body');
      if (advBody && advBody.dataset.advancedTab === 'catalog') {
        advBody.innerHTML = buyCatalog(buyRows, buyFilter, { embedded: true });
      } else {
        view.innerHTML = advancedShell('catalog', buyCatalog(buyRows, buyFilter, { embedded: true }));
      }
      var bf = document.getElementById('buy-filter');
      if (bf) { bf.focus(); bf.setSelectionRange(bf.value.length, bf.value.length); }
    }
    else if (el.id === 'acct-search') { acctSearch = el.value; }
    if (el.dataset.tier) sgDraft.tiers[el.dataset.tier] = el.value;
    if (el.dataset.pick) pickList(el);
  });
  // the model boxes: open on focus, arrows move, Enter or a click takes
  // the model, Escape or leaving closes
  view.addEventListener('focusin', function (ev) { if (ev.target.dataset && ev.target.dataset.pick) pickList(ev.target); });
  view.addEventListener('focusout', function (ev) { if (ev.target.dataset && ev.target.dataset.pick) pickClose(ev.target); });
  view.addEventListener('keydown', function (ev) {
    var el = ev.target;
    if (!el.dataset || !el.dataset.pick) return;
    var list = document.getElementById(el.id + '-list');
    if (!list) return;
    if (ev.key === 'Escape') { pickClose(el); return; }
    if (list.hidden && (ev.key === 'ArrowDown' || ev.key === 'ArrowUp')) list = pickList(el);
    var items = Array.prototype.slice.call(list.querySelectorAll('li[data-pick-id]'));
    var at = items.findIndex(function (li) { return li.classList.contains('on'); });
    if (ev.key === 'ArrowDown' || ev.key === 'ArrowUp') {
      ev.preventDefault();
      if (!items.length) return;
      var next = ev.key === 'ArrowDown' ? Math.min(items.length - 1, at + 1) : Math.max(0, at - 1);
      // the highlight is the screen reader's too: the box names the option
      items.forEach(function (li, i) { li.classList.toggle('on', i === next); li.setAttribute('aria-selected', String(i === next)); });
      el.setAttribute('aria-activedescendant', items[next].id);
      items[next].scrollIntoView({ block: 'nearest' });
    } else if (ev.key === 'Enter' && !list.hidden && at >= 0) {
      ev.preventDefault();
      el.value = items[at].dataset.pickId;
      if (el.dataset.tier) sgDraft.tiers[el.dataset.tier] = el.value;
      pickClose(el);
    }
  });
  // mousedown, not click: a click lands after the box has lost focus and
  // closed its list
  view.addEventListener('mousedown', function (ev) {
    var li = ev.target.closest && ev.target.closest('li[data-pick-id]');
    if (!li) return;
    ev.preventDefault();
    var input = document.getElementById(li.parentNode.id.replace(/-list$/, ''));
    if (!input) return;
    input.value = li.dataset.pickId;
    if (input.dataset.tier) sgDraft.tiers[input.dataset.tier] = input.value;
    pickClose(input);
  });
  view.addEventListener('change', function (ev) {
    if (ev.target.dataset && ev.target.dataset.feature) sgDraft.features[ev.target.dataset.feature] = ev.target.value;
    if (ev.target.dataset && ev.target.dataset.decisionProvider) sgDraft.decision_provider = ev.target.value;
    if (ev.target.name === 'kind') {
      var val = ev.target.value;
      var box = document.getElementById('p-prov');
      var urlWrap = document.getElementById('p-url-wrap');
      var urlEl = document.getElementById('p-url');
      var keyWrap = document.getElementById('p-key-wrap');
      var dmWrap = document.getElementById('p-dmodel-wrap');
      var rhWrap = document.getElementById('p-rhost-wrap');
      var raWrap = document.getElementById('p-racct-wrap');
      if (box) box.hidden = val !== 'openrouter';
      if (urlWrap) urlWrap.hidden = val === 'reins';
      if (urlEl) urlEl.placeholder = val === 'decisions' ? 'https://host/alpha/decisions or .../v1' : '';
      if (keyWrap) keyWrap.hidden = val === 'reins';
      if (dmWrap) dmWrap.hidden = val !== 'decisions';
      if (rhWrap) rhWrap.hidden = val !== 'reins';
      if (raWrap) raWrap.hidden = val !== 'reins';
      if (val === 'reins' && !editing) {
        var idEl = document.getElementById('p-id');
        var nmEl = document.getElementById('p-name');
        if (idEl && !idEl.value.trim()) idEl.value = 'reins';
        if (nmEl && !nmEl.value.trim()) nmEl.value = 'Reins';
      }
    } else if (ev.target.id === 'acct-search') {
      refresh();
    } else if (ev.target.id === 'ab-rep-interval') {
      var dw = document.getElementById('ab-rep-days-wrap');
      if (dw) dw.hidden = ev.target.value !== 'custom';
    } else if (ev.target.id === 'ab-rep-mode') {
      var lbl = view.querySelector('label[for="ab-rep-amount"]');
      if (lbl) lbl.textContent = ev.target.value === 'top_to' ? 'Target balance ($)' : 'Credit amount ($)';
    }
  });

  view.addEventListener('click', function (ev) {
    var b = ev.target.closest('button');
    if (!b) return;
    var d = b.dataset;
    if (d.test) {
      say('testing ' + d.test);
      post('/providers/' + seg(d.test) + '/test', {}).then(function (r) {
        tests[d.test] = { text: r.status + ' · ' + (r.model || '') + ' · ' + (r.text || '') , bad: r.status !== 200 };
        refresh();
      }).catch(function (e) { tests[d.test] = { text: e.message, bad: true }; refresh(); });
    } else if (d['import']) {
      say('importing from ' + d['import']);
      post('/providers/' + seg(d['import']) + '/import').then(function (r) {
        tests[d['import']] = { text: r.note ? r.note : ('added ' + r.added + ', all switched off: switch on what you sell under Catalog' +
          (r.zdr ? '; ' + r.zdr + ' keep no data (ZDR)' : '') + (r.transcription ? '; ' + r.transcription + ' speech to text' : '')), bad: false };
        refresh();
      }).catch(function (e) { tests[d['import']] = { text: e.message, bad: true }; refresh(); });
    } else if (d.edit) {
      editing = d.edit; refresh();
    } else if (d.cancelEdit) {
      editing = null; refresh();
    } else if (d.drop) {
      if (!confirm('Delete the provider "' + d.drop + '"? Its catalog rows are deleted with it.')) return;
      api('/providers/' + seg(d.drop), { method: 'DELETE' }).then(later).catch(function (e) { say(e.message, true); });
    } else if (d.saveProvider !== undefined) {
      var body = providerForm();
      if (!body.id) { say('id: 1 to 64 bytes', true); return; }
      var was = editing;
      var call = was ? post('/providers/' + seg(was), body, 'PUT') : post('/providers', body);
      editing = null;
      call.then(function () { say('saved'); later(); })
        .catch(function (e) { editing = was; say(e.message, true); refresh(); });
    } else if (d.saveCatalog) {
      var bad = readCatalog();
      if (bad) { say(bad, true); return; }
      post('/catalog', catRows, 'PUT').then(function () { say('catalog saved'); })
        .catch(function (e) { say(e.message, true); refresh(); });
    } else if (d.credit || d.refund) {
      var ship = route(location.hash).ship;
      var which = d.credit ? 'credit' : 'refund';
      var amount = micro(document.getElementById(d.credit ? 'c-amount' : 'r-amount').value);
      var note = document.getElementById(d.credit ? 'c-note' : 'r-note').value;
      if (!amount || amount <= 0) { say('amount: dollars above zero', true); return; }
      post('/accounts/' + seg(ship) + '/' + which, { amount: amount, note: note })
        .then(function () { say(which + ' of $' + dollars(amount)); later(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.mint) {
      var who = route(location.hash).ship;
      var name = document.getElementById('k-name').value.trim();
      if (!name) { say('name: 1 to 200 bytes', true); return; }
      post('/accounts/' + seg(who) + '/keys', { name: name })
        .then(function (k) { minted = k; refresh(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.dismiss) {
      // one Done button serves both halves: the owner's mint and the
      // customer's fetched key
      minted = null; custMinted = null; refresh();
    } else if (d.revoke) {
      if (!confirm('Revoke "' + d.name + '"? Its next request is refused.')) return;
      var s = route(location.hash).ship;
      api('/accounts/' + seg(s) + '/keys/' + seg(d.revoke), { method: 'DELETE' })
        .then(later).catch(function (e) { say(e.message, true); });
    } else if (d.open) {
      var want = document.getElementById('acct-open').value.trim();
      if (!want) { say('ship: not an @p', true); return; }
      location.hash = '#accounts/' + (want.charAt(0) === '~' ? want : '~' + want);
    } else if (d.close) {
      var c = route(location.hash).ship;
      if (!confirm('Close ' + c + '? Every key is revoked and the ledger is kept.')) return;
      post('/accounts/' + seg(c) + '/close').then(later).catch(function (e) { say(e.message, true); });
    } else if (d.setVendor) {
      var v = normalizeShipInput(document.getElementById('v-ship').value);
      say('setting the vendor');
      myPlans = [];
      myAutoBilling = null;
      liveBalancePromise = null;
      liveBalanceVendor = '';
      manualRefreshSeq++;
      manualBalanceRefreshing = false;
      lastAutoBalanceRefreshAt = 0;
      autoRefreshCooldownMs = 30000;
      post('/vendor', { ship: v }, 'PUT').then(function () { dirty = false; boot(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.resetVendor) {
      say('resetting to default vendor ' + DEFAULT_VENDOR);
      myPlans = [];
      myAutoBilling = null;
      liveBalancePromise = null;
      liveBalanceVendor = '';
      manualRefreshSeq++;
      manualBalanceRefreshing = false;
      lastAutoBalanceRefreshAt = 0;
      autoRefreshCooldownMs = 30000;
      post('/vendor', { reset: true }, 'PUT').then(function () { dirty = false; boot(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.saveAutobill) {
      var gVal = function (id) { var el = document.getElementById(id); return el ? el.value.trim() : ''; };
      var gChk = function (id) { var el = document.getElementById(id); return !!(el && el.checked); };
      var tThr = micro(gVal('ab-topup-threshold'));
      var tAmt = micro(gVal('ab-topup-amount'));
      var tCd = Number(gVal('ab-topup-cooldown'));
      var rInt = gVal('ab-rep-interval') || 'monthly';
      var rDays = rInt === 'weekly' ? 7 : (rInt === 'monthly' ? 30 : Number(gVal('ab-rep-days')));
      var rAmt = micro(gVal('ab-rep-amount'));
      var cSingle = micro(gVal('ab-cap-single'));
      var cDaily = micro(gVal('ab-cap-daily'));
      var cDailyCnt = Number(gVal('ab-cap-daily-cnt'));
      var cMon = micro(gVal('ab-cap-monthly'));
      var cMonCnt = Number(gVal('ab-cap-monthly-cnt'));
      var cFails = Number(gVal('ab-cap-fails'));
      if (tThr === null || tAmt === null || rAmt === null || cSingle === null || cDaily === null || cMon === null) {
        say('enter valid dollar amounts for automated billing rules and caps', true);
        return;
      }
      var abBody = {
        auto_topup: {
          enabled: gChk('ab-topup-on'),
          threshold_micro: tThr,
          amount_micro: tAmt,
          cooldown_minutes: Math.round(tCd),
        },
        replenish: {
          enabled: gChk('ab-rep-on'),
          mode: gVal('ab-rep-mode') || 'fixed',
          interval: rInt,
          interval_days: Math.round(rDays),
          amount_micro: rAmt,
          pause_when_subscribed: gChk('ab-rep-pws'),
        },
        caps: {
          max_single_micro: cSingle,
          max_daily_micro: cDaily,
          max_daily_count: Math.round(cDailyCnt),
          max_monthly_micro: cMon,
          max_monthly_count: Math.round(cMonCnt),
          max_consecutive_failures: Math.round(cFails),
        },
      };
      say('saving automated billing rules');
      post('/auto-billing', abBody, 'PUT').then(function (res) {
        dirty = false;
        myAutoBilling = Object.assign({}, myAutoBilling || {}, res);
        say('automated billing rules saved');
        later();
      }).catch(function (e) { say(e.message, true); });
    } else if (d.pauseAutobill) {
      say('pausing automated billing');
      post('/auto-billing/pause', { reason: 'paused by owner' }).then(function (res) {
        dirty = false;
        if (myAutoBilling && res && res.state) myAutoBilling.state = res.state;
        say('automated billing paused');
        later();
      }).catch(function (e) { say(e.message, true); });
    } else if (d.resumeAutobill) {
      say('resuming automated billing');
      post('/auto-billing/resume', {}).then(function (res) {
        dirty = false;
        if (myAutoBilling && res && res.state) myAutoBilling.state = res.state;
        say('automated billing resumed');
        later();
      }).catch(function (e) { say(e.message, true); });
    } else if (d.runAutobill) {
      say('checking automated billing rules');
      post('/auto-billing/run', {}).then(function (res) {
        dirty = false;
        if (res && res.state && myAutoBilling) myAutoBilling.state = res.state;
        if (res && res.ran && res.result && res.result.status === 'paid') {
          say('Automated charge succeeded ($' + dollars(res.result.credited || 0) + ')');
        } else if (res && res.error) {
          say(res.error, true);
        } else {
          say((res && res.decision && res.decision.reason) || 'Checked automated billing rules');
        }
        later();
      }).catch(function (e) { say(e.message, true); });
    } else if (d.saveSuggested) {
      var sgTiers = {}, sgFeatures = {};
      view.querySelectorAll('[data-tier]').forEach(function (el) { sgTiers[el.dataset.tier] = el.value.trim(); });
      view.querySelectorAll('select[data-feature]').forEach(function (el) { sgFeatures[el.dataset.feature] = el.value; });
      var dpEl = document.getElementById('tier-decision-provider');
      var dpVal = dpEl ? dpEl.value : null;
      var dpChanged = dpVal !== null && dpVal !== myDecProv;
      var stopSave = busy('Saving your customers\' AI');
      post('/suggested', { tiers: sgTiers, features: sgFeatures }, 'PUT').then(function () {
        if (!dpChanged) return;
        // always read fresh settings before PUT so a failed or stale Catalog
        // load can never overwrite payment settings with defaults
        return api('/settings').then(function (st) {
          st0 = st;
          return saveSettings({ decision_provider: dpVal });
        }).then(function (st) {
          if (st) st0 = st;
          myDecProv = dpVal;
        }).catch(function (e) {
          throw new Error('Tiers saved, but decision provider failed: ' + (e.message || e));
        });
      }).then(function () {
        stopSave();
        sgDraft = { tiers: {}, features: {}, decision_provider: undefined };
        say('Suggestion saved; customer ships pick it up within five minutes');
        held = [statusEl.innerHTML, statusEl.className];
        later();
      }).catch(function (e) { stopSave(); say(e.message, true); });
    } else if (d.saveBraveCost) {
      var bc = Number((document.getElementById('brave-cost') || {}).value);
      if (!(bc >= 0)) { say('price: dollars per 1,000 searches', true); return; }
      post('/brave', { cost: Math.round(bc * 1000) }, 'PUT')
        .then(function () { say('Brave price saved'); later(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.saveBrave || d.clearBrave) {
      var bk = document.getElementById('brave-key');
      var braveBody = d.clearBrave ? { key: null } : { key: bk ? bk.value.trim() : '' };
      if (!d.clearBrave && !braveBody.key) { say('paste a Brave API key first', true); return; }
      var stopBrave = busy(d.clearBrave ? 'Removing the Brave key' : 'Saving the Brave key');
      post('/brave', braveBody, 'PUT').then(function () {
        stopBrave();
        say(d.clearBrave ? 'Brave key removed; your customers\' searches stop' : 'Brave key saved; your customers\' apps search through it');
        held = [statusEl.innerHTML, statusEl.className];
        later();
      }).catch(function (e) { stopBrave(); say(e.message, true); });
    } else if (d.dismissCheckout) {
      activeCheckout = null;
      syncCheckoutBox(false);
    } else if (d.cancelCheckout) {
      cancelCheckout(d.cancelCheckout, b);
    } else if (d.retryAdvanced) {
      lastViewKey = '';
      refresh();
    } else if (d.refreshView) {
      refreshBalanceLive({ silent: false });
    } else if (d.quickTopup) {
      var qamt = Number(d.quickTopup || 0);
      var qRailEl = view.querySelector('input[name="rail"]:checked');
      var qRail = qRailEl ? qRailEl.value : 'stripe';
      if (!qamt || qamt <= 0) { say('amount: dollars above zero', true); return; }
      if (qRail === 'stored-card') {
        if (armedPreset && armedPreset.amt === qamt && armedPreset.btn === b) {
          clearArmedPreset();
          startInSituTopup(qamt, b);
        } else {
          clearArmedPreset();
          armedPreset = { amt: qamt, btn: b };
          b.classList.add('armed');
          b.textContent = 'Charge $' + dollars(qamt, 0) + '?';
          say('Click again to charge $' + dollars(qamt, 0) + ' to your saved card');
        }
      } else {
        clearArmedPreset();
        startCheckout({ rail: qRail, amount: qamt }, b);
      }
    } else if (d.topup) {
      clearArmedPreset();
      var amount = micro(document.getElementById('t-amount').value);
      var railEl = view.querySelector('input[name="rail"]:checked');
      var railVal = railEl ? railEl.value : 'stripe';
      if (!amount || amount <= 0) { say('amount: dollars above zero', true); return; }
      if (railVal === 'stored-card') startInSituTopup(amount, b);
      else startCheckout({ rail: railVal, amount: amount }, b);
    } else if (d.myMint) {
      var mn = document.getElementById('my-k-name').value.trim();
      if (!mn) { say('name: 1 to 200 bytes', true); return; }
      say('asking the vendor for a key');
      post('/keys', { name: mn }).then(function (k) {
        if (k.secret) { custMinted = k; say(''); } else say('the key is on its way; it will show here');
        refresh();
      }).catch(function (e) { say(e.message, true); });
    } else if (d.dropKey) {
      if (!confirm('Revoke "' + d.name + '"? Its next request is refused.')) return;
      api('/keys/' + seg(d.dropKey), { method: 'DELETE' })
        .then(later).catch(function (e) { say(e.message, true); });
    } else if (d.dataDays) {
      dataDays = Number(d.dataDays) || 30;
      refresh();
    } else if (d.days) {
      reportDays = Number(d.days) || 30;
      refresh();
    } else if (d.takeLease) {
      say('asking the vendor for a lease');
      // the card draws from the stored view, so the vendor is read
      // once more before the redraw
      post('/lease').then(function (r) {
        var pending = r && r.pending;
        return api('/account?fresh=1').catch(function () { return null; }).then(function () {
          say(pending ? 'asked; the vendor is still answering' : 'lease in hand'); refresh();
        });
      }).catch(function (e) { say(e.message, true); refresh(); });
    } else if (d.dropMyLease) {
      if (!confirm('Drop the lease? The provider key is deleted and clients fall back to the proxy.')) return;
      api('/lease', { method: 'DELETE' }).then(function () {
        return api('/account?fresh=1').catch(function () { return null; });
      }).then(function () { say('dropped'); refresh(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.saveStripe) {
      // a blank secret keeps what the ship holds, which is what an
      // untouched field sends
      var modeEl = view.querySelector('input[name="st-mode"]:checked');
      var pubEl = document.getElementById('st-pub');
      saveSettings({
        stripe_key: document.getElementById('st-key').value.trim(),
        stripe_webhook_secret: document.getElementById('st-hook').value.trim(),
        mode: modeEl ? modeEl.value : ((st0 || {}).mode || 'stub'),
        public_url: pubEl ? pubEl.value.trim() : ((st0 || {}).public_url || ''),
      }).then(function () { say('saved'); later(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.refundDone) {
      post('/refunds-due/done', { id: d.refundDone })
        .then(function () { say('marked refunded'); refresh(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.saveBtcpay) {
      saveSettings({
        btcpay_url: document.getElementById('bt-url').value.trim(),
        btcpay_store: document.getElementById('bt-store').value.trim(),
        btcpay_key: document.getElementById('bt-key').value.trim(),
        btcpay_webhook_secret: document.getElementById('bt-hook').value.trim(),
      }).then(function () { say('saved'); later(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.addReins) {
      say('adding Reins provider');
      api('/providers').catch(function () { return []; }).then(function (provs) {
        var list = provs || [];
        var existing = list.filter(function (p) { return p.kind === 'reins'; })[0];
        var pid = existing ? existing.id : 'reins';
        var taken = function (id) { return list.some(function (p) { return p.id === id; }); };
        if (!existing && taken(pid)) {
          pid = 'reins-local';
          for (var n = 2; taken(pid); n++) pid = 'reins-' + n;
        }
        var ensure = existing
          ? Promise.resolve()
          : post('/providers', { id: pid, name: 'Reins', kind: 'reins' }).then(function () {
            return waitUntil(function () {
              return api('/providers').then(function (ps) {
                return (ps || []).some(function (x) { return x.id === pid; });
              }).catch(function () { return false; });
            });
          });
        return ensure.then(function () {
          say('importing models from Reins');
          return post('/providers/' + seg(pid) + '/import').then(function (r) {
            tests[pid] = { text: 'added ' + r.added + ', all switched off: switch on what you use under Catalog', bad: false };
            say('Reins added, ' + r.added + ' models imported');
          }).catch(function (e) {
            tests[pid] = { text: 'provider added; ' + (e.message || e), bad: true };
            say('Reins added (' + (e.message || e) + ')', true);
          });
        });
      }).then(later).catch(function (e) { say(e.message, true); });
    } else if (d.useReins) {
      say('setting up Reins models for this ship');
      var pid = 'reins';
      api('/account').then(function (acct) {
        var self = (acct && acct.self) || '';
        var vend = (acct && acct.vendor) || '';
        if (vend && self && vend !== self) {
          if (!confirm('Switch this ship\'s vendor from ' + vend + ' to ' + self + ' and use Reins models for your own inference?')) {
            say('');
            return null;
          }
        }
        return Promise.all([
          api('/providers'),
          api('/catalog?own=1'),
        ]).then(function (xs) {
          var provs = xs[0] || [];
          var catBefore = xs[1] || [];
          var existing = provs.filter(function (p) { return p.kind === 'reins'; })[0];
          var taken = function (id) { return provs.some(function (p) { return p.id === id; }); };
          if (existing) {
            pid = existing.id;
          } else if (taken(pid)) {
            pid = 'reins-local';
            for (var n = 2; taken(pid); n++) pid = 'reins-' + n;
          }
          var beforeIds = {};
          var hadEnabled = false;
          catBefore.forEach(function (r) {
            if (r.provider === pid) {
              beforeIds[r.id] = true;
              if (r.enabled) hadEnabled = true;
            }
          });
          var ensure = existing
            ? Promise.resolve()
            : post('/providers', { id: pid, name: 'Reins', kind: 'reins' }).then(function () {
              return waitUntil(function () {
                return api('/providers').then(function (ps) {
                  return (ps || []).some(function (x) { return x.id === pid; });
                }).catch(function () { return false; });
              });
            });
          return ensure.then(function () {
            say('importing models from Reins');
            return post('/providers/' + seg(pid) + '/import');
          }).then(function (imp) {
            var expectNew = (imp && imp.added) || 0;
            return waitUntil(function () {
              return api('/catalog?own=1').then(function (cat) {
                var rows = cat || [];
                var count = rows.filter(function (r) { return r.provider === pid; }).length;
                if (expectNew > 0 && count < Object.keys(beforeIds).length + expectNew) return null;
                return rows;
              });
            }).then(function (rows) {
              return rows || api('/catalog?own=1');
            });
          }).then(function (cat) {
            var rows = cat || [];
            var changed = false;
            var enabledIds = [];
            rows.forEach(function (r) {
              if (r.provider === pid) {
                // enable newly imported rows, or all rows if none were enabled yet;
                // leave rows the owner already switched off alone
                if (!r.enabled && (!beforeIds[r.id] || !hadEnabled)) {
                  r.enabled = true;
                  changed = true;
                }
                if (r.enabled) enabledIds.push(r.id);
              }
            });
            if (!enabledIds.length) throw new Error('no Reins models available to enable');
            var saveCat = changed
              ? post('/catalog', rows, 'PUT').then(function () {
                return waitUntil(function () {
                  return api('/catalog?own=1').then(function (c2) {
                    var on = {};
                    (c2 || []).forEach(function (x) { if (x.enabled) on[x.id] = true; });
                    return enabledIds.every(function (id) { return on[id]; });
                  }).catch(function () { return false; });
                });
              })
              : Promise.resolve();
            return saveCat.then(function () { return enabledIds; });
          });
        }).then(function (enabledIds) {
          return api('/suggested').catch(function () { return { tiers: {}, features: {} }; }).then(function (sg) {
            var tiers = Object.assign({}, (sg && sg.tiers) || {});
            var feats = Object.assign({}, (sg && sg.features) || {});
            if (!tiers.frontier) {
              var pick = ['claude-code/claude-opus-5-5', 'claude-code/claude-sonnet-5-5', 'claude-code/default']
                .filter(function (id) { return enabledIds.indexOf(id) >= 0; })[0] || enabledIds[0];
              tiers.frontier = pick;
              return post('/suggested', { tiers: tiers, features: feats }, 'PUT');
            }
            return null;
          });
        }).then(function () {
          return api('/settings').then(function (st) {
            st0 = st;
            return saveSettings({ own_free: true });
          });
        }).then(function () {
          var switched = !!(self && vend !== self);
          var setV = switched ? post('/vendor', { ship: self }, 'PUT') : Promise.resolve();
          return setV.then(function () {
            // always mint when switching vendor (matching useThisShip), else only when no key exists
            if (switched) {
              say('minting an inference key from this ship');
              return post('/keys', { name: 'reins' });
            }
            return api('/keys').catch(function () { return []; }).then(function (ks) {
              if (ks && ks.length) return null;
              say('minting an inference key');
              return post('/keys', { name: 'reins' });
            });
          });
        }).then(function () {
          say('Reins models are active for this ship');
          later();
        });
      }).catch(function (e) { say(e.message || String(e), true); refresh(); });
    } else if (d.useThisShip) {
      // the vendor first, then a key minted by it: a key from the old
      // vendor does not work on this ship's own proxy
      say('setting this ship as its own vendor');
      post('/vendor', { ship: d.useThisShip }, 'PUT').then(function () {
        say('minting a key from this ship');
        return post('/keys', { name: 'this ship' });
      }).then(function () { say('this ship is its own vendor, with a key of its own'); refresh(); })
        .catch(function (e) { say(e.message, true); refresh(); });
    } else if (d.saveOwn) {
      var of = document.getElementById('own-free');
      saveSettings({ own_free: !!(of && of.checked) })
        .then(function () { say('saved'); later(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.saveLease) {
      var lp = document.getElementById('ls-prov');
      saveSettings({ lease_provider: lp ? lp.value : '' })
        .then(function () { say('saved'); later(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.leaseLive) {
      var ls2 = route(location.hash).ship;
      say('reading the key from the provider');
      api('/accounts/' + seg(ls2) + '/lease/live').then(function (r) {
        r.at = new Date().toISOString();
        liveLease[ls2] = r; say('read'); refresh();
      }).catch(function (e) { liveLease[ls2] = { error: e.message, at: new Date().toISOString() }; say(e.message, true); refresh(); });
    } else if (d.reconcile) {
      var rs = route(location.hash).ship;
      say('reading the key upstream');
      post('/accounts/' + seg(rs) + '/reconcile').then(function (r) {
        say(r.ok ? ('reconciled' + (r.why ? ': ' + r.why : '')) : r.why, !r.ok);
        later();
      }).catch(function (e) { say(e.message, true); });
    } else if (d.dropLease) {
      var ds = route(location.hash).ship;
      if (!confirm('Drop the lease on ' + ds + '? The provider key is deleted.')) return;
      api('/accounts/' + seg(ds) + '/lease', { method: 'DELETE' })
        .then(later).catch(function (e) { say(e.message, true); });
    } else if (d.planEdit) {
      planEditing = d.planEdit; refresh();
    } else if (d.planCancel) {
      planEditing = null; refresh();
    } else if (d.planSave !== undefined) {
      var kindEl = view.querySelector('#plan-form input[name="plan-kind"]:checked');
      var body = {
        id: document.getElementById('pl-id').value.trim(),
        name: document.getElementById('pl-name').value.trim(),
        kind: kindEl ? kindEl.value : 'topup',
        price: micro(document.getElementById('pl-price').value),
        credit: micro(document.getElementById('pl-credit').value),
        interval: document.getElementById('pl-interval').value,
      };
      if (!body.id) { say('id: 1 to 64 bytes', true); return; }
      if (!body.price || !body.credit) { say('price and credit: dollars above zero', true); return; }
      var was = planEditing;
      var call = was ? post('/plans/' + seg(was), body, 'PUT') : post('/plans', body);
      planEditing = null;
      call.then(function () { say('saved'); later(); })
        .catch(function (e) { planEditing = was; say(e.message, true); refresh(); });
    } else if (d.planDrop) {
      if (!confirm('Delete the plan "' + d.planDrop + '"?')) return;
      api('/plans/' + seg(d.planDrop), { method: 'DELETE' })
        .then(later).catch(function (e) { say(e.message, true); });
    } else if (d.planStripe) {
      say('making the product and the price on Stripe');
      post('/plans/' + seg(d.planStripe) + '/stripe')
        .then(function (p) { say('price ' + p.stripe_price); later(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.buy) {
      var plan = myPlans.filter(function (p) { return p.id === d.buy; })[0] || {};
      var buyRailEl = view.querySelector('input[name="rail"]:checked');
      var buyRail = buyRailEl ? buyRailEl.value : 'stripe';
      if (plan.kind === 'subscription' && buyRail === 'btcpay') {
        say('subscriptions are card only; choose Card to subscribe', true);
        return;
      }
      if (buyRail === 'stored-card') {
        if (plan.kind === 'topup' && plan.price > 0 && Number(plan.price) === Number(plan.credit)) {
          startInSituTopup(Number(plan.price), b);
          return;
        }
        buyRail = 'stripe';
      }
      startCheckout({ rail: buyRail, plan: d.buy }, b, { planName: plan.name || d.buy, amount: Number(plan.price || 0) });
    } else if (d.cancelSub) {
      if (!confirm('Cancel the subscription at the end of the period?')) return;
      post('/cancel-subscription').then(function () { say('asked the vendor to cancel'); later(); })
        .catch(function (e) { say(e.message, true); });
    } else if (d.clearSub) {
      var cs = route(location.hash).ship;
      if (!confirm('Clear the subscription on ' + cs + '? Only do this when Stripe says it is gone.')) return;
      post('/accounts/' + seg(cs) + '/clear-subscription')
        .then(later).catch(function (e) { say(e.message, true); });
    } else if (d.copyInference) {
      var pre = document.getElementById('inference');
      if (pre && navigator.clipboard) {
        navigator.clipboard.writeText(pre.textContent).then(function () { say('copied'); },
          function () { say('could not copy', true); });
      } else if (pre) {
        var sel = window.getSelection();
        var rg = document.createRange();
        rg.selectNodeContents(pre);
        sel.removeAllRanges();
        sel.addRange(rg);
        say('selected');
      }
    }
  });

  window.addEventListener('hashchange', refresh);
  // an edit not yet saved holds every automatic redraw off: coming back
  // to the tab, the minute's refresh and the beacon. A save, or moving
  // to another view, redraws and clears it.
  var dirty = false;
  function idle() { return !document.hidden && !typing() && !dirty; }
  view.addEventListener('change', function (ev) { if (!/filter|search/.test(ev.target.id || '')) dirty = true; });
  document.addEventListener('visibilitychange', function () { if (idle()) refresh(); });

  // ---- the beacon stream, read raw (the initial event is named "old
  // /rev", which EventSource cannot subscribe to; it carries the current
  // rev, so a bump missed while nobody watched shows as a difference) ----
  var timer = null;
  // a re-render replaces the forms and the inline price inputs, so a
  // bump waits while one of them has focus; the next bump after blur
  // refreshes
  function typing() {
    var el = document.activeElement;
    return !!(el && (el.tagName === 'TEXTAREA' || el.tagName === 'INPUT') && view.contains(el));
  }
  function bumped() {
    if (wakeCheckoutPoll) wakeCheckoutPoll();
    if (!idle()) return;
    clearTimeout(timer);
    timer = setTimeout(function () { if (idle()) refresh(); }, 300);
  }
  async function stream() {
    for (;;) {
      if (document.hidden) { await new Promise(function (r) { setTimeout(r, 1000); }); continue; }
      try {
        var resp = await fetch(KEEP, { headers: { Accept: 'text/event-stream' } });
        if (!resp.ok) {
          say('live updates off', true);
          await new Promise(function (r) { setTimeout(r, 30000); });
          continue;
        }
        var rd = resp.body.getReader();
        var dec = new TextDecoder();
        var buf = '';
        for (;;) {
          var chunk = await rd.read();
          if (chunk.done) break;
          buf += dec.decode(chunk.value, { stream: true });
          var evs = buf.split('\n\n');
          buf = evs.pop();
          evs.forEach(function (ev) {
            if (document.hidden) return;
            var parsed = sseEvent(ev);
            var name = parsed.name, data = parsed.data;
            if (!name || name.slice(-4) !== '/rev') return;
            if (name.indexOf('old') === 0) { if (lastRev !== null && data && data !== lastRev) bumped(); lastRev = data; return; }
            lastRev = data;
            bumped();
          });
        }
      } catch (e) { /* the stream severed: reconnect below */ }
      await new Promise(function (r) { setTimeout(r, 3000); });
    }
  }
  // ---- which mode the page opens in ----
  // This browser's last choice wins. With no choice yet, a ship with a
  // provider configured is running a service and opens in provider
  // mode; every other ship is a customer and opens on its account.
  function storedMode() {
    try { return localStorage.getItem('armillary.provider'); } catch (e) { return null; }
  }
  function setMode(on) {
    providerMode = !!on;
    try { localStorage.setItem('armillary.provider', on ? '1' : '0'); } catch (e) { /* a private window */ }
    applyMode();
    refresh();
  }
  function applyMode() {
    document.getElementById('nav-vendor').hidden = !providerMode;
    document.getElementById('admin-note').hidden = !providerMode;
    var b = document.getElementById('mode');
    b.className = 'mode' + (providerMode ? ' on' : '');
    b.textContent = providerMode ? 'Provider mode: on' : 'Provider mode';
    b.setAttribute('aria-pressed', String(providerMode));
    var r = route(location.hash);
    if (!providerMode && VENDOR_VIEWS[r.name]) location.hash = '#account';
  }
  function boot() {
    var stored = storedMode();
    var p = stored === null
      ? api('/providers').catch(function () { return []; }).then(function (rows) { return (rows || []).length > 0; })
      : Promise.resolve(stored === '1');
    return p.then(function (on) {
      providerMode = on;
      var before = location.hash;
      applyMode();
      // a hash change redraws on its own; a kept hash needs the first draw
      if (location.hash === before) refresh();
    });
  }
  document.getElementById('mode').addEventListener('click', function () { setMode(!providerMode); });
  statusEl.addEventListener('click', function (ev) {
    var fb = ev.target.closest && ev.target.closest('button[data-fallback-checkout]');
    if (!fb || topupBusy) return;
    var famt = Number(fb.dataset.fallbackCheckout || 0);
    if (famt > 0) startCheckout({ rail: 'stripe', amount: famt }, fb);
  });
  function applyTheme(t) {
    if (t === 'dark' || t === 'light') {
      document.documentElement.setAttribute('data-theme', t);
    } else {
      document.documentElement.removeAttribute('data-theme');
    }
  }
  var themeBtn = document.getElementById('theme-toggle');
  if (themeBtn) {
    themeBtn.addEventListener('click', function () {
      var isDark = document.documentElement.getAttribute('data-theme') === 'dark';
      var next = isDark ? 'light' : 'dark';
      applyTheme(next);
      try { localStorage.setItem('grubbery-theme', next); } catch (e) {}
      try { window.dispatchEvent(new CustomEvent('grubbery-theme-sync', { detail: { theme: next } })); } catch (e) {}
      fetch('/grubbery/tiles/launcher', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ theme: next }),
      }).catch(function () {});
    });
  }
  window.addEventListener('storage', function (ev) {
    if (ev.key !== 'grubbery-theme') return;
    applyTheme(ev.newValue);
  });
  window.addEventListener('grubbery-theme-sync', function (ev) {
    var t = ev && ev.detail && ev.detail.theme;
    if (t === 'dark' || t === 'light') applyTheme(t);
  });
  document.addEventListener('click', function (ev) {
    if (!armedPreset) return;
    if (armedPreset.btn && ev.target && armedPreset.btn.contains(ev.target)) return;
    clearArmedPreset();
  });

  boot();
  stream();
  // the minute's refresh waits while a field has focus: a redraw would
  // take the box from under the owner's typing
  setInterval(function () { if (idle()) refresh(); }, 60000);
})();
