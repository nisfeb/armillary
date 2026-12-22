// Armillary embeddable usage + in-situ top-up widget for Grubbery (Ask Jake)
// and in-ship apps. Exposes window.ArmillaryWidget and <armillary-usage>.
(function () {
  'use strict';
  var API = '/apps/armillary/api';
  var STYLE_ID = 'armillary-widget-styles';
  var DEFAULT_PRESETS = [5000000, 10000000, 25000000];
  var IDEM_STORAGE_KEY = 'armillary-topup-idem';
  var IDEM_TTL_MS = 10 * 60000;
  var memIdem = null;

  function readSharedIdem() {
    try {
      if (typeof localStorage !== 'undefined') {
        var raw = localStorage.getItem(IDEM_STORAGE_KEY);
        if (raw) {
          var parsed = JSON.parse(raw);
          if (parsed && parsed.key && parsed.amount && (Date.now() - parsed.at) < IDEM_TTL_MS) {
            return parsed;
          }
        }
      }
    } catch (_) {}
    if (memIdem && (Date.now() - memIdem.at) < IDEM_TTL_MS) return memIdem;
    return null;
  }

  function writeSharedIdem(obj) {
    memIdem = obj;
    try {
      if (typeof localStorage !== 'undefined') {
        if (obj) localStorage.setItem(IDEM_STORAGE_KEY, JSON.stringify(obj));
        else localStorage.removeItem(IDEM_STORAGE_KEY);
      }
    } catch (_) {}
  }

  function nextIdemKey(amountMicro) {
    var cur = readSharedIdem();
    if (cur && cur.amount === amountMicro) {
      memIdem = cur;
      return cur.key;
    }
    var key = 'armw_' + Date.now() + '_' + Math.random().toString(36).slice(2, 10);
    writeSharedIdem({ amount: amountMicro, key: key, at: Date.now() });
    return key;
  }

  function esc(s) {
    return String(s === null || s === undefined ? '' : s).replace(/[<>&"']/g, function (c) {
      return { '<': '&lt;', '>': '&gt;', '&': '&amp;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  function webUrl(u) {
    var s = String(u || '').trim();
    return /^https?:\/\/[^\s]+$/i.test(s) ? s : '';
  }

  function formatUsd(micro, free) {
    if (free) return 'Free';
    var n = Number(micro || 0);
    if (!isFinite(n) || n === 0) return '$0.00';
    var neg = n < 0;
    var mag = Math.abs(n);
    if (mag < 10000) return neg ? '-<$0.01' : '<$0.01';
    var dollars = (Math.round(mag / 10000) / 100).toFixed(2);
    return (neg ? '-$' : '$') + dollars;
  }

  function formatTokens(n) {
    n = Number(n || 0);
    if (!isFinite(n) || n <= 0) return '0';
    if (n >= 1e9) return (n / 1e9).toFixed(1) + 'B';
    if (n >= 1e6) return (n / 1e6).toFixed(1) + 'M';
    if (n >= 1e4) return Math.round(n / 1e3) + 'k';
    return String(Math.round(n));
  }

  function parseDollarsToMicro(text) {
    var clean = String(text === null || text === undefined ? '' : text).replace(/[$,\s]/g, '');
    if (!clean) return null;
    var n = Number(clean);
    if (!isFinite(n) || n <= 0) return null;
    var cents = Math.round(n * 100);
    if (cents <= 0) return null;
    return cents * 10000;
  }

  function clampPct(p) {
    var n = Number(p);
    if (!isFinite(n)) return 0;
    return Math.max(0, Math.min(100, Math.round(n)));
  }

  function toneClass(tone) {
    if (tone === 'free') return 'is-free';
    if (tone === 'empty' || tone === 'closed' || tone === 'unconfigured') return 'is-empty';
    if (tone === 'low') return 'is-low';
    return 'is-ok';
  }

  function renderBadge(data, opts) {
    opts = opts || {};
    if (opts.loadError && !data) {
      return '<div class="armw-pill is-empty">' +
        '<a class="armw-bal" href="/apps/armillary" title="Open Armillary">' +
        '<span class="armw-dot" aria-hidden="true"></span>' +
        '<span class="armw-bal-text">Billing unavailable</span></a>' +
        '<button type="button" class="armw-topup-trigger" data-armw-retry="1" data-armw-focus="retry">Retry</button>' +
        '</div>';
    }
    var d = data || {};
    var g = d.gauge || {};
    var tone = g.tone || d.status || (d.free ? 'free' : (!d.configured ? 'unconfigured' : (!d.funded ? 'empty' : 'ok')));
    var pct = clampPct(g.percent !== undefined ? g.percent : (d.free ? 100 : (d.funded ? 50 : 0)));
    var balText = d.balance_text || formatUsd(d.balance, !!d.free);
    var canTopup = !!(d.topup ? d.topup.available : (d.configured && !d.free && !d.closed));
    var open = !!opts.open;
    var appUrl = d.app_url || '/apps/armillary';

    var out = '<div class="armw-pill ' + toneClass(tone) + '">';
    out += '<a class="armw-bal" href="' + esc(appUrl) + '" title="Open Armillary usage and billing">';
    out += '<span class="armw-dot" aria-hidden="true"></span>';
    out += '<span class="armw-bal-text">' + esc(d.configured || d.free ? balText : 'Set up AI') + '</span>';
    if (d.configured && !d.free) {
      out += '<span class="armw-mini-bar" role="meter" aria-label="Remaining AI credit" aria-valuemin="0" aria-valuemax="100" aria-valuenow="' + pct + '">' +
        '<span class="armw-mini-fill" style="width:' + pct + '%"></span></span>';
    }
    out += '</a>';
    if (canTopup) {
      out += '<button type="button" class="armw-topup-trigger' + (open ? ' is-open' : '') + '" data-armw-toggle="1" data-armw-focus="toggle" aria-expanded="' + (open ? 'true' : 'false') + '">' +
        (tone === 'empty' ? 'Add credit' : '+ Top up') + '</button>';
    }
    out += '</div>';
    return out;
  }

  function renderPopover(data, state) {
    var d = data || {};
    var st = state || {};
    var g = d.gauge || {};
    var topup = d.topup || {};
    var sc = topup.stored_card || {};
    var linked = !!sc.linked;
    var rail = st.rail || (linked ? 'stored-card' : 'stripe');
    var busy = !!st.busy;
    var tone = g.tone || d.status || 'ok';
    var pct = clampPct(g.percent);
    var presets = (Array.isArray(topup.presets) && topup.presets.length) ? topup.presets : DEFAULT_PRESETS;
    var appUrl = d.app_url || '/apps/armillary';
    var balText = d.balance_text || formatUsd(d.balance, !!d.free);
    var spentTxt = formatUsd(g.spent_30d || 0, false);

    var refreshing = !!st.refreshing;
    var out = '<div class="armw-pop" role="dialog" aria-label="AI usage and top-up">';
    out += '<div class="armw-pop-head">';
    out += '<div><div class="armw-pop-title">AI Credits</div><div class="armw-pop-bal ' + toneClass(tone) + '">' + esc(balText) + '</div></div>';
    out += '<div class="armw-pop-head-actions">' +
      '<button type="button" class="armw-refresh" data-armw-refresh="1" data-armw-focus="refresh" title="Refresh balance"' + (refreshing ? ' disabled' : '') + '>' + (refreshing ? 'Refreshing...' : 'Refresh') + '</button>' +
      '<a class="armw-link" href="' + esc(appUrl) + '">Details</a>' +
      '<button type="button" class="armw-close" data-armw-close="1" data-armw-focus="close" aria-label="Close">&times;</button></div>';
    out += '</div>';

    out += '<div class="armw-gauge-wrap">';
    out += '<div class="armw-gauge-track" role="meter" aria-label="Credit remaining" aria-valuemin="0" aria-valuemax="100" aria-valuenow="' + pct + '">' +
      '<div class="armw-gauge-fill ' + toneClass(tone) + '" style="width:' + pct + '%"></div></div>';
    out += '<div class="armw-gauge-meta"><span>' + esc(pct + '% remaining') + '</span><span>' +
      esc(spentTxt + (g.floor ? '+' : '') + ' used (30d)') + (g.tokens_30d ? ' · ' + esc(formatTokens(g.tokens_30d) + ' tok') : '') + '</span></div>';
    out += '</div>';

    if (linked) {
      var cardDesc = sc.label || 'Infinitum Systems';
      if (sc.card_hint) cardDesc += ' · ' + sc.card_hint;
      out += '<div class="armw-rail-row">';
      out += '<div class="armw-saved-badge"><span class="armw-dot is-ok" aria-hidden="true"></span><span>' + esc(cardDesc) + '</span></div>';
      out += '<div class="armw-rail-tabs" role="group" aria-label="Payment method">';
      out += '<button type="button" aria-pressed="' + (rail === 'stored-card' ? 'true' : 'false') + '" class="armw-rail' + (rail === 'stored-card' ? ' active' : '') + '" data-armw-rail="stored-card" data-armw-focus="rail-stored-card">Saved card</button>';
      out += '<button type="button" aria-pressed="' + (rail === 'stripe' ? 'true' : 'false') + '" class="armw-rail' + (rail === 'stripe' ? ' active' : '') + '" data-armw-rail="stripe" data-armw-focus="rail-stripe">Checkout</button>';
      out += '<button type="button" aria-pressed="' + (rail === 'btcpay' ? 'true' : 'false') + '" class="armw-rail' + (rail === 'btcpay' ? ' active' : '') + '" data-armw-rail="btcpay" data-armw-focus="rail-btcpay">Bitcoin</button>';
      out += '</div></div>';
    } else {
      out += '<div class="armw-rail-row"><span class="armw-rail-label">Payment method</span><div class="armw-rail-tabs" role="group" aria-label="Payment method">';
      out += '<button type="button" aria-pressed="' + (rail !== 'btcpay' ? 'true' : 'false') + '" class="armw-rail' + (rail !== 'btcpay' ? ' active' : '') + '" data-armw-rail="stripe" data-armw-focus="rail-stripe">Card</button>';
      out += '<button type="button" aria-pressed="' + (rail === 'btcpay' ? 'true' : 'false') + '" class="armw-rail' + (rail === 'btcpay' ? ' active' : '') + '" data-armw-rail="btcpay" data-armw-focus="rail-btcpay">Bitcoin</button>';
      out += '</div></div>';
    }

    out += '<div class="armw-presets">';
    presets.forEach(function (amt) {
      var lbl = formatUsd(amt, false);
      var armed = (rail === 'stored-card' && Number(st.armedPreset || 0) === Number(amt));
      out += '<button type="button" class="armw-preset' + (armed ? ' armed' : '') + '" data-armw-preset="' + esc(amt) + '" data-armw-focus="preset-' + esc(amt) + '"' + (busy ? ' disabled' : '') + '>' +
        esc(armed ? ('Charge ' + lbl + '?') : lbl) + '</button>';
    });
    out += '</div>';

    out += '<form class="armw-form" data-armw-form="1">';
    out += '<label class="armw-amt-box"><span>$</span><input type="text" inputmode="decimal" name="amount" data-armw-focus="amount" value="' + esc(st.amountText || '') + '" placeholder="Custom"' + (busy ? ' disabled' : '') + '></label>';
    out += '<button type="submit" class="armw-go" data-armw-focus="go"' + (busy ? ' disabled' : '') + '>' +
      esc(busy ? 'Working...' : (rail === 'stored-card' ? 'Charge card' : 'Top up')) + '</button>';
    out += '</form>';

    if (st.statusText || st.statusHtml) {
      out += '<div class="armw-status' + (st.statusTone ? ' ' + esc(st.statusTone) : '') + '">';
      out += st.statusHtml ? st.statusHtml : esc(st.statusText);
      if (st.fallbackAmount) {
        out += ' <button type="button" class="armw-fallback-btn" data-armw-fallback="' + esc(st.fallbackAmount) + '" data-armw-focus="fallback">Use Stripe checkout</button>';
      }
      out += '</div>';
    }

    out += '</div>';
    return out;
  }

  function injectStyles() {
    if (typeof document === 'undefined' || document.getElementById(STYLE_ID)) return;
    var s = document.createElement('style');
    s.id = STYLE_ID;
    s.textContent = [
      '.armw-root{position:relative;display:inline-flex;align-items:center;font-family:var(--font-sans,Inter,-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif);color:var(--text,#14161c);}',
      '.armw-pill{display:inline-flex;align-items:center;gap:6px;padding:4px 6px 4px 10px;border-radius:999px;background:var(--surface,#ffffff);border:1px solid var(--border,rgba(20,22,28,.09));box-shadow:var(--shadow-card,0 1px 2px rgba(20,22,28,.03),0 8px 24px -14px rgba(20,22,28,.09));font-size:12.5px;line-height:1;}',
      '.armw-bal{display:inline-flex;align-items:center;gap:7px;color:inherit;text-decoration:none;font-family:var(--font-mono,ui-monospace,SFMono-Regular,Menlo,monospace);font-weight:600;white-space:nowrap;}',
      '.armw-bal:hover{opacity:.85;}',
      '.armw-dot{width:7px;height:7px;border-radius:50%;flex-shrink:0;background:var(--green,#176b46);box-shadow:0 0 0 3px var(--green-soft,rgba(23,107,70,.11));}',
      '.armw-pill.is-low .armw-dot{background:var(--amber,#9a5506);box-shadow:0 0 0 3px var(--amber-soft,#fef7eb);}',
      '.armw-pill.is-empty .armw-dot{background:var(--red,#c23b2b);box-shadow:0 0 0 3px var(--red-soft,#fef2f2);}',
      '.armw-pill.is-free .armw-dot{background:var(--accent,#5b46c4);box-shadow:0 0 0 3px var(--accent-soft,rgba(91,70,196,.09));}',
      '.armw-mini-bar{width:44px;height:5px;border-radius:999px;background:var(--bg-subtle,#eceae3);overflow:hidden;display:inline-block;}',
      '.armw-mini-fill{display:block;height:100%;border-radius:999px;background:var(--green,#176b46);transition:width .2s ease;}',
      '.armw-pill.is-low .armw-mini-fill{background:var(--amber,#9a5506);}',
      '.armw-pill.is-empty .armw-mini-fill{background:var(--red,#c23b2b);}',
      '.armw-topup-trigger{appearance:none;border:1px solid var(--accent-border,rgba(91,70,196,.24));background:var(--accent-soft,rgba(91,70,196,.09));color:var(--accent,#5b46c4);font:inherit;font-size:11.5px;font-weight:600;padding:4px 10px;border-radius:999px;cursor:pointer;white-space:nowrap;transition:background .12s,color .12s;}',
      '.armw-topup-trigger:hover,.armw-topup-trigger.is-open{background:var(--accent,#5b46c4);color:var(--on-accent,#ffffff);border-color:var(--accent,#5b46c4);}',
      '.armw-pop{position:absolute;bottom:calc(100% + 8px);right:0;z-index:120;width:min(330px,calc(100vw - 24px));background:var(--surface,#ffffff);border:1px solid var(--border-strong,rgba(20,22,28,.16));border-radius:16px;padding:14px;box-shadow:0 16px 40px rgba(0,0,0,.18);display:flex;flex-direction:column;gap:11px;}',
      '.armw-root.is-down .armw-pop{bottom:auto;top:calc(100% + 8px);}',
      '.armw-root.is-left .armw-pop{right:auto;left:0;}',
      '.armw-pop-head{display:flex;align-items:flex-start;justify-content:space-between;gap:10px;}',
      '.armw-pop-title{font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.06em;color:var(--text-muted,#8a919e);}',
      '.armw-pop-bal{font-size:22px;font-weight:700;font-family:var(--font-mono,ui-monospace,monospace);font-variant-numeric:tabular-nums;margin-top:2px;color:var(--text,#14161c);}',
      '.armw-pop-bal.is-low{color:var(--amber,#9a5506);}',
      '.armw-pop-bal.is-empty{color:var(--red,#c23b2b);}',
      '.armw-pop-head-actions{display:flex;align-items:center;gap:8px;}',
      '.armw-link{font-size:12px;font-weight:600;color:var(--accent,#5b46c4);text-decoration:none;}',
      '.armw-link:hover{text-decoration:underline;}',
      '.armw-refresh{appearance:none;border:1px solid var(--border-strong,rgba(20,22,28,.16));background:var(--surface-muted,#f2f1ec);color:var(--text-secondary,#5c6370);font:inherit;font-size:11.5px;font-weight:600;padding:3px 8px;border-radius:7px;cursor:pointer;}',
      '.armw-refresh:hover:not(:disabled){color:var(--text,#14161c);border-color:var(--accent-border,rgba(91,70,196,.24));}',
      '.armw-refresh:disabled{opacity:.55;cursor:default;}',
      '.armw-close{appearance:none;border:none;background:var(--surface-muted,#f2f1ec);color:var(--text-secondary,#5c6370);width:24px;height:24px;border-radius:7px;font-size:16px;line-height:1;cursor:pointer;}',
      '.armw-close:hover{color:var(--text,#14161c);}',
      '.armw-gauge-wrap{display:flex;flex-direction:column;gap:5px;}',
      '.armw-gauge-track{height:8px;border-radius:999px;background:var(--bg-subtle,#eceae3);overflow:hidden;}',
      '.armw-gauge-fill{height:100%;border-radius:999px;background:var(--green,#176b46);transition:width .25s ease;}',
      '.armw-gauge-fill.is-low{background:var(--amber,#9a5506);}',
      '.armw-gauge-fill.is-empty{background:var(--red,#c23b2b);}',
      '.armw-gauge-fill.is-free{background:var(--accent,#5b46c4);}',
      '.armw-gauge-meta{display:flex;justify-content:space-between;font-size:11.5px;color:var(--text-secondary,#5c6370);}',
      '.armw-rail-row{display:flex;flex-direction:column;gap:6px;}',
      '.armw-rail-label{font-size:11.5px;color:var(--text-secondary,#5c6370);font-weight:600;}',
      '.armw-saved-badge{display:inline-flex;align-items:center;gap:7px;font-size:12px;color:var(--text-secondary,#5c6370);}',
      '.armw-rail-tabs{display:inline-flex;gap:2px;padding:2px;border-radius:9px;background:var(--bg-subtle,#eceae3);align-self:flex-start;}',
      '.armw-rail{appearance:none;border:none;background:none;font:inherit;font-size:11.5px;font-weight:600;color:var(--text-secondary,#5c6370);padding:4px 9px;border-radius:7px;cursor:pointer;}',
      '.armw-rail.active{background:var(--surface,#ffffff);color:var(--text,#14161c);box-shadow:0 1px 2px rgba(0,0,0,.08);}',
      '.armw-presets{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px;}',
      '.armw-preset{appearance:none;border:1px solid var(--border-strong,rgba(20,22,28,.16));background:var(--surface,#ffffff);color:var(--text,#14161c);font:inherit;font-size:13px;font-weight:600;padding:7px 8px;border-radius:10px;cursor:pointer;font-variant-numeric:tabular-nums;}',
      '.armw-preset:hover:not(:disabled){border-color:var(--accent-border,rgba(91,70,196,.24));background:var(--accent-soft,rgba(91,70,196,.09));color:var(--accent,#5b46c4);}',
      '.armw-preset.armed{border-color:var(--accent,#5b46c4);background:var(--accent,#5b46c4);color:var(--on-accent,#ffffff);}',
      '.armw-preset:disabled{opacity:.5;cursor:default;}',
      '.armw-form{display:flex;gap:6px;align-items:center;}',
      '.armw-amt-box{display:flex;align-items:center;gap:4px;flex:1;min-width:0;padding:0 9px;border:1px solid var(--border-strong,rgba(20,22,28,.16));border-radius:10px;background:var(--surface,#ffffff);color:var(--text-muted,#8a919e);font-family:var(--font-mono,monospace);font-size:13px;}',
      '.armw-amt-box:focus-within{border-color:var(--accent,#5b46c4);box-shadow:0 0 0 3px var(--accent-soft,rgba(91,70,196,.09));}',
      '.armw-amt-box input{border:none;outline:none;background:transparent;color:var(--text,#14161c);font-family:inherit;font-size:13px;padding:7px 0;width:100%;min-width:0;}',
      '.armw-go{appearance:none;border:1px solid var(--accent,#5b46c4);background:var(--accent,#5b46c4);color:var(--on-accent,#ffffff);font:inherit;font-size:12.5px;font-weight:600;padding:7px 13px;border-radius:10px;cursor:pointer;white-space:nowrap;}',
      '.armw-go:hover:not(:disabled){background:var(--accent-hover,#4c38b0);}',
      '.armw-go:disabled{opacity:.55;cursor:default;}',
      '.armw-status{font-size:12px;line-height:1.45;padding:8px 10px;border-radius:10px;background:var(--surface-hover,#faf9f6);border:1px solid var(--border,rgba(20,22,28,.09));color:var(--text-secondary,#5c6370);}',
      '.armw-status.ok{background:var(--green-soft,rgba(23,107,70,.11));border-color:transparent;color:var(--green,#176b46);font-weight:600;}',
      '.armw-status.bad{background:var(--red-soft,#fef2f2);border-color:var(--red-border,rgba(194,59,43,.28));color:var(--red,#c23b2b);}',
      '.armw-status a{color:var(--accent,#5b46c4);font-weight:600;text-decoration:underline;}',
      '.armw-fallback-btn{appearance:none;margin-top:6px;display:inline-block;border:1px solid var(--accent-border,rgba(91,70,196,.24));background:var(--accent-soft,rgba(91,70,196,.09));color:var(--accent,#5b46c4);font:inherit;font-size:11.5px;font-weight:600;padding:4px 9px;border-radius:8px;cursor:pointer;}',
      '.armw-sr-live{position:absolute;width:1px;height:1px;padding:0;margin:-1px;overflow:hidden;clip:rect(0,0,0,0);white-space:nowrap;border:0;}',
    ].join('\n');
    document.head.appendChild(s);
  }

  function apiJson(path, opts) {
    return fetch(API + path, opts).then(function (r) {
      return r.json().catch(function () { return {}; }).then(function (d) {
        if (!r.ok) {
          var err = new Error((d && d.error && d.error.message) || ('HTTP ' + r.status));
          err.status = r.status;
          err.data = d;
          throw err;
        }
        return d;
      });
    });
  }

  function getUsage(opts) {
    opts = opts || {};
    return apiJson('/usage' + (opts.fresh ? '?fresh=1' : ''));
  }

  function getBalance(opts) {
    opts = opts || {};
    return apiJson('/balance' + (opts.fresh ? '?fresh=1' : ''));
  }

  function refreshBalance() {
    return apiJson('/balance/refresh', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: '{}',
    });
  }

  function pollCheckout(nonce, onStatus, signal, rail) {
    var t0 = Date.now();
    var polls = 0;
    var noun = rail === 'btcpay' ? 'invoice' : 'checkout link';
    return new Promise(function (resolve, reject) {
      function step() {
        if (signal && signal.aborted) return reject(new Error('cancelled'));
        polls++;
        var nudge = (polls === 5 || polls === 12 || polls === 25 || polls === 45) ? '?nudge=1' : '';
        apiJson('/checkout/' + encodeURIComponent(nonce) + nudge)
          .then(function (p) {
            if (signal && signal.aborted) return reject(new Error('cancelled'));
            if (p.phase === 'answered') return resolve(p);
            if (Date.now() - t0 > 90000) {
              return reject(new Error('Checkout timed out waiting for vendor. Open Armillary to check status.'));
            }
            if (onStatus) {
              onStatus(p.phase === 'sent' ? 'Waiting for ' + noun + '...' : 'Sending order to vendor...');
            }
            setTimeout(step, 1000);
          })
          .catch(reject);
      }
      step();
    });
  }

  function topUp(opts) {
    opts = opts || {};
    var rail = opts.rail || 'auto';
    var body = { rail: rail, wait: false };
    if (opts.plan) body.plan = String(opts.plan);
    else body.amount = Number(opts.amount || 0);
    if (opts.idempotencyKey) {
      body.idempotency_key = String(opts.idempotencyKey);
    } else if ((rail === 'stored-card' || rail === 'auto') && !opts.plan && body.amount > 0) {
      body.idempotency_key = nextIdemKey(body.amount);
    }
    var onStatus = typeof opts.onStatus === 'function' ? opts.onStatus : function () {};

    onStatus(rail === 'stored-card' ? 'Charging saved card...' : 'Starting top-up...');

    return apiJson('/topup', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(body),
    }).then(function (res) {
      if (res.method === 'stored-card' && res.status === 'paid') {
        onStatus('Added ' + formatUsd(res.credited || res.amount, false) + ' to your balance.', 'ok');
        return res;
      }
      if (res.method === 'stored-card' && res.status === 'pending') {
        onStatus(res.message || 'Charge is processing. Balance updates automatically.');
        return res;
      }
      if (res.method === 'stored-card' && res.status === 'requires_action') {
        var actionUrl = webUrl(res.url);
        onStatus(res.message || 'Additional card confirmation required.', '', actionUrl ? { url: actionUrl, label: 'Confirm card payment' } : null);
        return res;
      }
      if (res.method === 'checkout' && res.nonce) {
        var rRail = res.rail || rail || 'stripe';
        var openLabel = rRail === 'btcpay' ? 'Open invoice' : 'Open checkout';
        var readyMsg = rRail === 'btcpay' ? 'Invoice ready.' : 'Checkout ready.';
        if (webUrl(res.url)) {
          onStatus(readyMsg, 'ok', { url: webUrl(res.url), label: openLabel });
          return res;
        }
        return pollCheckout(res.nonce, onStatus, opts.signal, rRail).then(function (p) {
          var url = webUrl(p.url);
          if (!url || p.status === 'refused' || p.status === 'unavailable') {
            throw new Error(p.note || p.status || 'Checkout refused');
          }
          onStatus(readyMsg, 'ok', { url: url, label: openLabel });
          return { ok: true, method: 'checkout', rail: rRail, nonce: res.nonce, url: url, status: p.status };
        });
      }
      return res;
    });
  }

  function mount(container, options) {
    if (!container) throw new Error('container is required');
    if (container.__armw && typeof container.__armw.destroy === 'function') {
      container.__armw.destroy();
    }
    options = options || {};
    injectStyles();

    var root = document.createElement('div');
    root.className = 'armw-root' + (options.placement === 'down' ? ' is-down' : '') + (options.align === 'left' ? ' is-left' : '');
    var bodyEl = document.createElement('div');
    bodyEl.className = 'armw-body';
    var liveEl = document.createElement('div');
    liveEl.className = 'armw-sr-live';
    liveEl.setAttribute('role', 'status');
    liveEl.setAttribute('aria-live', 'polite');
    root.appendChild(bodyEl);
    root.appendChild(liveEl);
    container.innerHTML = '';
    container.appendChild(root);

    var data = null;
    var lastLive = '';
    var state = {
      open: false,
      busy: false,
      refreshing: false,
      loadError: false,
      rail: '',
      armedPreset: 0,
      amountText: '',
      statusText: '',
      statusLive: '',
      statusHtml: '',
      statusTone: '',
      fallbackAmount: 0,
    };
    var destroyed = false;
    var watchTimer = null;
    var pollTimer = null;
    var busyTick = null;
    var abortCtrl = null;

    function stopWatch() {
      if (watchTimer) { clearTimeout(watchTimer); watchTimer = null; }
      if (busyTick) { clearInterval(busyTick); busyTick = null; }
      if (abortCtrl) { try { abortCtrl.abort(); } catch (_) {} abortCtrl = null; }
    }

    function draw() {
      if (destroyed) return;
      var active = typeof document !== 'undefined' ? document.activeElement : null;
      var focusKey = (active && bodyEl.contains(active) && active.getAttribute) ? active.getAttribute('data-armw-focus') : null;
      var isInput = !!(active && active.name === 'amount' && bodyEl.contains(active));
      var selStart = isInput ? active.selectionStart : null;
      var selEnd = isInput ? active.selectionEnd : null;
      var html = renderBadge(data, { open: state.open, loadError: state.loadError });
      if (state.open && data) html += renderPopover(data, state);
      bodyEl.innerHTML = html;
      var liveMsg = state.statusLive || state.statusText || (state.statusHtml ? state.statusHtml.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim() : '');
      if (liveMsg !== lastLive) {
        lastLive = liveMsg;
        liveEl.textContent = liveMsg;
      }
      if (focusKey) {
        var el = bodyEl.querySelector('[data-armw-focus="' + focusKey.replace(/"/g, '') + '"]');
        if (el && !el.disabled && el.focus) {
          el.focus();
          if (isInput && selStart !== null && selEnd !== null && el.setSelectionRange) {
            try { el.setSelectionRange(selStart, selEnd); } catch (_) {}
          }
        }
      }
    }

    function balanceDetail(d) {
      var bal = Number((d && d.balance) || 0);
      var free = !!(d && d.free);
      var configured = !!(d && d.configured);
      var closed = !!(d && d.closed);
      return {
        self: (d && d.self) || '',
        vendor: (d && d.vendor) || '',
        configured: configured,
        free: free,
        closed: closed,
        funded: !!(d && d.funded),
        low_balance: (d && d.status) ? (d.status === 'low') : (!free && configured && !closed && bal > 0 && bal < 1000000),
        balance: bal,
        balance_text: (d && d.balance_text) || formatUsd(bal, free),
        status: (d && d.status) || '',
        lease: (d && d.lease) || null,
        stale: Number((d && d.stale) || 0),
        fetched: (d && d.fetched) || '',
        refreshed: !!(d && d.refreshed),
        usage: d,
      };
    }

    function notifyUsage(d) {
      if (typeof options.onUsage === 'function') options.onUsage(d);
      try {
        container.dispatchEvent(new CustomEvent('armillary:usage', { detail: d, bubbles: true }));
        container.dispatchEvent(new CustomEvent('armillary:balance', { detail: balanceDetail(d), bubbles: true }));
      } catch (_) {}
    }

    function refresh(fresh) {
      return getUsage({ fresh: !!fresh }).then(function (d) {
        if (destroyed) return d;
        var prevBal = data ? Number(data.balance || 0) : null;
        state.loadError = false;
        data = d;
        if (prevBal !== null && Number(d.balance || 0) > prevBal) {
          writeSharedIdem(null);
        }
        var isLinked = !!(d.topup && d.topup.stored_card && d.topup.stored_card.linked);
        if (!state.rail || (state.rail === 'stored-card' && !isLinked)) {
          state.rail = isLinked ? 'stored-card' : 'stripe';
          state.armedPreset = 0;
        }
        draw();
        notifyUsage(d);
        return d;
      }).catch(function () {
        if (!destroyed) {
          state.loadError = true;
          if (!data) draw();
        }
        return null;
      });
    }

    function watchBalance(nonce, startBalance) {
      stopWatch();
      var started = Date.now();
      var baseBal = Number(startBalance || 0);
      function round() {
        if (destroyed) return;
        getUsage({ fresh: true }).then(function (d) {
          if (destroyed || !d) return;
          data = d;
          draw();
          notifyUsage(d);
          if (Number(d.balance || 0) > baseBal) {
            writeSharedIdem(null);
            state.statusText = 'Balance updated: ' + (d.balance_text || formatUsd(d.balance, !!d.free));
            state.statusLive = state.statusText;
            state.statusHtml = '';
            state.statusTone = 'ok';
            draw();
            if (typeof options.onTopUp === 'function') options.onTopUp({ ok: true, usage: d, nonce: nonce });
            try {
              container.dispatchEvent(new CustomEvent('armillary:topup', { detail: { ok: true, usage: d, nonce: nonce }, bubbles: true }));
            } catch (_) {}
            return;
          }
          if (Date.now() - started < 15 * 60000) {
            watchTimer = setTimeout(round, 10000);
          }
        }).catch(function () {
          if (!destroyed && Date.now() - started < 15 * 60000) {
            watchTimer = setTimeout(round, 12000);
          }
        });
      }
      watchTimer = setTimeout(round, 4000);
    }

    function runTopUp(amountMicro, explicitRail) {
      if (state.busy) return;
      var beforeBal = data ? Number(data.balance || 0) : 0;
      var linked = !!(data && data.topup && data.topup.stored_card && data.topup.stored_card.linked);
      var rail = explicitRail || state.rail || (linked ? 'stored-card' : 'stripe');
      var startedAt = Date.now();
      var baseMsg = rail === 'stored-card' ? 'Charging saved card...'
        : (rail === 'btcpay' ? 'Generating Bitcoin invoice...' : 'Generating checkout...');
      state.busy = true;
      state.fallbackAmount = 0;
      state.statusTone = '';
      state.statusHtml = '';
      state.statusLive = baseMsg;
      state.statusText = baseMsg + ' (0 s)';
      draw();
      if (busyTick) { clearInterval(busyTick); busyTick = null; }
      busyTick = setInterval(function () {
        if (destroyed || !state.busy) return;
        state.statusText = baseMsg + ' (' + Math.round((Date.now() - startedAt) / 1000) + ' s)';
        draw();
      }, 1000);
      function stopBusyTick() {
        if (busyTick) { clearInterval(busyTick); busyTick = null; }
      }

      abortCtrl = typeof AbortController !== 'undefined' ? new AbortController() : null;
      var idemKey = rail === 'stored-card' || rail === 'auto' ? nextIdemKey(amountMicro) : '';
      topUp({
        amount: amountMicro,
        rail: rail,
        idempotencyKey: idemKey,
        signal: abortCtrl ? abortCtrl.signal : undefined,
        onStatus: function (msg, tone, link) {
          if (destroyed) return;
          state.statusTone = tone || '';
          if (link && webUrl(link.url)) {
            stopBusyTick();
            state.statusLive = msg;
            state.statusText = '';
            state.statusHtml = esc(msg) + ' <a href="' + esc(webUrl(link.url)) + '" target="_blank" rel="noopener">' + esc(link.label || 'Open') + '</a>';
          } else {
            baseMsg = msg;
            state.statusLive = msg;
            state.statusHtml = '';
            var terminal = (tone === 'ok' || tone === 'bad');
            if (terminal) stopBusyTick();
            state.statusText = (state.busy && !terminal) ? (msg + ' (' + Math.round((Date.now() - startedAt) / 1000) + ' s)') : msg;
          }
          draw();
        },
      }).then(function (res) {
        if (destroyed) return;
        stopBusyTick();
        state.busy = false;
        if (res && res.method === 'stored-card' && res.status === 'paid') {
          writeSharedIdem(null);
          state.amountText = '';
          draw();
          refresh(true).then(function (d) {
            if (typeof options.onTopUp === 'function') options.onTopUp(res);
            try {
              container.dispatchEvent(new CustomEvent('armillary:topup', { detail: res, bubbles: true }));
            } catch (_) {}
            return d;
          });
        } else if (res && res.method === 'checkout') {
          writeSharedIdem(null);
          draw();
          watchBalance(res.nonce || '', beforeBal);
        } else if (res && (res.status === 'requires_action' || res.status === 'pending')) {
          // keep idempotency key so retries while processing or awaiting confirmation never double-charge
          draw();
          watchBalance(res.nonce || '', beforeBal);
        } else {
          draw();
        }
      }).catch(function (err) {
        if (destroyed) return;
        stopBusyTick();
        state.busy = false;
        state.statusTone = 'bad';
        state.statusHtml = '';
        state.statusText = (err && err.message) || 'Top-up failed.';
        state.statusLive = state.statusText;
        var definite = !!(err && err.data && err.data.ambiguous === false);
        var canFb = !!(err && err.data && err.data.fallback_available === true && !err.data.ambiguous);
        if (definite) writeSharedIdem(null);
        if (canFb && rail === 'stored-card') {
          state.fallbackAmount = amountMicro;
        }
        draw();
      });
    }

    function closePopover(restoreFocus) {
      state.open = false;
      state.armedPreset = 0;
      draw();
      if (restoreFocus) {
        var trig = bodyEl.querySelector('[data-armw-focus="toggle"]');
        if (trig && trig.focus) trig.focus();
      }
    }

    function onInput(ev) {
      var el = ev.target;
      if (el && el.name === 'amount' && root.contains(el)) {
        state.amountText = el.value;
        if (state.armedPreset) { state.armedPreset = 0; draw(); }
      }
    }

    function onClick(ev) {
      ev._armwInside = true;
      var btn = ev.target.closest && ev.target.closest('button');
      if (!btn || !root.contains(btn)) return;
      var d = btn.dataset;
      if (d.armwToggle) {
        state.open = !state.open;
        state.armedPreset = 0;
        draw();
        if (state.open) refresh(false);
      } else if (d.armwRetry) {
        state.loadError = false;
        refresh(true);
      } else if (d.armwRefresh) {
        if (state.refreshing) return;
        state.refreshing = true;
        state.statusTone = '';
        state.statusHtml = '';
        state.statusText = 'Refreshing balance...';
        state.statusLive = state.statusText;
        draw();
        // refresh(true) calls GET /api/usage?fresh=1, which runs the same live
        // vendor lease reconciliation as POST /api/balance/refresh while also
        // refreshing the 30-day gauge and top-up state in one round trip.
        refresh(true).then(function (d) {
          if (destroyed) return;
          state.refreshing = false;
          if (!d) {
            state.statusTone = 'bad';
            state.statusText = 'Could not refresh balance.';
          } else if (d.refreshed === false) {
            state.statusTone = 'bad';
            state.statusText = 'Could not reach vendor; showing cached balance.';
          } else {
            state.statusTone = 'ok';
            state.statusText = 'Balance refreshed.';
          }
          state.statusLive = state.statusText;
          draw();
        });
      } else if (d.armwClose) {
        closePopover(true);
      } else if (d.armwRail) {
        state.rail = d.armwRail;
        state.armedPreset = 0;
        state.fallbackAmount = 0;
        draw();
      } else if (d.armwPreset) {
        var pamt = Number(d.armwPreset);
        var linked = !!(data && data.topup && data.topup.stored_card && data.topup.stored_card.linked);
        var curRail = state.rail || (linked ? 'stored-card' : 'stripe');
        if (curRail === 'stored-card') {
          if (state.armedPreset === pamt) {
            state.armedPreset = 0;
            runTopUp(pamt);
          } else {
            state.armedPreset = pamt;
            state.statusTone = '';
            state.statusHtml = '';
            state.statusText = 'Click again to charge ' + formatUsd(pamt, false) + ' to your saved card.';
            state.statusLive = state.statusText;
            draw();
          }
        } else {
          state.armedPreset = 0;
          runTopUp(pamt);
        }
      } else if (d.armwFallback) {
        state.rail = 'stripe';
        state.armedPreset = 0;
        runTopUp(Number(d.armwFallback), 'stripe');
      }
    }

    function onSubmit(ev) {
      var form = ev.target.closest && ev.target.closest('form[data-armw-form]');
      if (!form || !root.contains(form)) return;
      ev.preventDefault();
      state.armedPreset = 0;
      var inp = form.querySelector('input[name="amount"]');
      var micro = parseDollarsToMicro(inp ? inp.value : '');
      if (!micro) {
        state.statusTone = 'bad';
        state.statusHtml = '';
        state.statusText = 'Enter a dollar amount above zero.';
        state.statusLive = state.statusText;
        draw();
        return;
      }
      runTopUp(micro);
    }

    function onDocClick(ev) {
      if (!state.open) return;
      if (ev._armwInside) return;
      if (typeof ev.composedPath === 'function' && ev.composedPath().indexOf(root) >= 0) return;
      if (root.contains(ev.target)) return;
      closePopover(false);
    }

    function onKey(ev) {
      if (ev.key === 'Escape' && state.open) {
        closePopover(true);
      }
    }

    root.addEventListener('input', onInput);
    root.addEventListener('click', onClick);
    root.addEventListener('submit', onSubmit);
    document.addEventListener('click', onDocClick);
    document.addEventListener('keydown', onKey);

    refresh(false);
    var intervalMs = Number(options.pollMs || 60000);
    if (intervalMs > 0) {
      pollTimer = setInterval(function () {
        if (!document.hidden && !state.busy && !state.open) refresh(false);
      }, intervalMs);
    }

    var ctrl = {
      refresh: refresh,
      refreshBalance: function () { return refresh(true); },
      openTopUp: function () { state.open = true; draw(); refresh(false); },
      closeTopUp: function () { state.open = false; draw(); },
      setPosition: function (placement, align) {
        root.className = 'armw-root' + (placement === 'down' ? ' is-down' : '') + (align === 'left' ? ' is-left' : '');
      },
      destroy: function () {
        destroyed = true;
        stopWatch();
        if (pollTimer) { clearInterval(pollTimer); pollTimer = null; }
        root.removeEventListener('input', onInput);
        root.removeEventListener('click', onClick);
        root.removeEventListener('submit', onSubmit);
        document.removeEventListener('click', onDocClick);
        document.removeEventListener('keydown', onKey);
        if (container.__armw === ctrl) { try { delete container.__armw; } catch (_) { container.__armw = null; } }
        container.innerHTML = '';
      },
    };
    container.__armw = ctrl;
    return ctrl;
  }

  var api = {
    API: API,
    esc: esc,
    webUrl: webUrl,
    formatUsd: formatUsd,
    formatTokens: formatTokens,
    parseDollarsToMicro: parseDollarsToMicro,
    clampPct: clampPct,
    renderBadge: renderBadge,
    renderPopover: renderPopover,
    getUsage: getUsage,
    getBalance: getBalance,
    refreshBalance: refreshBalance,
    topUp: topUp,
    mount: mount,
  };

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = api;
  }
  if (typeof window !== 'undefined') {
    window.ArmillaryWidget = api;
  }
  if (typeof customElements !== 'undefined' && typeof HTMLElement !== 'undefined' && !customElements.get('armillary-usage')) {
    var ArmillaryUsageEl = function () {
      return Reflect.construct(HTMLElement, [], ArmillaryUsageEl);
    };
    ArmillaryUsageEl.observedAttributes = ['placement', 'align'];
    ArmillaryUsageEl.prototype = Object.create(HTMLElement.prototype);
    ArmillaryUsageEl.prototype.constructor = ArmillaryUsageEl;
    ArmillaryUsageEl.prototype.connectedCallback = function () {
      if (this._ctrl) return;
      this._ctrl = mount(this, {
        placement: this.getAttribute('placement') || 'up',
        align: this.getAttribute('align') || 'right',
      });
    };
    ArmillaryUsageEl.prototype.attributeChangedCallback = function () {
      if (this._ctrl && this._ctrl.setPosition) {
        this._ctrl.setPosition(this.getAttribute('placement') || 'up', this.getAttribute('align') || 'right');
      }
    };
    ArmillaryUsageEl.prototype.disconnectedCallback = function () {
      if (this._ctrl) { this._ctrl.destroy(); this._ctrl = null; }
    };
    customElements.define('armillary-usage', ArmillaryUsageEl);
  }
})();
