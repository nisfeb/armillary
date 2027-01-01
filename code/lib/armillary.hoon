::  armillary: the model, pure. See docs/superpowers/specs/2026-09-19-armillary-design.md.
::
::    Import-free on purpose: the same file builds in the clay desk's
::    /lib, where -test reaches it, and in the app's code namespace,
::    where the nexus wraps it. Nothing here touches a ship: no bowl,
::    no roads, no vases.
::
::    Every amount is an integer number of microdollars: one dollar is
::    1.000.000. A price is microdollars per million tokens. A charge
::    rounds up, so a request never costs less than its price.
::
|%
::  ==  caps, the spec's
::
++  max-name       200                          ::  a key name
++  max-id         64                           ::  a provider id or name
++  max-url        500                          ::  a base url
++  max-pay-url    4.000                        ::  a rail's checkout url, which Stripe pads with a long fragment
++  max-model-id   200                          ::  a catalog id
++  max-providers  200
++  max-catalog    2.000
++  max-keys       20
++  ring-cap       500
++  max-body       4.194.304
++  max-audio      16.777.216                   ::  a transcription's body, its audio in base64
++  max-reins-concurrent  4                     ::  cap on concurrent ephemeral Reins sessions
::  ==  time
::
::  +unix-secs: seconds since 1970, 0 before it
::
++  unix-secs
  |=  d=@da
  ^-  @ud
  ?:  (lth d ~1970.1.1)  0
  (div (sub d ~1970.1.1) ~s1)
::  +from-unix: the other way, for a time a rail reports in seconds
::
++  from-unix  |=(n=@ud ^-(@da (add ~1970.1.1 (mul n ~s1))))
::  +de-iso: "2026-09-19T22:05:00Z" (a fraction is allowed and dropped,
::  Z only) to a @da, or ~
::
::    A day the month does not have is refused rather than rolled over:
::    +year turns 2026-02-30 into March, so the date is re-encoded and
::    compared with the ten characters the caller sent.
::
++  de-iso
  |=  t=@t
  ^-  (unit @da)
  =/  two   (bass 10 (stun [2 2] dit))
  =/  four  (bass 10 (stun [4 4] dit))
  =/  rule
    ;~  plug
      four
      ;~(pfix hep two)
      ;~(pfix hep two)
      ;~(pfix (just 'T') two)
      ;~(pfix col two)
      ;~(pfix col two)
      (punt ;~(pfix dot (plus dit)))
      (cold ~ (just 'Z'))
    ==
  =/  got  (rush t rule)
  ?~  got  ~
  =/  [y=@ud mo=@ud d=@ud h=@ud mi=@ud s=@ud *]  u.got
  ?.  ?&  (gte mo 1)   (lte mo 12)
          (gte d 1)    (lte d 31)
          (lth h 24)   (lth mi 60)  (lth s 60)
      ==
    ~
  =/  when=@da  (year [[& y] mo d h mi s ~])
  ?.  =((end [3 10] (en-iso when)) (end [3 10] t))  ~
  `when
::  +en-iso: a @da to "2026-09-19T22:05:00Z", whole seconds
::
++  en-iso
  |=  when=@da
  ^-  @t
  =/  [[* y=@ud] mo=@ud [d=@ud h=@ud mi=@ud s=@ud *]]  (yore when)
  =/  yy=tape  ((d-co:co 4) y)
  =/  mm=tape  ((d-co:co 2) mo)
  =/  dd=tape  ((d-co:co 2) d)
  =/  hh=tape  ((d-co:co 2) h)
  =/  ii=tape  ((d-co:co 2) mi)
  =/  ss=tape  ((d-co:co 2) s)
  (crip "{yy}-{mm}-{dd}T{hh}:{ii}:{ss}Z")
::  ==  json, read without crashing
::
++  gj                                          ::  a key's value, or null
  |=  [jon=json k=@t]
  ^-  json
  ?.  ?=([%o *] jon)  ~
  (fall (~(get by p.jon) k) ~)
++  has-key
  |=  [jon=json k=@t]
  ^-  ?
  ?.  ?=([%o *] jon)  |
  (~(has by p.jon) k)
++  gs                                          ::  a string, or ''
  |=  [jon=json k=@t]
  ^-  @t
  =/  v=json  (gj jon k)
  ?:(?=([%s *] v) p.v '')
++  gn                                          ::  a whole number, 0 when absent
  |=  [jon=json k=@t]
  ^-  @ud
  =/  v=json  (gj jon k)
  ?.  ?=([%n *] v)  0
  (fall (rush p.v dem) 0)
::  +wholes: is each of .ks absent, null or a whole number. +gn reads a
::  fraction or an exponent as 0, which on a price is a free model, so
::  what an owner sends is checked with this first.
::
++  wholes
  |=  [jon=json ks=(list @t)]
  ^-  ?
  %+  levy  ks
  |=  k=@t
  =/  v=json  (gj jon k)
  ?|  ?=(~ v)
      &(?=([%n *] v) ?=(^ (rush p.v dem)))
  ==
++  gb                                          ::  a boolean, false when absent
  |=  [jon=json k=@t]
  ^-  ?
  =/  v=json  (gj jon k)
  ?:(?=([%b *] v) p.v |)
++  ga                                          ::  an array's items, or ~
  |=  [jon=json k=@t]
  ^-  (list json)
  =/  v=json  (gj jon k)
  ?:(?=([%a *] v) p.v ~)
++  gt                                          ::  an ISO time
  |=  [jon=json k=@t]
  ^-  (unit @da)
  =/  s=@t  (gs jon k)
  ?:(=('' s) ~ (de-iso s))
++  gsd                                         ::  a number that may be negative
  |=  [jon=json k=@t]
  ^-  @sd
  =/  v=json  (gj jon k)
  ?.  ?=([%n *] v)  --0
  (de-sd p.v)
::  +de-sd: "-20" or "20" to a @sd, 0 on anything else
::
++  de-sd
  |=  t=@t
  ^-  @sd
  =/  tap=tape  (trip t)
  ?~  tap  --0
  ?.  =('-' i.tap)  (sun:si (fall (rush t dem) 0))
  =/  rest=@t  (crip t.tap)
  (new:si | (fall (rush rest dem) 0))
::  +strings: the strings in an array
::
++  strings
  |=  l=(list json)
  ^-  (list @t)
  (murn l |=(j=json ?:(?=([%s *] j) `p.j ~)))
++  en-time        |=(d=@da ^-(json s+(en-iso d)))
++  en-maybe-time  |=(d=(unit @da) ^-(json ?~(d ~ (en-time u.d))))
++  en-num         |=(n=@ud ^-(json (numb:enjs:format n)))
::  +en-sd: a signed amount as a JSON number, "-1500" or "1500"
::
++  en-sd
  |=  n=@sd
  ^-  json
  =/  mag=tape  (a-co:co (abs:si n))
  =/  txt=tape  ?:((syn:si n) mag ['-' mag])
  [%n (crip txt)]
::  ==  decimals
::
::  +de-dec: a decimal string to an integer scaled by 10^scale
::
::    "0.000003" at scale 12 is 3.000.000; "12" is 12.000.000.000.000;
::    "0" is 0. Fraction digits past the scale are dropped rather than
::    rounded. Any other character, or a second dot, answers ~.
::
++  de-dec
  |=  [t=@t scale=@ud]
  ^-  (unit @ud)
  =/  tap=tape   (trip t)
  =/  whole=@ud  0
  =/  frac=@ud   0
  =/  digits=@ud  0
  =/  dotted=?   |
  =/  any=?      |
  |-  ^-  (unit @ud)
  ?~  tap
    ?.  any  ~
    `(add (mul whole (pow 10 scale)) (mul frac (pow 10 (sub scale digits))))
  =/  c=@t  i.tap
  ?:  =('.' c)
    ?:  dotted  ~
    $(tap t.tap, dotted &)
  ?.  &((gte c '0') (lte c '9'))  ~
  =/  d=@ud  (sub c '0')
  ?.  dotted
    $(tap t.tap, whole (add (mul whole 10) d), any &)
  ?:  (lth digits scale)
    $(tap t.tap, frac (add (mul frac 10) d), digits +(digits), any &)
  $(tap t.tap, any &)
::  +per-million: OpenRouter's dollars per token to microdollars per
::  million tokens. Six decimal places of a dollar times a million
::  tokens is twelve places of scale.
::
++  per-million  |=(t=@t ^-((unit @ud) (de-dec t 12)))
::  +trim-zeros: a tape without its trailing zeros
::
++  trim-zeros
  |=  t=tape
  ^-  tape
  =/  r=tape  (flop t)
  |-  ^-  tape
  ?~  r  ~
  ?:  =('0' i.r)  $(r t.r)
  (flop r)
::  +en-dec: an integer scaled by 10^scale back to a decimal string,
::  trailing zeros trimmed. 3.000.000 at scale 12 is "0.000003".
::
++  en-dec
  |=  [n=@ud scale=@ud]
  ^-  @t
  =/  unit-of=@ud  (pow 10 scale)
  =/  whole=@ud    (div n unit-of)
  =/  frac=@ud     (mod n unit-of)
  =/  wt=tape      (a-co:co whole)
  ?:  =(0 frac)  (crip wt)
  =/  ft0=tape  (a-co:co frac)
  =/  ft=tape   (weld (reap (sub scale (lent ft0)) '0') ft0)
  =/  cut=tape  (trim-zeros ft)
  =/  out=tape  (weld wt (weld "." cut))
  (crip out)
::  +dollars-per-token: a price in microdollars per million tokens as
::  the string OpenRouter uses
::
++  dollars-per-token  |=(price=@ud ^-(@t (en-dec price 12)))
::  ==  money
::
::  +charge: what tokens at a price cost, rounded up
::
++  charge
  |=  [toks=@ud price=@ud]
  ^-  @ud
  =/  n=@ud  (mul toks price)
  ?:  =(0 n)  0
  (div (add n 999.999) 1.000.000)
::  +markup-of: a cost times an integer percent, rounded up
::
++  markup-of
  |=  [cost=@ud pct=@ud]
  ^-  @ud
  =/  n=@ud  (mul cost pct)
  ?:  =(0 n)  0
  (div (add n 99) 100)
::  ==  keys
::
::  +secret-of, +id-of: base-32 text from entropy, dots stripped and
::  zero-padded to a floor, since scot drops leading zero digits: a
::  secret is 20 to 24 characters, an id 6 to 8. Callers feed each a
::  disjoint slice of the entropy; neither derives from the other.
::
++  secret-of
  |=  eny=@
  ^-  @t
  (pad-left (skip (slag 2 (trip (scot %uv (end [3 15] eny)))) |=(c=@t =('.' c))) 20)
++  id-of
  |=  eny=@
  ^-  @t
  (pad-left (skip (slag 2 (trip (scot %uv (end [3 5] eny)))) |=(c=@t =('.' c))) 6)
::  +pad-left: zeros in front, up to a floor
::
++  pad-left
  |=  [t=tape n=@ud]
  ^-  @t
  =/  len=@ud  (lent t)
  ?:  (gte len n)  (crip t)
  (crip (weld (reap (sub n len) '0') t))
::  +hash-token: a salted sha-256 as text
::
++  hash-token
  |=  [salt=@t secret=@t]
  ^-  @t
  (scot %ux (shax (rap 3 salt ':' secret ~)))
::  +parse-bearer: "Bearer <id>.<secret>" to the pair, or ~. The scheme
::  is case-insensitive; the id ends at the first dot.
::
++  parse-bearer
  |=  h=@t
  ^-  (unit [id=@t secret=@t])
  =/  t=tape  (trip h)
  ?.  (gte (lent t) 8)  ~
  ?.  =("bearer " (cass (scag 7 t)))  ~
  =/  tok=tape
    =/  raw=tape  (slag 7 t)
    |-  ?:(?=([%' ' *] raw) $(raw t.raw) raw)
  =/  at=(unit @ud)  (find "." tok)
  ?~  at  ~
  =/  id=tape  (scag u.at tok)
  =/  secret=tape  (slag +(u.at) tok)
  ?:  |(=(0 (lent id)) =(0 (lent secret)))  ~
  `[(crip id) (crip secret)]
::  +$  key: one inference key on an account. The secret is never
::  stored: only the salt and the salted hash.
::
+$  key  [id=@t name=@t salt=@t hash=@t made=@da used=(unit @da)]
::  +key-ok: the presented secret against the stored salt and hash
::
++  key-ok
  |=  [k=key secret=@t]
  ^-  ?
  =(hash.k (hash-token salt.k secret))
::  +en-key-row: the stored shape, salt and hash inside
::
++  en-key-row
  |=  k=key
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.k]
      ['name' s+name.k]
      ['salt' s+salt.k]
      ['hash' s+hash.k]
      ['made' (en-time made.k)]
      ['used' (en-maybe-time used.k)]
  ==
::  +en-key-public: the key as the owner's page sees it: no salt, no
::  hash, so a read route can never leak either
::
++  en-key-public
  |=  k=key
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.k]
      ['name' s+name.k]
      ['made' (en-time made.k)]
      ['used' (en-maybe-time used.k)]
  ==
::  +de-key: a stored key row, or ~ when a field is missing
::
++  de-key
  |=  jon=json
  ^-  (unit key)
  ?.  ?=([%o *] jon)  ~
  =/  id=@t    (gs jon 'id')
  =/  salt=@t  (gs jon 'salt')
  =/  hash=@t  (gs jon 'hash')
  =/  made=(unit @da)  (gt jon 'made')
  ?:  |(=('' id) =('' salt) =('' hash) ?=(~ made))  ~
  `[id (gs jon 'name') salt hash u.made (gt jon 'used')]
::  ==  masking
::
::  +secret-key: a field name whose value is a secret. Phase 3 adds the
::  Stripe and BTCPay fields; each of those ends in _key or _secret, so
::  this arm already names them.
::
++  secret-key
  |=  k=@t
  ^-  ?
  ?:  =('secret' k)  &
  =/  tap=tape  (trip k)
  =/  n=@ud  (lent tap)
  ?:  &((gte n 4) =("_key" (slag (sub n 4) tap)))  &
  &((gte n 7) =("_secret" (slag (sub n 7) tap)))
::  +mask: a secret as the page may see it: empty stays empty, so the
::  page tells unset from set; anything else is the last four
::  characters behind four bullets
::
++  mask
  |=  t=@t
  ^-  @t
  ?:  =('' t)  ''
  =/  tap=tape  (trip t)
  =/  n=@ud  (lent tap)
  =/  tail=tape  ?:((gte n 4) (slag (sub n 4) tap) tap)
  (rap 3 '••••' (crip tail) ~)
::  +mask-doc: every secret string in a document, masked in place
::
++  mask-doc
  |=  jon=json
  ^-  json
  ?.  ?=([%o *] jon)  jon
  :-  %o
  %-  ~(urn by p.jon)
  |=  [k=@t v=json]
  ^-  json
  ?:  &((secret-key k) ?=([%s *] v))  s+(mask p.v)
  (mask-doc v)
::  ==  providers
::
+$  provider
  $:  id=@t
      name=@t
      kind=?(%openai-compatible %openrouter %decisions %reins)
      base-url=@t
      api-key=@t
      provisioning-key=@t
      host=@t
      account=@t
      model=@t
  ==
::  +is-decisions-provider: can this provider answer the decisions API
::
++  is-decisions-provider
  |=  p=provider
  ^-  ?
  |(?=(%openrouter kind.p) ?=(%decisions kind.p))
::  +de-provider: one provider row from the page, or the field that
::  failed. A blank api_key or provisioning_key means keep whatever is
::  stored; the writer resolves that, since the lib holds no state.
::
++  de-provider
  |=  jon=json
  ^-  (each provider @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  =/  id=@t  (gs jon 'id')
  ?:  |(=('' id) (gth (met 3 id) max-id))  [%| 'id: 1 to 64 bytes']
  =/  kind=@t  (gs jon 'kind')
  ?.  ?|  =('openai-compatible' kind)
          =('openrouter' kind)
          =('decisions' kind)
          =('reins' kind)
      ==
    [%| 'kind: openai-compatible, openrouter, decisions or reins']
  =/  akind=?(%openai-compatible %openrouter %decisions %reins)
    ?:  =('openrouter' kind)  %openrouter
    ?:  =('decisions' kind)   %decisions
    ?:  =('reins' kind)       %reins
    %openai-compatible
  =/  base=@t  ?:(?=(%reins akind) '' (gs jon 'base_url'))
  ?:  &(!?=(%reins akind) |(=('' base) (gth (met 3 base) max-url)))
    [%| 'base_url: 1 to 500 bytes']
  =/  name=@t  ?:(=('' (gs jon 'name')) id (gs jon 'name'))
  ?:  (gth (met 3 name) max-id)  [%| 'name: 1 to 64 bytes']
  =/  host-raw=@t  ?.(?=(%reins akind) '' (trim-cord (gs jon 'host')))
  =/  host-p=(unit @p)  ?:(=('' host-raw) ~ (parse-ship host-raw))
  ?:  &(?=(%reins akind) !=('' host-raw) ?=(~ host-p))
    [%| 'host: a ship name such as ~zod, or blank']
  =/  host=@t  ?~(host-p '' (scot %p u.host-p))
  =/  acct=@t  ?.(?=(%reins akind) '' (trim-cord (gs jon 'account')))
  ?:  &(?=(%reins akind) (gth (met 3 acct) max-id))
    [%| 'account: at most 64 bytes']
  =/  dmod=@t  ?.(?=(%decisions akind) '' (trim-cord (gs jon 'model')))
  ?:  &(?=(%decisions akind) (gth (met 3 dmod) max-name))
    [%| 'model: at most 200 bytes']
  =/  akey=@t  ?:(?=(%reins akind) '' (gs jon 'api_key'))
  =/  pkey=@t  ?:(|(?=(%reins akind) ?=(%decisions akind)) '' (gs jon 'provisioning_key'))
  [%& [id name akind base akey pkey host acct dmod]]
::  +en-provider-full: the stored shape, the secrets inside. This never
::  leaves the ship.
::
++  en-provider-full
  |=  p=provider
  ^-  json
  =/  rows=(list [@t json])
    :~  ['id' s+id.p]
        ['name' s+name.p]
        ['kind' s+`@t`kind.p]
        ['base_url' s+base-url.p]
        ['api_key' s+api-key.p]
        ['provisioning_key' s+provisioning-key.p]
    ==
  =?  rows  ?=(%reins kind.p)
    (weld rows `(list [@t json])`~[['host' s+host.p] ['account' s+account.p]])
  =?  rows  ?=(%decisions kind.p)
    (weld rows `(list [@t json])`~[['model' s+model.p]])
  (pairs:enjs:format rows)
::  +en-provider-masked: the same row as a read route answers it: every
::  field, both secrets masked
::
++  en-provider-masked
  |=  p=provider
  ^-  json
  =/  rows=(list [@t json])
    :~  ['id' s+id.p]
        ['name' s+name.p]
        ['kind' s+`@t`kind.p]
        ['base_url' s+base-url.p]
        ['api_key' s+(mask api-key.p)]
        ['provisioning_key' s+(mask provisioning-key.p)]
    ==
  =?  rows  ?=(%reins kind.p)
    (weld rows `(list [@t json])`~[['host' s+host.p] ['account' s+account.p]])
  =?  rows  ?=(%decisions kind.p)
    (weld rows `(list [@t json])`~[['model' s+model.p]])
  (pairs:enjs:format rows)
::  +de-provider-stored: a stored provider row back to its shape
::
++  de-provider-stored
  |=  jon=json
  ^-  (unit provider)
  =/  got  (de-provider jon)
  ?:(?=(%| -.got) ~ `p.got)
::  ==  the catalog
::
+$  model-row
  $:  id=@t
      provider=@t
      upstream=@t
      in=@ud
      out=@ud
      cost-in=@ud
      cost-out=@ud
      enabled=?
      tags=(list @t)
  ==
::  +de-catalog: the whole catalog from the page, or the first failing
::  field named with its row index. Duplicate ids are refused, since a
::  request looks a model up by id and two rows would race.
::
++  de-catalog
  |=  jon=json
  ^-  (each (list model-row) @t)
  ?.  ?=([%a *] jon)  [%| 'a JSON array is required']
  =/  items=(list json)  p.jon
  ?:  (gth (lent items) max-catalog)  [%| 'catalog: over 2000 rows']
  =/  seen=(set @t)  *(set @t)
  =/  out=(list model-row)  ~
  =/  i=@ud  0
  |-  ^-  (each (list model-row) @t)
  ?~  items  [%& (flop out)]
  =/  at=tape  (a-co:co i)
  =/  where=@t  (crip (weld "row " (weld at " ")))
  =/  j=json  i.items
  ?.  ?=([%o *] j)  [%| (cat 3 where 'a JSON object is required')]
  =/  id=@t  (gs j 'id')
  ?:  |(=('' id) (gth (met 3 id) max-model-id))
    [%| (cat 3 where 'id: 1 to 200 bytes')]
  ?:  (~(has in seen) id)  [%| (cat 3 where 'id: duplicate')]
  =/  prov=@t  (gs j 'provider')
  ?:  |(=('' prov) (gth (met 3 prov) max-id))
    [%| (cat 3 where 'provider: 1 to 64 bytes')]
  =/  up=@t  ?:(=('' (gs j 'upstream')) id (gs j 'upstream'))
  ?:  (gth (met 3 up) max-model-id)
    [%| (cat 3 where 'upstream: 1 to 200 bytes')]
  ?.  (wholes j ~['in' 'out' 'cost_in' 'cost_out'])
    [%| (cat 3 where 'prices: whole microdollars')]
  =/  row=model-row
    :*  id
        prov
        up
        (gn j 'in')
        (gn j 'out')
        (gn j 'cost_in')
        (gn j 'cost_out')
        (gb j 'enabled')
        (strings (ga j 'tags'))
    ==
  $(items t.items, i +(i), seen (~(put in seen) id), out [row out])
::  +en-model-row: one catalog row as the owner's page reads it
::
++  en-model-row
  |=  r=model-row
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.r]
      ['provider' s+provider.r]
      ['upstream' s+upstream.r]
      ['in' (en-num in.r)]
      ['out' (en-num out.r)]
      ['cost_in' (en-num cost-in.r)]
      ['cost_out' (en-num cost-out.r)]
      ['enabled' b+enabled.r]
      ['tags' a+(turn tags.r |=(t=@t ^-(json s+t)))]
  ==
++  en-catalog
  |=  cat=(list model-row)
  ^-  json
  [%a (turn cat en-model-row)]
::  +public-catalog: the enabled rows, prices and tags, no costs. This
::  is what every ship may read.
::
++  public-catalog
  |=  cat=(list model-row)
  ^-  json
  :-  %a
  %+  turn  (skim cat |=(r=model-row enabled.r))
  |=  r=model-row
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.r]
      ['provider' s+provider.r]
      ['in' (en-num in.r)]
      ['out' (en-num out.r)]
      ['tags' a+(turn tags.r |=(t=@t ^-(json s+t)))]
  ==
::  +en-models-list: the enabled rows in OpenAI's list shape, each with
::  OpenRouter's pricing strings, so one client reads both
::
++  en-models-list
  |=  cat=(list model-row)
  ^-  json
  =/  rows=(list model-row)  (skim cat |=(r=model-row enabled.r))
  %-  pairs:enjs:format
  :~  ['object' s+'list']
      :-  'data'
      :-  %a
      %+  turn  rows
      |=  r=model-row
      ^-  json
      %-  pairs:enjs:format
      :~  ['id' s+id.r]
          ['object' s+'model']
          ['owned_by' s+provider.r]
          :-  'pricing'
          %-  pairs:enjs:format
          :~  ['prompt' s+(dollars-per-token in.r)]
              ['completion' s+(dollars-per-token out.r)]
          ==
          ['tags' a+(turn tags.r |=(t=@t ^-(json s+t)))]
      ==
  ==
::  +find-model: the enabled row a customer's model id names, or ~
::
++  find-model
  |=  [cat=(list model-row) id=@t]
  ^-  (unit model-row)
  |-  ^-  (unit model-row)
  ?~  cat  ~
  ?:  &(=(id id.i.cat) enabled.i.cat)  `i.cat
  $(cat t.cat)
::  ==  import from a provider
::
::  +import-rows: a provider's GET /models body to catalog rows, every
::  one disabled. OpenRouter's pricing fills the costs and the marked
::  up prices; a provider without prices gives zeros for the owner to
::  type over.
::
++  import-rows
  |=  [provider=@t pct=@ud jon=json]
  ^-  (list model-row)
  %+  murn  (ga jon 'data')
  |=  j=json
  ^-  (unit model-row)
  ?.  ?=([%o *] j)  ~
  =/  id=@t  (gs j 'id')
  ?:  |(=('' id) (gth (met 3 id) max-model-id))  ~
  =/  pricing=json  (gj j 'pricing')
  =/  ci=(unit @ud)  (per-million (gs pricing 'prompt'))
  =/  co=(unit @ud)  (per-million (gs pricing 'completion'))
  ?:  |(?=(~ ci) ?=(~ co))
    `[id provider id 0 0 0 0 | ~]
  `[id provider id (markup-of u.ci pct) (markup-of u.co pct) u.ci u.co | ~]
::  +zdr-ids: the models OpenRouter's /endpoints/zdr lists an endpoint
::  for that keeps nothing, each once
::
++  zdr-ids
  |=  jon=json
  ^-  (set @t)
  %-  silt
  %+  murn  (ga jon 'data')
  |=  j=json
  ^-  (unit @t)
  =/  id=@t  (gs j 'model_id')
  ?:(=('' id) ~ `id)
::  +with-zdr: each of .provider's rows tagged zdr exactly while its
::  upstream model has a ZDR endpoint; its other tags, and every other
::  provider's rows, as they were. An import sets it, since the tag was
::  typed by hand and went stale, and a row new from the import had none.
::
++  with-zdr
  |=  [rows=(list model-row) provider=@t ids=(set @t)]
  ^-  (list model-row)
  %+  turn  rows
  |=  r=model-row
  ?.  =(provider provider.r)  r
  =/  rest=(list @t)  (skip tags.r |=(t=@t =('zdr' t)))
  r(tags ?.((~(has in ids) upstream.r) rest (snoc rest 'zdr')))
::  +merge-import: fresh rows appended to the catalog, leaving every id
::  the owner already priced exactly as it is. A fresh id that another
::  provider's row holds comes in as <provider>/<id>, so two servers
::  offering one model are both sold.
::
++  merge-import
  |=  [cat=(list model-row) fresh=(list model-row)]
  ^-  (list model-row)
  =/  owner=(map @t @t)  (malt (turn cat |=(r=model-row [id.r provider.r])))
  =/  renamed=(list model-row)
    %+  turn  fresh
    |=  r=model-row
    =/  had=(unit @t)  (~(get by owner) id.r)
    ?:  |(?=(~ had) =(u.had provider.r))  r
    r(id (rap 3 provider.r '/' id.r ~))
  ::  an id may come twice in one listing, or in both of OpenRouter's,
  ::  and only the first of it is kept: a duplicate id is a catalog the
  ::  writer refuses whole
  =/  held=(set @t)  ~(key by owner)
  =|  out=(list model-row)
  |-  ^-  (list model-row)
  ?~  renamed  (weld cat (flop out))
  =/  r=model-row  i.renamed
  ?:  |((~(has in held) id.r) (gth (met 3 id.r) max-model-id))
    $(renamed t.renamed)
  $(renamed t.renamed, held (~(put in held) id.r), out [r out])
::  +is-transcription: a row that turns speech into text. It is sold on
::  /v1/audio/transcriptions only, and kept out of the model lists a
::  client offers for chat.
::
++  is-transcription  |=(r=model-row ^-(? (lien tags.r |=(t=@t =('transcription' t)))))
::  +with-transcription: each of .provider's rows whose upstream model
::  OpenRouter lists for transcription, tagged so. OpenRouter's default
::  /models leaves these models out, so the import reads a second list.
::  A tag is only added: a model gone from the list keeps it.
::
++  with-transcription
  |=  [rows=(list model-row) provider=@t ids=(set @t)]
  ^-  (list model-row)
  %+  turn  rows
  |=  r=model-row
  ?.  &(=(provider provider.r) (~(has in ids) upstream.r))  r
  ?:  (is-transcription r)  r
  r(tags (snoc tags.r 'transcription'))
::  ==  a decision on a chat model
::
::  The decisions API (state plus typed questions, answers with their
::  probabilities) is OpenRouter's, for its decision models. A decision
::  tier that names a chat model the catalog sells is asked through
::  that model's provider instead: one chat completion asking for the
::  answers as JSON, read back into the decisions API's shape, so an app
::  calls one route either way. ponytail: the model states its own
::  probabilities; a server that reports logprobs could give truer ones.
::
++  decision-prompt
  ^-  @t
  %+  rap  3
  :~  'You answer typed questions about a state. Reply with one JSON object and nothing else, '
      'with one entry per question key. A noul question gets {"noul": p}, p the probability '
      'from 0 to 1 that the answer is yes. A choice question gets {"choice": c, "probabilities": '
      '{option: p, ...}}, c one of its options, which are the keys of its criteria or the '
      'strings in its options, and the probabilities summing to 1. Read each question\'s '
      'instructions and criteria, and judge from the state alone.'
  ==
::  +decision-chat: a decisions request as that chat completion. On an
::  OpenRouter provider the caller's provider rule rides along and the
::  cost is asked for; another server is sent nothing it may refuse.
::
++  decision-chat
  |=  [upstream=@t jon=json router=?]
  ^-  json
  =/  ask=json
    (pairs:enjs:format ~[['state' (gj jon 'state')] ['questions' (gj jon 'questions')]])
  =/  base=(list [@t json])
    :~  ['model' s+upstream]
        ['temperature' (numb:enjs:format 0)]
        :-  'messages'
        :-  %a
        :~  (pairs:enjs:format ~[['role' s+'system'] ['content' s+decision-prompt]])
            (pairs:enjs:format ~[['role' s+'user'] ['content' s+(en:json:html ask)]])
        ==
    ==
  =/  pro=json  (gj jon 'provider')
  =?  base  &(router ?=([%o *] pro))  (snoc base ['provider' pro])
  =?  base  router  (snoc base ['usage' (pairs:enjs:format ~[['include' b+&]])])
  (pairs:enjs:format base)
::  +decision-answers: the answers out of a chat reply to +decision-chat,
::  one per question asked, each in the decisions API's shape, or ~ when
::  any question has none. A think block before the object and prose
::  around it are skipped.
::
++  decision-answers
  |=  [questions=json body=@t]
  ^-  (unit json)
  ?.  ?=([%o *] questions)  ~
  =/  cs=(list json)  (ga (fall (de:json:html body) ~) 'choices')
  ?~  cs  ~
  =/  text=tape  (trip (gs (gj i.cs 'message') 'content'))
  =/  think=(unit @ud)  (find "</think>" text)
  =?  text  ?=(^ think)  (slag (add u.think 8) text)
  =/  open=(unit @ud)  (find (trip '{') text)
  =/  back=(unit @ud)  (find (trip '}') (flop text))
  ?:  |(?=(~ open) ?=(~ back))  ~
  =/  stop=@ud  (sub (lent text) u.back)
  ?:  (lte stop u.open)  ~
  =/  got=(unit json)  (de:json:html (crip (swag [u.open (sub stop u.open)] text)))
  ?~  got  ~
  =|  out=(list [@t json])
  =/  todo=(list [k=@t q=json])  ~(tap by p.questions)
  |-  ^-  (unit json)
  ?~  todo  `[%o (malt out)]
  =/  a=(unit json)  (decision-answer q.i.todo (gj u.got k.i.todo))
  ?~  a  ~
  $(todo t.todo, out [[k.i.todo u.a] out])
::  +decision-answer: one answer checked against its question
::
++  decision-answer
  |=  [q=json a=json]
  ^-  (unit json)
  =/  type=@t  (gs q 'type')
  ?:  =('noul' type)
    =/  p=json  (gj a 'noul')
    =?  p  ?=([%b *] p)  [%n ?:(p.p '1' '0')]
    ?.  &(?=([%n *] p) (unit-interval p.p))  ~
    `(pairs:enjs:format ~[['noul' p]])
  ::  a question of a type the decisions API does not have is no
  ::  question this route can answer
  ?.  =('choice' type)  ~
  =/  c=@t  (gs a 'choice')
  ?:  =('' c)  ~
  ::  the options are the criteria's keys, or the options list when the
  ::  criteria name none
  =/  crit=json  (gj q 'criteria')
  =/  keys=(list @t)  ?:(?=([%o *] crit) ~(tap in ~(key by p.crit)) ~)
  =/  opts=(list @t)  ?^(keys keys (strings (ga q 'options')))
  =/  known  |=(o=@t |(=(~ opts) !=(~ (find ~[o] opts))))
  ?.  (known c)  ~
  =/  probs=json  (gj a 'probabilities')
  ?.  ?=([%o *] probs)
    `(pairs:enjs:format ~[['choice' s+c] ['probabilities' (pairs:enjs:format ~[[c [%n '1']]])]])
  ::  every probability a number from 0 to 1, on an option
  =/  sane=?
    %+  levy  ~(tap by p.probs)
    |=  [k=@t v=json]
    &(?=([%n *] v) (unit-interval p.v) (known k))
  ?.  sane  ~
  `(pairs:enjs:format ~[['choice' s+c] ['probabilities' probs]])
::  +unit-interval: a JSON number's text from 0 to 1, read by its shape
::  alone: 0, 1, 1.0 and 0.x pass, a sign, an exponent or 1.5 do not
::
++  unit-interval
  |=  t=@t
  ^-  ?
  =/  s=tape  (trip t)
  ?:  |(=("0" s) =("1" s))  &
  ?.  ?=([@ @ *] s)  |
  ?.  =('.' i.t.s)  |
  ?:  =('0' i.s)  (levy t.t.s |=(c=@ &((gte c '0') (lte c '9'))))
  ?:  =('1' i.s)  (levy t.t.s |=(c=@ =('0' c)))
  |
::  +id-ok: an id a payment rail gave us (a session, invoice, intent or
::  charge), safe in a URL path: letters, digits, _ and -, at most 255.
::  vere decodes a path segment before it sends it, so an id with a
::  slash would reach another endpoint with the vendor's key.
::
++  id-ok
  |=  t=@t
  ^-  ?
  =/  n=@ud  (met 3 t)
  ?&  (gth n 0)
      (lte n 255)
      %+  levy  (trip t)
      |=  c=@
      ?|  &((gte c 'a') (lte c 'z'))
          &((gte c 'A') (lte c 'Z'))
          &((gte c '0') (lte c '9'))
          =('_' c)
          =('-' c)
      ==
  ==
::  +speech-named: the upstream ids among .rows whose name says speech
::  to text, the way Talon tells them. A provider that is not
::  OpenRouter lists its whisper models with its chat models and marks
::  nothing, so the name is all there is. ponytail: a name rule; a
::  speech model named otherwise is tagged by hand in the catalog.
::
++  speech-named
  |=  rows=(list model-row)
  ^-  (set @t)
  %-  silt
  %+  murn  rows
  |=  r=model-row
  ^-  (unit @t)
  =/  low=tape  (cass (trip upstream.r))
  ?.  |(?=(^ (find "whisper" low)) ?=(^ (find "transcribe" low)))  ~
  `upstream.r
::  ==  an upstream answer
::
::  +read-usage: the token counts an upstream reported, or ~ when it
::  reported none. completion_tokens is absent on an embedding.
::
++  read-usage
  |=  body=@t
  ^-  (unit [in=@ud out=@ud])
  =/  jon=json  (fall (de:json:html body) ~)
  =/  usage=json  (gj jon 'usage')
  ?.  ?=([%o *] usage)  ~
  ::  OpenAI's chat names; speech to text and some servers say input
  ::  and output instead
  ?:  (has-key usage 'prompt_tokens')
    `[(gn usage 'prompt_tokens') (gn usage 'completion_tokens')]
  ?.  (has-key usage 'input_tokens')  ~
  `[(gn usage 'input_tokens') (gn usage 'output_tokens')]
::  +read-error: what an upstream said went wrong, or ''
::
++  read-error
  |=  body=@t
  ^-  @t
  =/  jon=json  (fall (de:json:html body) ~)
  =/  err=json  (gj jon 'error')
  =/  inner=@t  (gs err 'message')
  ?.  =('' inner)  inner
  (gs jon 'message')
::  +swap-model: the customer's body as it goes upstream: our catalog
::  id replaced by the provider's, and stream dropped, since iris
::  answers whole bodies. usage and provider are OpenRouter's own
::  request fields: a strict server (Gemini's OpenAI route) is reported
::  to refuse fields it does not know, so only OpenRouter is sent them.
::  Everything else passes through untouched.
::
++  swap-model
  |=  [jon=json upstream=@t router=?]
  ^-  json
  ?.  ?=([%o *] jon)  jon
  =/  m=(map @t json)  (~(del by p.jon) 'stream')
  =?  m  !router  (~(del by (~(del by m) 'usage')) 'provider')
  [%o (~(put by m) 'model' s+upstream)]
::  +is-stream: did the customer ask for a stream
::
++  is-stream  |=(jon=json ^-(? (gb jon 'stream')))
::  +decisions-url: the decisions route beside a chat base: a trailing
::  /v1 becomes /alpha/decisions. A full /alpha/decisions or /systemone
::  endpoint is kept as given. OpenRouter's base gives its own route
::  and the proxy's base gives the proxy's, so one rule serves both.
::
++  decisions-url
  |=  base=@t
  ^-  @t
  =/  b=@t  (no-slash base)
  =/  n=@ud  (met 3 b)
  ?:  &((gte n 16) =('/alpha/decisions' (cut 3 [(sub n 16) 16] b)))  b
  ?:  &((gte n 10) =('/systemone' (cut 3 [(sub n 10) 10] b)))  b
  =?  b  &((gte n 3) =('/v1' (cut 3 [(sub n 3) 3] b)))  (end [3 (sub n 3)] b)
  (cat 3 b '/alpha/decisions')
::  +pick-decision-provider: which provider serves a decisions-API model
::  that is not a chat row in the catalog. Priority: an explicit
::  decision_provider setting, a decisions provider naming this model,
::  the OpenRouter lease provider, any OpenRouter provider, a decisions
::  provider with no fixed model, any decisions provider. Ties go in
::  sorted id order so map order never picks at random.
::
++  pick-decision-provider
  |=  [pm=(map @t provider) dp=@t lp=@t model=@t]
  ^-  (unit provider)
  =/  explicit=(unit provider)  ?:(=('' dp) ~ (~(get by pm) dp))
  ?:  &(?=(^ explicit) (is-decisions-provider u.explicit))  explicit
  =/  all=(list provider)
    (turn (sort ~(tap by pm) |=([a=[k=@t *] b=[k=@t *]] (aor k.a k.b))) tail)
  =/  decs=(list provider)  (skim all |=(p=provider ?=(%decisions kind.p)))
  =/  exact=(list provider)
    ?:  =('' model)  ~
    (skim decs |=(p=provider =(model model.p)))
  ?^  exact  `i.exact
  =/  lease=(unit provider)  ?:(=('' lp) ~ (~(get by pm) lp))
  ?:  &(?=(^ lease) ?=(%openrouter kind.u.lease))  lease
  =/  routers=(list provider)  (skim all |=(p=provider ?=(%openrouter kind.p)))
  ?^  routers  `i.routers
  =/  open=(list provider)  (skim decs |=(p=provider =('' model.p)))
  ?^  open  `i.open
  ?~(decs ~ `i.decs)
::  +decision-test-body: one tiny noul question to test a decisions
::  endpoint
::
++  decision-test-body
  |=  model=@t
  ^-  json
  %-  pairs:enjs:format
  :~  ['model' s+model]
      ['state' (pairs:enjs:format ~[['message' s+'Connection test.']])]
      :-  'questions'
      %-  pairs:enjs:format
      :~  :-  'ok'
          %-  pairs:enjs:format
          :~  ['type' s+'noul']
              ['instructions' s+'Is this a connection test?']
              :-  'criteria'
              %-  pairs:enjs:format
              :~  ['true' s+'The state says it is a connection test']
                  ['false' s+'Otherwise']
              ==
          ==
      ==
  ==
::  +decision-test-text: a one-line summary of a decisions test answer,
::  or ~ when the body carries no answers object
::
++  decision-test-text
  |=  ans=json
  ^-  (unit @t)
  =/  answers=json  (gj ans 'answers')
  ?.  &(?=([%o *] answers) !=(~ p.answers))  ~
  =/  ok=json  (gj answers 'ok')
  =/  n=json  (gj ok 'noul')
  ?:  ?=([%n *] n)  `(cat 3 'decisions ok: ' p.n)
  =/  y=json  (gj ok 'yes')
  ?:  ?=([%n *] y)  `(cat 3 'decisions ok: ' p.y)
  `'decisions ok'
::  +audio-form: OpenRouter's JSON transcription body as the multipart
::  form OpenAI's API and the servers that copy it read: the model, a
::  language or prompt when given, a JSON answer, and the audio decoded
::  into a file. ~ when the audio is not base64 or its format is not a
::  short lowercase word. ponytail: a fixed boundary; a clip holding
::  these exact bytes would break the form, and none will.
::
++  audio-form
  |=  jon=json
  ^-  (unit [type=@t body=octs])
  =/  audio=json  (gj jon 'input_audio')
  =/  fmt=@t  (gs audio 'format')
  ?:  |(=('' fmt) (gth (met 3 fmt) 8))  ~
  ?.  (levy (trip fmt) |=(c=@ |(&((gte c 'a') (lte c 'z')) &((gte c '0') (lte c '9')))))  ~
  =/  raw=(unit octs)  (de:base64:mimes:html (gs audio 'data'))
  ?~  raw  ~
  =/  edge=@t  'armillary-0b7e2c94d1f6a35e'
  ::  a value loses any line break, so a prompt cannot open a field
  ::  of its own
  =/  field
    |=  [k=@t v=@t]
    =/  flat=@t  (crip (skip (trip v) |=(c=@ |(=(c 10) =(c 13)))))
    (rap 3 '--' edge '\0d\0aContent-Disposition: form-data; name="' k '"\0d\0a\0d\0a' flat '\0d\0a' ~)
  =/  extra=(list @t)
    %+  murn  ~['language' 'prompt']
    |=  k=@t
    =/  v=@t  (gs jon k)
    ?:(=('' v) ~ `(field k v))
  =/  top=@t
    %+  rap  3
    ;:  weld
      ~[(field 'model' (gs jon 'model')) (field 'response_format' 'json')]
      extra
      :~  '--'  edge
          '\0d\0aContent-Disposition: form-data; name="file"; filename="audio.'  fmt
          '"\0d\0aContent-Type: application/octet-stream\0d\0a\0d\0a'
      ==
    ==
  =/  tail=@t  (rap 3 '\0d\0a--' edge '--\0d\0a' ~)
  =/  parts=(list octs)  ~[(as-octs:mimes:html top) u.raw (as-octs:mimes:html tail)]
  :-  ~
  :-  (cat 3 'multipart/form-data; boundary=' edge)
  [(roll (turn parts head) add) (can 3 parts)]
::  ==  the ledger
::
+$  row
  $:  kind=?(%credit %debit %refund)
      amount=@ud
      cost=@ud
      model=@t
      in=@ud
      out=@ud
      mode=@t
      rail=@t
      ref=@t
      note=@t
      at=@da
  ==
::  ==  usage by day, for the Data view
::
+$  day-sum  [spent=@ud cost=@ud reqs=@ud in=@ud out=@ud credit=@ud]
+$  model-sum  [spent=@ud reqs=@ud in=@ud out=@ud]
::  +daily-usage: ledger rows as one row per UTC day over the last
::  .days, oldest first: what was spent, how many requests, the tokens
::  each way and what was credited, with the provider's cost when
::  .vendor; a day with nothing is zeros. And a total per model over the
::  same days, most spent first. A lease's spend arrives every ten
::  minutes as one debit with no tokens, model openrouter.
::
++  daily-usage
  |=  [rows=(list row) now=@da days=@ud vendor=?]
  ^-  json
  =/  n=@ud  (max 1 days)
  =/  day0=@da  (sub (sub now (mod now ~d1)) (mul ~d1 (dec n)))
  =/  acc=[d=(map @ud day-sum) m=(map @t model-sum)]
    %+  roll  rows
    |=  [r=row acc=[d=(map @ud day-sum) m=(map @t model-sum)]]
    ?:  (lth at.r day0)  acc
    =/  i=@ud  (div (sub at.r day0) ~d1)
    ?:  (gte i n)  acc
    =/  cur=day-sum  (~(gut by d.acc) i *day-sum)
    ?:  ?=(%credit kind.r)
      acc(d (~(put by d.acc) i cur(credit (add credit.cur amount.r))))
    ?.  ?=(%debit kind.r)  acc
    =/  ms=model-sum  (~(gut by m.acc) model.r *model-sum)
    ::  a request is a call through the proxy; a lease's ten minute charge
    ::  and a compaction's summary spend, but are no request, as in the
    ::  owner's report
    =/  call=@ud  ?:(=('proxy' mode.r) 1 0)
    %=  acc
      d  %+  ~(put by d.acc)  i
         cur(spent (add spent.cur amount.r), cost (add cost.cur cost.r), reqs (add reqs.cur call), in (add in.cur in.r), out (add out.cur out.r))
      m  %+  ~(put by m.acc)  model.r
         ms(spent (add spent.ms amount.r), reqs (add reqs.ms call), in (add in.ms in.r), out (add out.ms out.r))
    ==
  =/  series=(list json)
    %+  turn  (gulf 0 (dec n))
    |=  i=@ud
    =/  s=day-sum  (~(gut by d.acc) i *day-sum)
    %-  pairs:enjs:format
    %+  weld
      ^-  (list [@t json])
      :~  ['day' s+(end [3 10] (en-iso (add day0 (mul ~d1 i))))]
          ['spent' (en-num spent.s)]
          ['requests' (en-num reqs.s)]
          ['in' (en-num in.s)]
          ['out' (en-num out.s)]
          ['credited' (en-num credit.s)]
      ==
    ^-  (list [@t json])
    ?.(vendor ~ ~[['cost' (en-num cost.s)]])
  =/  ranked=(list [k=@t v=model-sum])
    %+  sort  ~(tap by m.acc)
    |=([a=[k=@t v=model-sum] b=[k=@t v=model-sum]] (gth spent.v.a spent.v.b))
  =/  models=(list json)
    %+  turn  (scag 12 ranked)
    |=  [k=@t v=model-sum]
    %-  pairs:enjs:format
    :~  ['model' s+k]
        ['spent' (en-num spent.v)]
        ['requests' (en-num reqs.v)]
        ['in' (en-num in.v)]
        ['out' (en-num out.v)]
    ==
  %-  pairs:enjs:format
  :~  ['from' s+(end [3 10] (en-iso day0))]
      ['days' (en-num n)]
      ['series' a+series]
      ['models' a+models]
  ==
::  what a ledger grub holds: a version head in front of the shape, so
::  a later shape is told apart by the reader instead of clamming by
::  luck
::
+$  stored-row  [%1 =row]
::  +read-row: a stored noun to a row, or ~
::
++  read-row
  |=  n=*
  ^-  (unit row)
  =/  r  (mule |.(;;(stored-row n)))
  ?:(?=(%& -.r) `row.p.r ~)
::  +en-row, +de-row: a ledger row as JSON
::
++  en-row
  |=  r=row
  ^-  json
  %-  pairs:enjs:format
  :~  ['kind' s+`@t`kind.r]
      ['amount' (en-num amount.r)]
      ['cost' (en-num cost.r)]
      ['model' s+model.r]
      ['in' (en-num in.r)]
      ['out' (en-num out.r)]
      ['mode' s+mode.r]
      ['rail' s+rail.r]
      ['ref' s+ref.r]
      ['note' s+note.r]
      ['at' (en-time at.r)]
  ==
++  de-row
  |=  jon=json
  ^-  (each row @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  =/  kind=@t  (gs jon 'kind')
  ?.  ?|(=('credit' kind) =('debit' kind) =('refund' kind))
    [%| 'kind: credit, debit or refund']
  =/  akind=?(%credit %debit %refund)
    ?:(=('credit' kind) %credit ?:(=('debit' kind) %debit %refund))
  =/  at=(unit @da)  (gt jon 'at')
  ?~  at  [%| 'at: an ISO 8601 UTC time is required']
  :-  %&
  :*  akind
      (gn jon 'amount')
      (gn jon 'cost')
      (gs jon 'model')
      (gn jon 'in')
      (gn jon 'out')
      (gs jon 'mode')
      (gs jon 'rail')
      (gs jon 'ref')
      (gs jon 'note')
      u.at
  ==
::  +fold-balance: credits minus debits minus refunds. Signed, since a
::  request in flight may take the balance below zero.
::
++  fold-balance
  |=  rows=(list row)
  ^-  @sd
  =/  acc=@sd  --0
  |-  ^-  @sd
  ?~  rows  acc
  =/  amt=@sd  (sun:si amount.i.rows)
  =/  next=@sd  ?:(=(%credit kind.i.rows) (sum:si acc amt) (dif:si acc amt))
  $(rows t.rows, acc next)
::  +month-start: the first second of the month a time falls in, which
::  is where a summary row is filed
::
++  month-start
  |=  at=@da
  ^-  @da
  =/  dat=date  (yore at)
  (year dat(t [1 0 0 0 ~]))
::  +month-of: that month as yyyy-mm, which is what a summary ref names
::
++  month-of
  |=  at=@da
  ^-  @t
  =/  dat=date  (yore at)
  =/  yr=tape  (a-co:co y.dat)
  =/  mo=tape  ?:((lth m.dat 10) ['0' (a-co:co m.dat)] (a-co:co m.dat))
  (crip :(weld yr "-" mo))
::  +is-summary: was this row written by a compaction
::
++  is-summary
  |=  ref=@t
  ^-  ?
  =("compact-" (scag 8 (trip ref)))
::  +summary-count: how many rows a summary stands for, from its note
::  ("12 rows"); a row that is no summary stands for itself
::
++  summary-count
  |=  r=row
  ^-  @ud
  ?.  (is-summary ref.r)  1
  =/  t=tape  (trip note.r)
  (fall (rush (crip (scag (fall (find " " t) (lent t)) t)) dem) 1)
::  +compact-fold: old charges folded to one summary per month. Answers
::  the summaries to write and the grub names they replace, so the
::  caller writes and culls and the arithmetic stays pure.
::
::    Only charges fold. A credit or a refund is one row per payment,
::    and its ref is what stops a payment being credited twice, so it
::    is kept however old. A month's summary folds again with that
::    month's newly old rows, so each month converges to one row; a
::    month with nothing new is left alone rather than rewritten.
::
++  compact-fold
  |=  [rows=(list [name=@ta =row]) cutoff=@da]
  ^-  [fresh=(list row) stale=(list @ta)]
  =/  grouped=(map @da (list [name=@ta =row]))
    %+  roll  rows
    |=  [[nam=@ta r=row] acc=(map @da (list [name=@ta =row]))]
    ?.  &(?=(%debit kind.r) (lth at.r cutoff))  acc
    =/  k=@da  (month-start at.r)
    (~(put by acc) k [[nam r] (fall (~(get by acc) k) ~)])
  =/  months=(list [when=@da grp=(list [name=@ta =row])])
    (sort ~(tap by grouped) |=([a=[@da *] b=[@da *]] (lth -.a -.b)))
  =|  fresh=(list row)
  =|  stale=(list @ta)
  |-  ^-  [fresh=(list row) stale=(list @ta)]
  ?~  months  [(flop fresh) stale]
  =/  grp=(list [name=@ta =row])  grp.i.months
  =/  sums=@ud  (lent (skim grp |=([* r=row] (is-summary ref.r))))
  ?.  |((lth sums (lent grp)) (gth sums 1))  $(months t.months)
  =/  tot=[amount=@ud cost=@ud n=@ud]
    %+  roll  grp
    |=  [[* r=row] t=[amount=@ud cost=@ud n=@ud]]
    [(add amount.t amount.r) (add cost.t cost.r) (add n.t (summary-count r))]
  =/  sum=row
    :*  %debit
        amount.tot
        cost.tot
        ''
        0
        0
        ''
        ''
        (rap 3 'compact-' (month-of when.i.months) '-debit' ~)
        (crip (weld (a-co:co n.tot) " rows"))
        when.i.months
    ==
  %=  $
    months  t.months
    fresh   [sum fresh]
    stale   (weld (turn grp |=([nam=@ta *] nam)) stale)
  ==
::  +row-name: the grub name a ledger row lives under. The seconds sort
::  the directory; n is bumped by the writer while the name exists.
::
++  row-name
  |=  [at=@da n=@ud]
  ^-  @ta
  =/  secs=tape  (a-co:co (unix-secs at))
  =/  nth=tape   (a-co:co n)
  `@ta`(crip (weld secs (weld "-" nth)))
::  ==  the report
::
::  +$  report: what a window of ledger rows adds up to. Credits are
::  split by the rail that brought them in; a summary row written by a
::  compaction counts by its kind and its amounts and carries no model.
::
+$  report
  $:  stripe=@ud
      btcpay=@ud
      owner=@ud
      stub=@ud
      other=@ud
      charged=@ud
      cost=@ud
      refunds=@ud
      requests=@ud
      tokens-in=@ud
      tokens-out=@ud
      lease-spend=@ud
      models=(map @t [charged=@ud cost=@ud requests=@ud])
  ==
::  +report-add: one account's rows folded into a running report, so the
::  caller walks the accounts and the arithmetic stays here
::
++  report-add
  |=  [rep=report rows=(list row) since=@da]
  ^-  report
  ?~  rows  rep
  =/  r=row  i.rows
  ?:  (lth at.r since)  $(rows t.rows)
  =/  next=report
    ?-    kind.r
        %credit
      ?:  =('stripe' rail.r)  rep(stripe (add stripe.rep amount.r))
      ?:  =('btcpay' rail.r)  rep(btcpay (add btcpay.rep amount.r))
      ?:  =('owner' rail.r)   rep(owner (add owner.rep amount.r))
      ?:  =('stub' rail.r)    rep(stub (add stub.rep amount.r))
      rep(other (add other.rep amount.r))
        %refund
      rep(refunds (add refunds.rep amount.r))
        %debit
      =/  cur=[charged=@ud cost=@ud requests=@ud]
        (fall (~(get by models.rep) model.r) [0 0 0])
      =/  proxied=?  =('proxy' mode.r)
      =/  leased=?   =('lease' mode.r)
      %=  rep
        charged      (add charged.rep amount.r)
        cost         (add cost.rep cost.r)
        requests     ?:(proxied +(requests.rep) requests.rep)
        tokens-in    (add tokens-in.rep in.r)
        tokens-out   (add tokens-out.rep out.r)
        lease-spend  ?:(leased (add lease-spend.rep amount.r) lease-spend.rep)
          models
        ?:  =('' model.r)  models.rep
        %+  ~(put by models.rep)  model.r
        :+  (add charged.cur amount.r)
          (add cost.cur cost.r)
        ?:(proxied +(requests.cur) requests.cur)
      ==
    ==
  $(rows t.rows, rep next)
::  +top-models: the ten models by what they charged, the id breaking a
::  tie so two runs over the same rows print the same order
::
++  top-models
  |=  m=(map @t [charged=@ud cost=@ud requests=@ud])
  ^-  (list [@t [charged=@ud cost=@ud requests=@ud]])
  %+  scag  10
  %+  sort  ~(tap by m)
  |=  [x=[k=@t v=[charged=@ud cost=@ud requests=@ud]] y=[k=@t v=[charged=@ud cost=@ud requests=@ud]]]
  ^-  ?
  ?:  =(charged.v.x charged.v.y)  (aor k.x k.y)
  (gth charged.v.x charged.v.y)
::  +en-report: the report as the owner's page reads it. Margin is
::  signed: a markup below a hundred sells at a loss and says so.
::
++  en-report
  |=  [rep=report accounts=@ud days=@ud]
  ^-  json
  =/  margin=@sd  (dif:si (sun:si charged.rep) (sun:si cost.rep))
  =/  tops=(list json)
    %+  turn  (top-models models.rep)
    |=  [id=@t v=[charged=@ud cost=@ud requests=@ud]]
    ^-  json
    %-  pairs:enjs:format
    :~  ['model' s+id]
        ['charged' (en-num charged.v)]
        ['cost' (en-num cost.v)]
        ['requests' (en-num requests.v)]
    ==
  %-  pairs:enjs:format
  :~  ['days' (en-num days)]
      :-  'credits'
      %-  pairs:enjs:format
      :~  ['stripe' (en-num stripe.rep)]
          ['btcpay' (en-num btcpay.rep)]
          ['owner' (en-num owner.rep)]
          ['stub' (en-num stub.rep)]
          ['other' (en-num other.rep)]
      ==
      ['charged' (en-num charged.rep)]
      ['cost' (en-num cost.rep)]
      ['margin' (en-sd margin)]
      ['refunds' (en-num refunds.rep)]
      ['requests' (en-num requests.rep)]
      ['tokens_in' (en-num tokens-in.rep)]
      ['tokens_out' (en-num tokens-out.rep)]
      ['lease_spend' (en-num lease-spend.rep)]
      ['accounts' (en-num accounts)]
      ['top_models' a+tops]
  ==
::  ==  accounts
::
::    The three Stripe fields are the account's half of a subscription:
::    the customer and the subscription ids Stripe gave us, and when the
::    period it is paid for runs out. A customer-facing view never shows
::    the ids; +en-subscription with with-id false is what it carries.
::
+$  account
  $:  ship=@p
      balance=@sd
      made=@da
      seen=(unit @da)
      closed=?
      plan=@t
      stripe-customer=@t
      stripe-subscription=@t
      renews=(unit @da)
  ==
++  en-account
  |=  a=account
  ^-  json
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p ship.a)]
      ['balance' (en-sd balance.a)]
      ['made' (en-time made.a)]
      ['seen' (en-maybe-time seen.a)]
      ['closed' b+closed.a]
      ['plan' s+plan.a]
      ['stripe_customer' s+stripe-customer.a]
      ['stripe_subscription' s+stripe-subscription.a]
      ['renews' (en-maybe-time renews.a)]
  ==
++  de-account
  |=  jon=json
  ^-  (unit account)
  ?.  ?=([%o *] jon)  ~
  =/  who=(unit @p)  (slaw %p (gs jon 'ship'))
  ?~  who  ~
  =/  made=(unit @da)  (gt jon 'made')
  ?~  made  ~
  :-  ~
  :*  u.who
      (gsd jon 'balance')
      u.made
      (gt jon 'seen')
      (gb jon 'closed')
      (gs jon 'plan')
      (gs jon 'stripe_customer')
      (gs jon 'stripe_subscription')
      (gt jon 'renews')
  ==
::  +en-subscription: an account's subscription as a read route answers
::  it. with-id is the owner's view; the customer's own view leaves the
::  Stripe ids out, since they are ours and not its business.
::
++  en-subscription
  |=  [sub=@t renews=(unit @da) with-id=?]
  ^-  json
  =/  rows=(list [@t json])
    :~  ['active' b+!=('' sub)]
        ['renews' (en-maybe-time renews)]
    ==
  (pairs:enjs:format ?.(with-id rows (snoc rows ['id' s+sub])))
::  +en-account-summary: one line of the accounts list
::
::  +lease-state: one word for the list. none, active, disabled, or
::  stale when the tick has not read the key in over twenty minutes,
::  which means the ten minute reconcile missed twice.
::
++  lease-state
  |=  [l=(unit lease) now=@da]
  ^-  @t
  ?~  l  'none'
  ?:  disabled.u.l  'disabled'
  ?:  (gth now (add checked.u.l ~m20))  'stale'
  'active'
++  en-account-summary
  |=  [a=account keys=@ud]
  ^-  json
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p ship.a)]
      ['balance' (en-sd balance.a)]
      ['keys' (en-num keys)]
      ['made' (en-time made.a)]
      ['seen' (en-maybe-time seen.a)]
      ['closed' b+closed.a]
      ['plan' s+plan.a]
      ['subscription' (en-subscription stripe-subscription.a renews.a &)]
  ==
::  ==  settings
::
::  own-free: a call on a key this ship's own account holds is not
::  charged, for an owner running their own inference. Off by default,
::  so a vendor buying from itself to test its rails still pays.
::
::  stub-open: stub mode credits another ship's checkout too. Stub mode
::  moves no money, so by default it credits this ship's own account
::  alone; this is for the two-ship test rig and nothing else.
::
+$  settings
  $:  markup=@ud
      min-topup=@ud
      public-url=@t
      mode=?(%stub %live)
      refuse-comets=?
      stripe-key=@t
      stripe-webhook-secret=@t
      stripe-url=@t
      btcpay-url=@t
      btcpay-store=@t
      btcpay-key=@t
      btcpay-webhook-secret=@t
      lease-provider=@t
      decision-provider=@t
      stripe-minutes=@ud
      btcpay-minutes=@ud
      own-free=?
      stub-open=?
  ==
::  +stripe-base: where Stripe's API lives. A blank stripe_url is the
::  real one; the gate points it at the stub instead.
::
++  stripe-base  'https://api.stripe.com'
::  +no-slash: a base url without its trailing slash, so a route glued
::  on to it never carries two
::
++  no-slash
  |=  t=@t
  ^-  @t
  =/  tap=tape  (trip t)
  ?~  tap  t
  ?.  =('/' (rear `tape`tap))  t
  (crip (snip `tape`tap))
::  +starter-settings: what a fresh install holds.
::
++  starter-settings
  ^-  json
  %-  pairs:enjs:format
  :~  ['markup_pct' (en-num 130)]
      ['min_topup' (en-num 5.000.000)]
      ['public_url' s+'']
      ['mode' s+'stub']
      ['refuse_comets' b+|]
      ['stripe_key' s+'']
      ['stripe_webhook_secret' s+'']
      ['stripe_url' s+stripe-base]
      ['btcpay_url' s+'']
      ['btcpay_store' s+'']
      ['btcpay_key' s+'']
      ['btcpay_webhook_secret' s+'']
      ['lease_provider' s+'']
      ['decision_provider' s+'']
      ['stripe_minutes' (en-num 1.440)]
      ['btcpay_minutes' (en-num 60)]
      ['own_free' b+|]
      ['stub_open' b+|]
  ==
++  de-settings
  |=  jon=json
  ^-  (each settings @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  ?.  (wholes jon ~['markup_pct' 'min_topup' 'stripe_minutes' 'btcpay_minutes'])
    [%| 'markup_pct, min_topup and the minutes: whole numbers']
  =/  pct=@ud  (gn jon 'markup_pct')
  ?:  =(0 pct)  [%| 'markup_pct: a whole percent above zero']
  =/  mode=@t  (gs jon 'mode')
  ?.  |(=('stub' mode) =('live' mode))  [%| 'mode: stub or live']
  =/  url=@t  (gs jon 'public_url')
  ?:  (gth (met 3 url) max-url)  [%| 'public_url: at most 500 bytes']
  =/  sur=@t  (gs jon 'stripe_url')
  ?:  (gth (met 3 sur) max-url)  [%| 'stripe_url: at most 500 bytes']
  =/  bur=@t  (gs jon 'btcpay_url')
  ?:  (gth (met 3 bur) max-url)  [%| 'btcpay_url: at most 500 bytes']
  =/  bst=@t  (gs jon 'btcpay_store')
  ?:  (gth (met 3 bst) max-id)  [%| 'btcpay_store: at most 64 bytes']
  =/  dp=@t  (gs jon 'decision_provider')
  ?:  (gth (met 3 dp) max-id)  [%| 'decision_provider: at most 64 bytes']
  =/  amode=?(%stub %live)  ?:(=('live' mode) %live %stub)
  :-  %&
  :*  pct
      (gn jon 'min_topup')
      url
      amode
      (gb jon 'refuse_comets')
      (gs jon 'stripe_key')
      (gs jon 'stripe_webhook_secret')
      ?:(=('' sur) stripe-base sur)
      (no-slash bur)
      bst
      (gs jon 'btcpay_key')
      (gs jon 'btcpay_webhook_secret')
      (gs jon 'lease_provider')
      dp
      ?.((has-key jon 'stripe_minutes') 1.440 (gn jon 'stripe_minutes'))
      ?.((has-key jon 'btcpay_minutes') 60 (gn jon 'btcpay_minutes'))
      (gb jon 'own_free')
      (gb jon 'stub_open')
  ==
++  en-settings
  |=  s=settings
  ^-  json
  %-  pairs:enjs:format
  :~  ['markup_pct' (en-num markup.s)]
      ['min_topup' (en-num min-topup.s)]
      ['public_url' s+public-url.s]
      ['mode' s+`@t`mode.s]
      ['refuse_comets' b+refuse-comets.s]
      ['stripe_key' s+stripe-key.s]
      ['stripe_webhook_secret' s+stripe-webhook-secret.s]
      ['stripe_url' s+stripe-url.s]
      ['btcpay_url' s+btcpay-url.s]
      ['btcpay_store' s+btcpay-store.s]
      ['btcpay_key' s+btcpay-key.s]
      ['btcpay_webhook_secret' s+btcpay-webhook-secret.s]
      ['lease_provider' s+lease-provider.s]
      ['decision_provider' s+decision-provider.s]
      ['stripe_minutes' (en-num stripe-minutes.s)]
      ['btcpay_minutes' (en-num btcpay-minutes.s)]
      ['own_free' b+own-free.s]
      ['stub_open' b+stub-open.s]
  ==
::  ==  plans
::
::  +$  plan: one thing a customer may buy. A topup plan credits its
::  credit once; a subscription credits it every time Stripe reports its
::  invoice paid. stripe-price is the Price id on Stripe, filled in by
::  the owner's Create on Stripe button or pasted; it is an identifier,
::  not a secret.
::
+$  plan
  $:  id=@t
      name=@t
      kind=?(%topup %subscription)
      price=@ud
      credit=@ud
      interval=@t
      stripe-price=@t
  ==
++  de-plan
  |=  jon=json
  ^-  (each plan @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  =/  id=@t  (gs jon 'id')
  ?:  |(=('' id) (gth (met 3 id) max-id))  [%| 'id: 1 to 64 bytes']
  =/  kind=@t  (gs jon 'kind')
  ?.  |(=('topup' kind) =('subscription' kind))
    [%| 'kind: topup or subscription']
  ?.  (wholes jon ~['price' 'credit'])  [%| 'price and credit: whole microdollars']
  =/  price=@ud  (gn jon 'price')
  ?:  =(0 price)  [%| 'price: above zero']
  =/  credit=@ud  (gn jon 'credit')
  ?:  =(0 credit)  [%| 'credit: above zero']
  =/  interval=@t  (gs jon 'interval')
  =/  subs=?  =('subscription' kind)
  ?:  &(subs !|(=('month' interval) =('year' interval)))
    [%| 'interval: month or year']
  =/  name=@t  ?:(=('' (gs jon 'name')) id (gs jon 'name'))
  ?:  (gth (met 3 name) max-name)  [%| 'name: 1 to 200 bytes']
  =/  akind=?(%topup %subscription)  ?:(subs %subscription %topup)
  [%& [id name akind price credit ?:(subs interval '') (gs jon 'stripe_price')]]
++  en-plan
  |=  p=plan
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.p]
      ['name' s+name.p]
      ['kind' s+`@t`kind.p]
      ['price' (en-num price.p)]
      ['credit' (en-num credit.p)]
      ['interval' s+interval.p]
      ['stripe_price' s+stripe-price.p]
  ==
::  +de-plan-stored: a stored plan row back to its shape
::
++  de-plan-stored
  |=  jon=json
  ^-  (unit plan)
  =/  got  (de-plan jon)
  ?:(?=(%| -.got) ~ `p.got)
::  +en-plans-public: what a customer ship reads. Every field is here:
::  nothing on a plan is a secret, and the Price id is what a checkout
::  names out loud.
::
++  en-plans-public
  |=  plans=(list plan)
  ^-  json
  [%a (turn plans en-plan)]
::  +plans-sorted: the rows of plans.json by id, so a page and a gate
::  see the same order every time
::
++  plans-sorted
  |=  jon=json
  ^-  (list plan)
  =/  pm=(map @t json)  ?:(?=([%o *] jon) p.jon ~)
  %+  murn  (sort ~(tap by pm) |=([a=[k=@t *] b=[k=@t *]] (aor k.a k.b)))
  |=  [k=@t j=json]
  ^-  (unit plan)
  (de-plan-stored j)
::  +find-plan: the plan a customer named, or ~
::
++  find-plan
  |=  [plans=(list plan) id=@t]
  ^-  (unit plan)
  |-  ^-  (unit plan)
  ?~  plans  ~
  ?:  =(id id.i.plans)  `i.plans
  $(plans t.plans)
::  +plan-by-price: the plan a Stripe Price id names, or ~
::
++  plan-by-price
  |=  [plans=(list plan) price=@t]
  ^-  (unit plan)
  ?:  =('' price)  ~
  |-  ^-  (unit plan)
  ?~  plans  ~
  ?:  =(price stripe-price.i.plans)  `i.plans
  $(plans t.plans)
::  ==  the audit ring
::
::  +ring-push: newest first, trimmed to a cap
::
++  ring-push
  |=  [ring=json entry=json cap=@ud]
  ^-  json
  =/  cur=(list json)  ?:(?=([%a *] ring) p.ring ~)
  [%a (scag cap `(list json)`[entry cur])]
::  +trail-entry: one audit row. A secret never reaches here: the
::  writer passes the op, the ship and the amount and nothing else.
::
++  trail-entry
  |=  [op=@t ok=? why=@t ship=@t amount=@sd at=@da]
  ^-  json
  %-  pairs:enjs:format
  :~  ['op' s+op]
      ['ok' b+ok]
      ['why' s+why]
      ['ship' s+ship]
      ['amount' (en-sd amount)]
      ['at' (en-time at)]
  ==
::  ==  the writer's ops
::
::  +de-op: which op a poke carries
::
++  de-op  |=(jon=json ^-(@t (gs jon 'op')))
::  +ship-field: a ship named in an op, or the field that failed
::
++  ship-field
  |=  jon=json
  ^-  (each @p @t)
  =/  raw=@t  (gs jon 'ship')
  ?:  =('' raw)  [%| 'ship: not an @p']
  =/  who=(unit @p)  (slaw %p raw)
  ?~(who [%| 'ship: not an @p'] [%& u.who])
::  +de-op-provider: the set-provider payload
::
++  de-op-provider
  |=  jon=json
  ^-  (each provider @t)
  (de-provider (gj jon 'provider'))
::  +de-op-drop: the drop-provider payload, an id
::
++  de-op-drop
  |=  jon=json
  ^-  (each @t @t)
  =/  id=@t  (gs jon 'id')
  ?:  |(=('' id) (gth (met 3 id) max-id))  [%| 'id: 1 to 64 bytes']
  [%& id]
::  +de-op-catalog: the set-catalog payload
::
++  de-op-catalog
  |=  jon=json
  ^-  (each (list model-row) @t)
  (de-catalog (gj jon 'catalog'))
::  +de-op-account: the open-account and close-account payload
::
++  de-op-account
  |=  jon=json
  ^-  (each @p @t)
  (ship-field jon)
::  +de-op-credit: a credit row. The amount must be above zero, and
::  rail and ref say where it came from, so a webhook delivered twice
::  credits once.
::
++  de-op-credit
  |=  jon=json
  ^-  (each [ship=@p amount=@ud rail=@t ref=@t note=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  amount=@ud  (gn jon 'amount')
  ?:  =(0 amount)  [%| 'amount: a whole number above zero']
  =/  rail=@t  (gs jon 'rail')
  ?:  =('' rail)  [%| 'rail: stripe, btcpay or owner']
  =/  ref=@t  (gs jon 'ref')
  ?:  |(=('' ref) (gth (met 3 ref) max-name))  [%| 'ref: 1 to 200 bytes']
  [%& [p.who amount rail ref (gs jon 'note')]]
::  +de-op-debit: a debit row. The proxy computed every number here
::  before it pokes, so the writer only stores them.
::
++  de-op-debit
  |=  jon=json
  ^-  (each [ship=@p amount=@ud cost=@ud model=@t in=@ud out=@ud mode=@t ref=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  model=@t  (gs jon 'model')
  ?:  |(=('' model) (gth (met 3 model) max-model-id))
    [%| 'model: 1 to 200 bytes']
  =/  mode=@t  (gs jon 'mode')
  ?.  |(=('proxy' mode) =('lease' mode))  [%| 'mode: proxy or lease']
  :-  %&
  :*  p.who
      (gn jon 'amount')
      (gn jon 'cost')
      model
      (gn jon 'in')
      (gn jon 'out')
      mode
      (gs jon 'ref')
  ==
::  +de-op-refund: a refund row
::
++  de-op-refund
  |=  jon=json
  ^-  (each [ship=@p amount=@ud rail=@t ref=@t note=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  amount=@ud  (gn jon 'amount')
  ?:  =(0 amount)  [%| 'amount: a whole number above zero']
  =/  ref=@t  (gs jon 'ref')
  ?:  |(=('' ref) (gth (met 3 ref) max-name))  [%| 'ref: 1 to 200 bytes']
  ::  a rail is optional: the owner's own refund names none, a dispute
  ::  names the rail that took the money back
  =/  rail=@t  (gs jon 'rail')
  ?:  (gth (met 3 rail) max-id)  [%| 'rail: at most 64 bytes']
  [%& [p.who amount rail ref (gs jon 'note')]]
::  +de-op-key: the add-key payload, the row already hashed by the
::  request fiber that minted it
::
++  de-op-key
  |=  jon=json
  ^-  (each [ship=@p =key] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  k=(unit key)  (de-key (gj jon 'key'))
  ?~  k  [%| 'key: id, salt, hash and made are required']
  ?:  (gth (met 3 name.u.k) max-name)  [%| 'name: 1 to 200 bytes']
  [%& [p.who u.k]]
::  +de-op-drop-key, +de-op-touch-key: a key on an account by id
::
++  de-op-drop-key
  |=  jon=json
  ^-  (each [ship=@p id=@t] @t)
  (ship-and-id jon)
++  de-op-touch-key
  |=  jon=json
  ^-  (each [ship=@p id=@t] @t)
  (ship-and-id jon)
++  ship-and-id
  |=  jon=json
  ^-  (each [ship=@p id=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  id=@t  (gs jon 'id')
  ?:  |(=('' id) (gth (met 3 id) max-name))  [%| 'id: 1 to 200 bytes']
  [%& [p.who id]]
::  +de-op-settings: the set-settings payload
::
++  de-op-settings
  |=  jon=json
  ^-  (each settings @t)
  (de-settings (gj jon 'settings'))
::  +de-op-plan, +de-op-drop-plan: one plan row, and a plan by id
::
++  de-op-plan
  |=  jon=json
  ^-  (each plan @t)
  (de-plan (gj jon 'plan'))
++  de-op-drop-plan
  |=  jon=json
  ^-  (each @t @t)
  (de-op-drop jon)
::  +de-op-subscription: what Stripe told us about a customer's
::  subscription. renews is absent until the first invoice says when the
::  period ends.
::
++  de-op-subscription
  |=  jon=json
  ^-  (each [ship=@p customer=@t subscription=@t plan=@t renews=(unit @da)] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  sub=@t  (gs jon 'subscription')
  ?:  |(=('' sub) (gth (met 3 sub) max-name))  [%| 'subscription: 1 to 200 bytes']
  =/  cus=@t  (gs jon 'customer')
  ?:  (gth (met 3 cus) max-name)  [%| 'customer: at most 200 bytes']
  =/  plan=@t  (gs jon 'plan')
  ?:  (gth (met 3 plan) max-id)  [%| 'plan: at most 64 bytes']
  [%& [p.who cus sub plan (gt jon 'renews')]]
::  +de-op-stripe-customer: the one Stripe Customer this ship has. It
::  is written the first time a live checkout is opened and never
::  again, so every session and every invoice hangs off one buyer.
::
++  de-op-stripe-customer
  |=  jon=json
  ^-  (each [ship=@p customer=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  cus=@t  (gs jon 'customer')
  ?:  |(=('' cus) (gth (met 3 cus) max-name))  [%| 'customer: 1 to 200 bytes']
  [%& [p.who cus]]
::  +de-op-clear-subscription: the account keeps its ledger and loses
::  its subscription
::
++  de-op-clear-subscription
  |=  jon=json
  ^-  (each @p @t)
  (ship-field jon)
::  ==  the account channel over ames
::
::  +armillary-instance: where a desk install of this app sits on any
::  ship. One ship addresses another's inbox and account view through
::  this path, since a desk app cannot learn its own. The shell lives
::  at /apps/shell on every kernel this version runs on (version 41)
::
++  armillary-instance
  ^-  path
  /apps/shell/desks/'armillary.desk'/desk/data/'armillary.armillary_app'
::  +group-name: the usergroup that lets one customer ship read its own
::  account view and nothing else. The ship's name without the sig, so
::  ~wex reads armillary-wex.
::
++  group-name
  |=  who=@p
  ^-  @t
  (rap 3 'armillary-' (rsh [3 1] (scot %p who)) ~)
::  +account-groups: the /armillary/ key of our groups.json, one group
::  per account, from the ships that hold one. The shell runs each as
::  /armillary/<group-name>. Its one member peeks the three files of its
::  own account and nothing else. Roads are relative to our root, and a
::  text without a trailing slash is a file.
::
++  account-groups
  |=  ships=(list @p)
  ^-  json
  :-  %o
  %-  ~(gas by *(map @t json))
  %+  turn  ships
  |=  who=@p
  ^-  [@t json]
  =/  dir=tape  (weld "/accounts/" (trip (scot %p who)))
  =/  file  |=(n=tape `json`s+(crip (weld dir n)))
  :-  (group-name who)
  %-  pairs:enjs:format
  :~  ['members' a+~[s+(scot %p who)]]
      ['make' a+~]
      ['poke' a+~]
      ['peek' a+~[(file "/view.json") (file "/status.json") (file "/history.json")]]
  ==
::  +public-group: the /public key of our groups.json. Any ship may poke
::  our inbox, read the public catalog and the plans, and read a delete
::  op's answer, filed under a nonce only its customer knows.
::
++  public-group
  ^-  json
  %-  pairs:enjs:format
  :~  ['poke' a+~[s+'/inbox.sig']]
      ['peek' a+~[s+'/catalog-public.json' s+'/plans.json' s+'/tombstones/']]
      ['make' a+~]
  ==
::  +put-groups: our groups.json with its /public and /armillary/ keys
::  made from our own records. Every other key stays as it was. The
::  /armillary/ key stands even with no account, so the ask holds still.
::
++  put-groups
  |=  [cur=json ships=(list @p)]
  ^-  json
  =/  obj=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  =.  obj  (~(put by obj) '/public' public-group)
  [%o (~(put by obj) '/armillary/' (account-groups ships))]
::  +is-comet: a self-signed identity. On the groundwire network a comet
::  is paid for before ames will carry it, so the vendor takes them; a
::  vendor elsewhere turns refuse_comets on.
::
++  is-comet  |=(who=@p ^-(? ?=(%pawn (clan:title who))))
::  +nonce-ok: a nonce that may name a grub: 1 to 64 of a-z, 0-9 and -,
::  which is what +secret-of makes and what a tombstone is filed under
::
++  nonce-ok
  |=  n=@t
  ^-  ?
  =/  len=@ud  (met 3 n)
  ?:  |(=(0 len) (gth len max-id))  |
  %+  levy  (trip n)
  |=  c=@t
  ?|  &((gte c 'a') (lte c 'z'))
      &((gte c '0') (lte c '9'))
      =('-' c)
  ==
::  +$  inbox-op: everything a customer ship asks of its vendor. The
::  source ship of the poke is the account: no op names a ship.
::
+$  inbox-op
  $%  [%hello ~]
      [%refresh ~]
      [%checkout rail=@t plan=@t amount=@ud nonce=@t]
      [%mint-key name=@t nonce=@t]
      [%got-key id=@t]
      [%drop-key id=@t]
      [%lease ~]
      [%drop-lease ~]
      [%cancel-subscription ~]
      [%delete-account nonce=@t]
      [%cancel-checkout checkout=@t]
  ==
::  +de-inbox: one op from a poke, or the field that failed. A stranger
::  sends this, so every branch is a clean refusal.
::
++  de-inbox
  |=  jon=json
  ^-  (each inbox-op @t)
  =/  op=@t  (gs jon 'op')
  ?:  =('hello' op)                (each-op [%hello ~])
  ?:  =('refresh' op)              (each-op [%refresh ~])
  ?:  =('lease' op)                (each-op [%lease ~])
  ?:  =('drop-lease' op)           (each-op [%drop-lease ~])
  ?:  =('cancel-subscription' op)  (each-op [%cancel-subscription ~])
  ?:  =('delete-account' op)
    =/  nonce=@t  (gs jon 'nonce')
    ?.  (nonce-ok nonce)  [%| 'nonce: 1 to 64 of a-z, 0-9 and -']
    (each-op [%delete-account nonce])
  ?:  =('checkout' op)
    =/  rail=@t  (gs jon 'rail')
    ?.  |(=('stripe' rail) =('btcpay' rail))  [%| 'rail: stripe or btcpay']
    =/  nonce=@t  (gs jon 'nonce')
    ?:  |(=('' nonce) (gth (met 3 nonce) max-id))  [%| 'nonce: 1 to 64 bytes']
    =/  plan=@t  (gs jon 'plan')
    =/  amount=@ud  (gn jon 'amount')
    ?:  &(=('' plan) =(0 amount))  [%| 'plan or amount required']
    (each-op [%checkout rail plan amount nonce])
  ::  the checkout it names travels as "checkout", not "nonce": an op
  ::  with no nonce of its own is dropped once its send is taken
  ?:  =('cancel-checkout' op)
    =/  target=@t  (gs jon 'checkout')
    ?:  |(=('' target) (gth (met 3 target) max-id))  [%| 'checkout: 1 to 64 bytes']
    (each-op [%cancel-checkout target])
  ?:  =('mint-key' op)
    =/  name=@t  (gs jon 'name')
    ?:  |(=('' name) (gth (met 3 name) max-name))  [%| 'name: 1 to 200 bytes']
    =/  nonce=@t  (gs jon 'nonce')
    ?:  |(=('' nonce) (gth (met 3 nonce) max-id))  [%| 'nonce: 1 to 64 bytes']
    (each-op [%mint-key name nonce])
  ?:  =('got-key' op)
    =/  id=@t  (gs jon 'id')
    ?:  |(=('' id) (gth (met 3 id) max-id))  [%| 'id: 1 to 64 bytes']
    (each-op [%got-key id])
  ?:  =('drop-key' op)
    =/  id=@t  (gs jon 'id')
    ?:  |(=('' id) (gth (met 3 id) max-id))  [%| 'id: 1 to 64 bytes']
    (each-op [%drop-key id])
  [%| 'op: unknown']
::  +each-op: a taken op, cast once so every branch above reads alike
::
++  each-op  |=(o=inbox-op ^-((each inbox-op @t) [%& o]))
::  +en-inbox: the exact inverse of +de-inbox, so the customer side and
::  the vendor side never disagree about the wire
::
++  en-inbox
  |=  o=inbox-op
  ^-  json
  ?-    -.o
      %hello                 (pairs:enjs:format ~[['op' s+'hello']])
      %refresh               (pairs:enjs:format ~[['op' s+'refresh']])
      %lease                 (pairs:enjs:format ~[['op' s+'lease']])
      %drop-lease            (pairs:enjs:format ~[['op' s+'drop-lease']])
      %cancel-subscription   (pairs:enjs:format ~[['op' s+'cancel-subscription']])
      %delete-account
    (pairs:enjs:format ~[['op' s+'delete-account'] ['nonce' s+nonce.o]])
      %checkout
    %-  pairs:enjs:format
    :~  ['op' s+'checkout']
        ['rail' s+rail.o]
        ['plan' s+plan.o]
        ['amount' (en-num amount.o)]
        ['nonce' s+nonce.o]
    ==
      %mint-key
    %-  pairs:enjs:format
    :~  ['op' s+'mint-key']
        ['name' s+name.o]
        ['nonce' s+nonce.o]
    ==
      %got-key   (pairs:enjs:format ~[['op' s+'got-key'] ['id' s+id.o]])
      %drop-key  (pairs:enjs:format ~[['op' s+'drop-key'] ['id' s+id.o]])
      %cancel-checkout
    (pairs:enjs:format ~[['op' s+'cancel-checkout'] ['checkout' s+checkout.o]])
  ==
::  +$  view: the account as its own ship reads it. The vendor writes it
::  whole on every change and one usergroup lets that ship alone peek it.
::
::    keys_pending holds the secrets of keys minted and not yet fetched.
::    That is the one place a secret crosses the wire, and a got-key
::    clears it.
::
+$  view
  $:  ship=@p
      balance=@sd
      plan=@t
      subscription=json
      keys=(list json)
      keys-pending=(list [nonce=@t id=@t name=@t secret=@t])
      lease=json
      lease-error=@t
      checkouts=json
      ledger=(list json)
      public-url=@t
      rev=@ud
      updated=@da
  ==
++  en-view
  |=  v=view
  ^-  json
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p ship.v)]
      ['balance' (en-sd balance.v)]
      ['plan' s+plan.v]
      ['subscription' subscription.v]
      ['keys' a+keys.v]
      :-  'keys_pending'
      :-  %a
      %+  turn  keys-pending.v
      |=  [nonce=@t id=@t name=@t secret=@t]
      ^-  json
      %-  pairs:enjs:format
      :~  ['nonce' s+nonce]
          ['id' s+id]
          ['name' s+name]
          ['secret' s+secret]
      ==
      ['lease' lease.v]
      ['lease_error' s+lease-error.v]
      ['checkouts' checkouts.v]
      ['ledger' a+ledger.v]
      ['public_url' s+public-url.v]
      ['rev' (en-num rev.v)]
      ['updated' (en-time updated.v)]
  ==
::  +de-view: a peeked view. A document without a ship or a rev is not a
::  view, so the customer side keeps whatever it held.
::
++  de-view
  |=  jon=json
  ^-  (unit view)
  ?.  ?=([%o *] jon)  ~
  =/  who=(unit @p)  (slaw %p (gs jon 'ship'))
  ?~  who  ~
  ?.  (has-key jon 'rev')  ~
  =/  pend=(list [nonce=@t id=@t name=@t secret=@t])
    %+  turn  (ga jon 'keys_pending')
    |=  j=json
    ^-  [@t @t @t @t]
    [(gs j 'nonce') (gs j 'id') (gs j 'name') (gs j 'secret')]
  :-  ~
  :*  u.who
      (gsd jon 'balance')
      (gs jon 'plan')
      (gj jon 'subscription')
      (ga jon 'keys')
      pend
      (gj jon 'lease')
      (gs jon 'lease_error')
      (gj jon 'checkouts')
      (ga jon 'ledger')
      (gs jon 'public_url')
      (gn jon 'rev')
      (fall (gt jon 'updated') *@da)
  ==
::  +view-nonces: every nonce the view accounts for, from keys_pending
::  and from checkouts. An op whose nonce is here landed on the vendor.
::
++  view-nonces
  |=  v=view
  ^-  (set @t)
  =/  out=(set @t)
    (~(gas in *(set @t)) (turn keys-pending.v |=([n=@t *] n)))
  ?.  ?=([%o *] checkouts.v)  out
  (~(gas in out) ~(tap in ~(key by p.checkouts.v)))
::  ==  the lease
::
::  +$  lease: an OpenRouter runtime key minted for one customer, with a
::  cap that tracks what its balance still buys.
::
::    key is the plaintext OpenRouter key. It is a secret: it lives in
::    lease.json, in that one ship's own view, and nowhere else. No
::    owner read route answers it and no audit row carries it.
::
+$  lease
  $:  provider=@t
      hash=@t
      key=@t
      usage-seen=@ud
      limit=@ud
      disabled=?
      made=@da
      checked=@da
  ==
::  +en-lease: the stored shape, the key inside
::
++  en-lease
  |=  l=lease
  ^-  json
  %-  pairs:enjs:format
  :~  ['provider' s+provider.l]
      ['hash' s+hash.l]
      ['key' s+key.l]
      ['usage_seen' (en-num usage-seen.l)]
      ['limit' (en-num limit.l)]
      ['disabled' b+disabled.l]
      ['made' (en-time made.l)]
      ['checked' (en-time checked.l)]
  ==
::  +en-lease-owner: the same row as the owner's page reads it: the
::  hash and the figures, never the key
::
++  en-lease-owner
  |=  l=lease
  ^-  json
  %-  pairs:enjs:format
  :~  ['provider' s+provider.l]
      ['hash' s+hash.l]
      ['usage_seen' (en-num usage-seen.l)]
      ['limit' (en-num limit.l)]
      ['disabled' b+disabled.l]
      ['made' (en-time made.l)]
      ['checked' (en-time checked.l)]
  ==
::  +de-lease: a stored lease, or ~ when there is none. A document
::  without a hash is not a lease, which is what lease.json holds
::  before the first one and after a drop.
::
++  de-lease
  |=  jon=json
  ^-  (unit lease)
  ?.  ?=([%o *] jon)  ~
  =/  hash=@t  (gs jon 'hash')
  ?:  =('' hash)  ~
  :-  ~
  :*  (gs jon 'provider')
      hash
      (gs jon 'key')
      (gn jon 'usage_seen')
      (gn jon 'limit')
      (gb jon 'disabled')
      (fall (gt jon 'made') *@da)
      (fall (gt jon 'checked') *@da)
  ==
::  +en-lease-view: the lease as its own ship reads it, which is the
::  whole of what a client runs on. The models list is advice: an
::  OpenRouter key can spend on any model, capped by the balance.
::
++  en-lease-view
  |=  [l=lease base=@t models=(list @t)]
  ^-  json
  %-  pairs:enjs:format
  :~  ['provider' s+'openrouter']
      ['base_url' s+base]
      ['key' s+key.l]
      ['hash' s+hash.l]
      ['limit' (en-num limit.l)]
      ['usage' (en-num usage-seen.l)]
      ['disabled' b+disabled.l]
      ['models' a+(turn models |=(t=@t ^-(json s+t)))]
  ==
::  ==  the customer's own keys
::
::  +$  held-key: an inference key this ship fetched. The secret is here
::  because this ship is the customer: it is the bearer.
::
+$  held-key  [id=@t name=@t secret=@t made=@da]
++  en-held
  |=  k=held-key
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.k]
      ['name' s+name.k]
      ['secret' s+secret.k]
      ['made' (en-time made.k)]
  ==
++  de-held
  |=  jon=json
  ^-  (unit held-key)
  ?.  ?=([%o *] jon)  ~
  =/  id=@t  (gs jon 'id')
  =/  secret=@t  (gs jon 'secret')
  =/  made=(unit @da)  (gt jon 'made')
  ?:  |(=('' id) =('' secret) ?=(~ made))  ~
  `[id (gs jon 'name') secret u.made]
::  +en-held-public: the same key as a read route answers it, with no
::  secret, so only the mint ever shows one
::
++  en-held-public
  |=  k=held-key
  ^-  json
  %-  pairs:enjs:format
  :~  ['id' s+id.k]
      ['name' s+name.k]
      ['made' (en-time made.k)]
  ==
::  +inference-json: what a client needs to run, the whole of Talon's
::  integration
::
++  inference-json
  |=  [mode=@t base=@t key=@t models=(list @t)]
  ^-  json
  %-  pairs:enjs:format
  :~  ['mode' s+mode]
      ['base_url' s+base]
      ['key' s+key]
      ['models' a+(turn models |=(t=@t ^-(json s+t)))]
  ==
::  ==  the AI a vendor drives
::
::  The vendor names a model for each of five tiers and says which tier
::  each feature of its customers' apps uses. It travels in every
::  account's view, so a customer reads it on its next pass. An app reads
::  .models, the map resolved to feature -> model with default the
::  frontier model and transcription the speech to text model, and
::  switches when .rev moves; version 18 answered .models alone, so an
::  app reading models[feature] works with both.
::
++  tier-names
  ^-  (list @t)
  ~['frontier' 'decision' 'zdr' 'private' 'transcription']
::  +feature-names: the features the family's apps read. The server
::  takes any name (a client's own too); this list is what the page's
::  FEATURES and the README must both carry, and render-check.js holds
::  them to it. Dictation left unmapped is not in .models, and Talon
::  then runs it on the customer's own assistant model, not on default.
::
++  feature-names
  ^-  (list @t)
  :~  'catch_up'  'assistant'  'decision'  'dictation'
      'orrery_generator'  'orrery_mail'  'orrery_chat'
      'orrery_telegram'  'orrery_read'  'orrery_decider'
      'orrery_browsing'
  ==
::  +zdr-only: the features that read what the owner never chose to send
::  anywhere (Orrery's browsing reader reads their pages), which only a
::  model that keeps nothing may run: the zdr tier, mapped or not
::
++  zdr-only  ^-  (list @t)  ~['orrery_browsing']
+$  suggestion  [tiers=(map @t @t) features=(map @t @t)]
::  +de-suggestion: the tiers and the mapping from an owner's PUT, or the
::  field that failed. A blank model drops its tier and a blank tier its
::  feature; a feature must name a tier that has a model. A feature name
::  beyond the known ones is any role a client of the vendor knows.
::
++  de-suggestion
  |=  jon=json
  ^-  (each suggestion @t)
  =/  tj=json  (gj jon 'tiers')
  ?.  ?=([%o *] tj)  [%| 'tiers: an object of tier to model id']
  =/  fj=json  (gj jon 'features')
  ?.  |(?=(~ fj) ?=([%o *] fj))  [%| 'features: an object of feature to tier']
  =/  t  (de-tiers ~(tap by p.tj))
  ?:  ?=(%| -.t)  [%| p.t]
  =/  f  (de-features ?:(?=([%o *] fj) ~(tap by p.fj) ~) p.t)
  ?:  ?=(%| -.f)  [%| p.f]
  [%& p.t p.f]
++  de-tiers
  |=  rows=(list [k=@t v=json])
  =|  out=(map @t @t)
  |-  ^-  (each (map @t @t) @t)
  ?~  rows  [%& out]
  =/  k=@t  k.i.rows
  ?~  (find ~[k] tier-names)
    [%| (rap 3 'tier ' k ': frontier, decision, zdr, private or transcription' ~)]
  ?.  ?=([%s *] v.i.rows)  [%| (rap 3 'tiers.' k ': a model id' ~)]
  =/  id=@t  p.v.i.rows
  ?:  (gth (met 3 id) max-name)  [%| (rap 3 'tiers.' k ': 200 bytes at most' ~)]
  $(rows t.rows, out ?:(=('' id) out (~(put by out) k id)))
++  de-features
  |=  [rows=(list [k=@t v=json]) tiers=(map @t @t)]
  ^-  (each (map @t @t) @t)
  ::  only a row naming a tier counts: the page sends a blank for every
  ::  feature it shows, so counting those cut the cap with each new row
  ?:  (gth (lent (skip rows |=([* v=json] =(v s+'')))) 32)
    [%| 'features: 32 at most']
  =|  out=(map @t @t)
  |-  ^-  (each (map @t @t) @t)
  ?~  rows  [%& out]
  =/  k=@t  k.i.rows
  ?.  (role-ok k)  [%| (rap 3 'feature ' k ': 1 to 64 of a-z, 0-9, _ and -' ~)]
  ?.  ?=([%s *] v.i.rows)  [%| (rap 3 'features.' k ': a tier' ~)]
  =/  tier=@t  p.v.i.rows
  ?:  =('' tier)  $(rows t.rows)
  ::  the transcription tier turns speech into text, which no feature's
  ::  prompt is; and its name is taken in .models
  ?:  |(=('transcription' tier) =('transcription' k))
    [%| (rap 3 'features.' k ': the transcription tier is for speech to text, not a feature' ~)]
  ?:  &(?=(^ (find ~[k] zdr-only)) !=('zdr' tier))
    [%| (rap 3 'features.' k ': the zdr tier only, since it reads what the owner browses' ~)]
  ?.  (~(has by tiers) tier)  [%| (rap 3 'features.' k ': tier ' tier ' has no model' ~)]
  $(rows t.rows, out (~(put by out) k tier))
++  role-ok
  |=  r=@t
  ^-  ?
  =/  len=@ud  (met 3 r)
  ?:  |(=(0 len) (gth len 64))  |
  %+  levy  (trip r)
  |=  c=@t
  ?|  &((gte c 'a') (lte c 'z'))
      &((gte c '0') (lte c '9'))
      =('_' c)
      =('-' c)
  ==
::  +resolve: feature -> model through the tiers, and default the
::  frontier model: what an app reads
::
++  resolve
  |=  s=suggestion
  ^-  (map @t @t)
  =/  out=(map @t @t)
    %-  ~(gas by *(map @t @t))
    %+  murn  ~(tap by features.s)
    |=  [f=@t t=@t]
    ^-  (unit [@t @t])
    =/  m=(unit @t)  (~(get by tiers.s) t)
    ?~(m ~ `[f u.m])
  ::  a zdr-only feature left unmapped takes the zdr model, never the
  ::  frontier default an app falls back to
  =/  zdr=(unit @t)  (~(get by tiers.s) 'zdr')
  =?  out  ?=(^ zdr)
    %-  ~(gas by out)
    %+  turn  (skip zdr-only |=(f=@t (~(has by out) f)))
    |=(f=@t [f u.zdr])
  ::  the transcription model rides beside default, under its tier's
  ::  name, since no feature maps onto it
  =/  stt=(unit @t)  (~(get by tiers.s) 'transcription')
  =?  out  ?=(^ stt)  (~(put by out) 'transcription' u.stt)
  =/  front=(unit @t)  (~(get by tiers.s) 'frontier')
  ?~(front out (~(put by out) 'default' u.front))
++  en-suggestion
  |=  [rev=@ud s=suggestion]
  ^-  json
  =/  str  |=(m=(map @t @t) ^-(json [%o (~(run by m) |=(t=@t ^-(json s+t)))]))
  %-  pairs:enjs:format
  :~  ['rev' (en-num rev)]
      ['tiers' (str tiers.s)]
      ['features' (str features.s)]
      ['models' (str (resolve s))]
  ==
::  +unsold: the first tier model the catalog does not sell, or ''
::
++  unsold
  |=  [models=(map @t @t) sold=(set @t)]
  ^-  @t
  =/  bad=(list @t)  (skip ~(val by models) |=(t=@t (~(has in sold) t)))
  ?~(bad '' i.bad)
::  ==  Brave search, on the vendor's key
::
::  A customer's apps search through the vendor, which holds the Brave
::  key: Talon's web search and Orrery's place lookups, the two paths
::  that pass. The key never leaves the vendor; each search needs credit
::  and is charged and counted on the account that made it.
::
::  +brave-cost: what one search costs the vendor, in microdollars:
::  brave.json's cost, or Brave's list price of $5 a thousand (web
::  search and place search alike) until the vendor sets its own
::
++  brave-cost
  |=  bj=json
  ^-  @ud
  ?:((has-key bj 'cost') (gn bj 'cost') 5.000)
++  brave-path-ok
  |=  p=(list @t)
  ^-  ?
  ?|  =(p `(list @t)`~['res' 'v1' 'web' 'search'])
      =(p `(list @t)`~['res' 'v1' 'local' 'place_search'])
  ==
::  +brave-url: the forwarded search. Every name and value is encoded
::  twice, since the ship's HTTP client decodes a query once before it
::  sends (orrery's +place-search-url says the same).
::
++  brave-url
  |=  [api=@t p=(list @t) args=(list [k=@t v=@t])]
  ^-  @t
  =/  enc  |=(t=@t ^-(tape (en-urlt:html (en-urlt:html (trip t)))))
  =/  pairs=(list tape)  (turn args |=([k=@t v=@t] "{(enc k)}={(enc v)}"))
  =/  qs=tape  ?~(pairs "" ['?' (zing (join "&" pairs))])
  (crip "{(trip api)}/{(trip (rap 3 (join '/' p)))}{qs}")
::  ==  the channel's writer ops, on the vendor
::
::  +de-op-view: the write-view payload
::
++  de-op-view
  |=  jon=json
  ^-  (each @p @t)
  (ship-field jon)
::  +de-op-pending: a minted key waiting to be fetched. This is the one
::  writer op that carries a secret, and it goes to pending.json alone.
::
++  de-op-pending
  |=  jon=json
  ^-  (each [ship=@p id=@t secret=@t nonce=@t name=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  id=@t  (gs jon 'id')
  ?:  |(=('' id) (gth (met 3 id) max-id))  [%| 'id: 1 to 64 bytes']
  =/  secret=@t  (gs jon 'secret')
  ?:  =('' secret)  [%| 'secret: required']
  =/  nonce=@t  (gs jon 'nonce')
  ?:  |(=('' nonce) (gth (met 3 nonce) max-id))  [%| 'nonce: 1 to 64 bytes']
  =/  name=@t  (gs jon 'name')
  ?:  (gth (met 3 name) max-name)  [%| 'name: 1 to 200 bytes']
  [%& [p.who id secret nonce name]]
::  +de-op-drop-pending: the secret leaves the vendor once the customer
::  says it has it
::
++  de-op-drop-pending
  |=  jon=json
  ^-  (each [ship=@p id=@t] @t)
  (ship-and-id jon)
::  +de-op-checkout: one checkout row on an account, keyed by its nonce
::
::    sid is the rail's own id for the session, which the return page
::    and the webhook both look a row up by. intent is Stripe's
::    PaymentIntent id, which is how a dispute months later finds the
::    row it belongs to. note says why a refused row was refused, since
::    the customer only ever sees the view.
::
++  de-op-checkout
  |=  jon=json
  ^-  (each [ship=@p nonce=@t rail=@t plan=@t amount=@ud url=@t sid=@t intent=@t expires=@da status=@t note=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  nonce=@t  (gs jon 'nonce')
  ?:  |(=('' nonce) (gth (met 3 nonce) max-id))  [%| 'nonce: 1 to 64 bytes']
  =/  status=@t  (gs jon 'status')
  ?:  =('' status)  [%| 'status: required']
  =/  url=@t  (gs jon 'url')
  ?:  (gth (met 3 url) max-pay-url)  [%| 'url: at most 4000 bytes']
  =/  sid=@t  (gs jon 'sid')
  ?:  (gth (met 3 sid) max-name)  [%| 'sid: at most 200 bytes']
  =/  intent=@t  (gs jon 'intent')
  ?:  (gth (met 3 intent) max-name)  [%| 'intent: at most 200 bytes']
  :-  %&
  :*  p.who
      nonce
      (gs jon 'rail')
      (gs jon 'plan')
      (gn jon 'amount')
      url
      sid
      intent
      (fall (gt jon 'expires') *@da)
      status
      (gs jon 'note')
  ==
::  +de-op-compact: one account's old ledger rows, folded
::
++  de-op-compact
  |=  jon=json
  ^-  (each @p @t)
  (ship-field jon)
::  ==  the lease's writer ops
::
::  +de-op-lease: the whole row, from the fiber that minted it
::
++  de-op-lease
  |=  jon=json
  ^-  (each [ship=@p =lease] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  l=(unit lease)  (de-lease (gj jon 'lease'))
  ?~  l  [%| 'lease: a hash is required']
  [%& [p.who u.l]]
::  +de-op-drop-lease: the lease goes, by ship
::
++  de-op-drop-lease
  |=  jon=json
  ^-  (each @p @t)
  (ship-field jon)
::  +de-op-touch-lease: what a reconcile learned. The key and the
::  provider are not here: a touch never rewrites either. A limit or a
::  disabled that is absent is left as it was, which is what a failed
::  patch needs.
::
++  de-op-touch-lease
  |=  jon=json
  ^-  (each [ship=@p usage-seen=@ud limit=(unit @ud) disabled=(unit ?) checked=@da hash=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  when=(unit @da)  (gt jon 'checked')
  ?~  when  [%| 'checked: an ISO 8601 UTC time is required']
  =/  lim=(unit @ud)  ?.((has-key jon 'limit') ~ `(gn jon 'limit'))
  =/  dis=(unit ?)  ?.((has-key jon 'disabled') ~ `(gb jon 'disabled'))
  [%& [p.who (gn jon 'usage_seen') lim dis u.when (gs jon 'hash')]]
::  +de-op-lease-error: why the last lease op did not work. The
::  customer reads it in its own view and nowhere else; a blank why
::  clears it.
::
++  de-op-lease-error
  |=  jon=json
  ^-  (each [ship=@p why=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  why=@t  (gs jon 'why')
  ?:  (gth (met 3 why) max-url)  [%| 'why: at most 500 bytes']
  [%& [p.who why]]
::  ==  the channel's writer ops, on the customer
::
::  +checkout-phase: how far a checkout this ship asked for has got,
::  from the two files that can say: the vendor's row in the view, else
::  the op still queued here. Sent folds an ack and a send that timed
::  out, so it says only that the order went out. Neither is the
::  moment before the writer has queued the op.
::
++  checkout-phase
  |=  [view=json client=json n=@t]
  ^-  json
  =/  row=json  (gj (gj view 'checkouts') n)
  ?:  ?=([%o *] row)
    %-  pairs:enjs:format
    :~  ['phase' s+'answered']
        ['status' s+(gs row 'status')]
        ['url' s+(gs row 'url')]
        ['note' s+(gs row 'note')]
    ==
  =/  op=json  (gj (gj client 'ops') n)
  =/  phase=@t
    ?.  ?=([%o *] op)  'placing'
    ?:((gb op 'sent') 'sent' 'queued')
  (pairs:enjs:format ~[['phase' s+phase]])
::  ==  default provider and lenient @p normalization
::
++  default-vendor       ~nisfeb
++  default-vendor-cord  '~nisfeb'
::  +parse-ship: parse a ship name leniently, trimming surrounding ASCII
::  whitespace, lowercasing, and adding a leading '~' when omitted.
::  Rejects empty cords, multiple leading tildes (e.g. '~~zod'),
::  embedded whitespace, and invalid @p syllables.
::
++  parse-ship
  |=  raw=@t
  ^-  (unit @p)
  =/  trimmed=@t  (trim-cord raw)
  ?:  =('' trimmed)  ~
  =/  low=tape  (cass (trip trimmed))
  ?~  low  ~
  =/  canon=@t
    ?:  =('~' i.low)  (crip low)
    (crip ['~' low])
  (slaw %p canon)
::  +resolve-vendor: effective vendor ship from /vendor.json. Defaults
::  to ~nisfeb on fresh installs (missing/empty doc or overridden=false).
::  Preserves legacy {"ship": ""} documents that predate the overridden
::  field so upgrading vendor-only/unconfigured ships are not silently
::  enrolled, and respects explicit overrides and explicit clears.
::
++  resolve-vendor
  |=  vj=json
  ^-  (unit @p)
  ?.  ?=([%o *] vj)  `default-vendor
  =/  raw=@t  (trim-cord (gs vj 'ship'))
  ?:  !=('' raw)
    =/  parsed=(unit @p)  (parse-ship raw)
    ?^  parsed  parsed
    ?:((gb vj 'overridden') ~ `default-vendor)
  ?:  (has-key vj 'overridden')
    ?:((gb vj 'overridden') ~ `default-vendor)
  ?:  (has-key vj 'ship')  ~
  `default-vendor
::  +resolve-vendor-cord: effective vendor as a canonical @p cord, or ''.
::
++  resolve-vendor-cord
  |=  vj=json
  ^-  @t
  =/  v=(unit @p)  (resolve-vendor vj)
  ?~(v '' (scot %p u.v))
::  +vendor-is-default: true when /vendor.json resolves to the hardcoded
::  default provider (~nisfeb) without an explicit override.
::
++  vendor-is-default
  |=  vj=json
  ^-  ?
  =/  v=(unit @p)  (resolve-vendor vj)
  &(?=(^ v) =(default-vendor u.v) !(gb vj 'overridden'))
::  +de-op-vendor: the vendor ship, or ~ to stop being anyone's customer.
::  Gracefully normalizes @p input (whitespace, case, optional '~') and
::  supports {"reset": true} to return to the default provider (~nisfeb).
::
++  de-op-vendor
  |=  jon=json
  ^-  (each (unit @p) @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  ?:  (gb jon 'reset')  [%& `default-vendor]
  =/  raw=@t  (trim-cord (gs jon 'ship'))
  ?:  =('' raw)  [%& ~]
  =/  who=(unit @p)  (parse-ship raw)
  ?~(who [%| 'ship: not an @p'] [%& `u.who])
::  +de-op-store-key: an inference key fetched from the vendor's view
::
++  de-op-store-key
  |=  jon=json
  ^-  (each held-key @t)
  =/  k=(unit held-key)  (de-held (gj jon 'key'))
  ?~  k  [%| 'key: id, secret and made are required']
  ?:  (gth (met 3 name.u.k) max-name)  [%| 'name: 1 to 200 bytes']
  [%& u.k]
++  de-op-forget-key
  |=  jon=json
  ^-  (each @t @t)
  =/  id=@t  (gs jon 'id')
  ?:  |(=('' id) (gth (met 3 id) max-id))  [%| 'id: 1 to 64 bytes']
  [%& id]
::  +de-op-store-lease: the lease object out of the view, kept
::  verbatim. A null lease clears what is held, which is what a drop
::  and a vendor that took the lease back both look like.
::
++  de-op-store-lease
  |=  jon=json
  ^-  (each json @t)
  =/  l=json  (gj jon 'lease')
  ?:  ?=([%o *] l)  [%& l]
  ?~(l [%& [%o ~]] [%| 'lease: an object or null is required'])
::  +de-op-store-view: the peeked view, stored verbatim. The customer
::  keeps what the vendor said rather than a shape of its own.
::
++  de-op-store-view
  |=  jon=json
  ^-  (each json @t)
  =/  v=json  (gj jon 'view')
  ?.  ?=([%o *] v)  [%| 'view: a JSON object is required']
  [%& v]
::  +de-op-note-op: an op queued for the vendor, by nonce. The op itself
::  travels under payload, since op names the writer op.
::
++  de-op-note-op
  |=  jon=json
  ^-  (each [nonce=@t payload=json sent=? vendor=(unit @p)] @t)
  =/  nonce=@t  (gs jon 'nonce')
  ?:  |(=('' nonce) (gth (met 3 nonce) max-id))  [%| 'nonce: 1 to 64 bytes']
  =/  pay=json  (gj jon 'payload')
  ?.  ?=([%o *] pay)  [%| 'payload: a JSON object is required']
  ::  a delete-account op names its vendor itself, since the setting
  ::  is gone by the time the op is confirmed
  =/  vendor=(unit @p)  (slaw %p (gs jon 'vendor'))
  ?:  &(!=('' (gs jon 'vendor')) ?=(~ vendor))  [%| 'vendor: not an @p']
  [%& [nonce pay (gb jon 'sent') vendor]]
++  de-op-drop-op
  |=  jon=json
  ^-  (each @t @t)
  =/  nonce=@t  (gs jon 'nonce')
  ?:  |(=('' nonce) (gth (met 3 nonce) max-id))  [%| 'nonce: 1 to 64 bytes']
  [%& nonce]
::  +de-op-answer-op: what the vendor's tombstone said about a queued
::  delete, onto its row
::
++  de-op-answer-op
  |=  jon=json
  ^-  (each [nonce=@t deleted=? why=@t] @t)
  =/  nonce=@t  (gs jon 'nonce')
  ?.  (nonce-ok nonce)  [%| 'nonce: 1 to 64 of a-z, 0-9 and -']
  [%& [nonce (gb jon 'deleted') (gs jon 'why')]]
::  ==  account deletion, on the vendor
::
::  +de-op-delete-account: the ship whose account goes, and the nonce
::  its tombstone is filed under. No nonce is the owner's delete, which
::  answers nobody.
::
++  de-op-delete-account
  |=  jon=json
  ^-  (each [ship=@p nonce=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  nonce=@t  (gs jon 'nonce')
  ?:  &(!=('' nonce) !(nonce-ok nonce))  [%| 'nonce: 1 to 64 of a-z, 0-9 and -']
  [%& [p.who nonce]]
::  +de-op-tombstone: a delete op's answer, filed under its nonce
::
++  de-op-tombstone
  |=  jon=json
  ^-  (each [ship=@p nonce=@t deleted=? why=@t] @t)
  =/  who  (ship-field jon)
  ?:  ?=(%| -.who)  [%| p.who]
  =/  nonce=@t  (gs jon 'nonce')
  ?.  (nonce-ok nonce)  [%| 'nonce: 1 to 64 of a-z, 0-9 and -']
  =/  why=@t  (gs jon 'why')
  ?:  (gth (met 3 why) max-url)  [%| 'why: at most 500 bytes']
  [%& [p.who nonce (gb jon 'deleted') why]]
::  +en-tombstone: the file a deleted ship's delete op is answered by.
::  It holds the ship name and the nonce and nothing else about the
::  ship, and it expires within a day.
::
++  en-tombstone
  |=  [who=@p nonce=@t deleted=? why=@t at=@da]
  ^-  json
  ::  no ship: the directory may be listed, and a deletion names no one
  %-  pairs:enjs:format
  :~  ['nonce' s+nonce]
      ['deleted' b+deleted]
      ['why' s+why]
      ['at' (en-time at)]
  ==
::  ==  reins, a provider backed by %reins on this ship
::
::  +trim-cord: strip leading and trailing ASCII whitespace
::
++  trim-cord
  |=  t=@t
  ^-  @t
  =/  ws  |=(c=@ |(=(' ' c) =('\09' c) =('\0a' c) =('\0d' c)))
  =/  tap=tape  (trip t)
  =.  tap
    |-  ^-  tape
    ?~  tap  ~
    ?.  (ws i.tap)  tap
    $(tap t.tap)
  =.  tap  (flop tap)
  =.  tap
    |-  ^-  tape
    ?~  tap  ~
    ?.  (ws i.tap)  tap
    $(tap t.tap)
  (crip (flop tap))
::  +join-cords: join non-empty cords with a separator
::
++  join-cords
  |=  [sep=@t xs=(list @t)]
  ^-  @t
  =/  kept=(list @t)  (skip xs |=(x=@t =('' x)))
  ?~  kept  ''
  %+  roll  `(list @t)`t.kept
  |=  [x=@t acc=_i.kept]
  (rap 3 acc sep x ~)
::  +reins-chat-agents: only chat-capable drivers are ever offered as
::  models. Maintenance agents (reclaim, drain-scan, harness-config),
::  shell, echo and new-project are never listed or started.
::
++  reins-chat-agents
  ^-  (list @t)
  ~['claude-code' 'antigravity' 'hermes']
++  reins-chat-agent
  |=  id=@t
  ^-  ?
  (lien reins-chat-agents |=(a=@t =(id a)))
::  +reins-claude-models: fallback model list matching reins harness
::  models.ts when an inference-capable claude-code harness omits models
::
++  reins-claude-models
  ^-  (list [id=@t label=@t])
  :~  ['default' 'Default (latest)']
      ['claude-fable-5-2' 'Fable 5.2']
      ['claude-opus-5-5' 'Opus 5.5']
      ['claude-fable-5-1' 'Fable 5.1']
      ['claude-sonnet-5-5' 'Sonnet 5.5']
      ['claude-haiku-5-5' 'Haiku 5.5']
      ['claude-opus-5' 'Opus 5']
      ['claude-sonnet-5' 'Sonnet 5']
      ['claude-fable-5' 'Fable 5']
      ['claude-opus-4-8' 'Opus 4.8']
      ['claude-haiku-4-5' 'Haiku 4.5']
  ==
::  +reins-held-hosts: ships marked paused or draining in %reins
::
++  reins-held-hosts
  |=  [dispatch=json devices=json]
  ^-  (set @t)
  =|  held=(set @t)
  =.  held
    %+  roll  (ga dispatch 'projects')
    |=  [pr=json acc=_held]
    %+  roll  (ga pr 'held')
    |=  [h=json s=_acc]
    =/  sh=@t  (trim-cord (gs h 'ship'))
    ?:(=('' sh) s (~(put in s) sh))
  =/  self-j=json  (gj devices 'self')
  =/  self-sh=@t  (trim-cord (gs self-j 'ship'))
  =/  self-st=@t  (trim-cord (gs self-j 'state'))
  =?  held  &(!=('' self-sh) !=('' self-st) !=('active' self-st))
    (~(put in held) self-sh)
  %+  roll  (ga devices 'devices')
  |=  [d=json acc=_held]
  =/  sh=@t  (trim-cord (gs d 'ship'))
  =/  st=@t  (trim-cord (gs d 'state'))
  ?:(&(!=('' sh) !=('' st) !=('active' st)) (~(put in acc) sh) acc)
::  +reins-candidate-hosts: ordered list of candidate host ships for a
::  reins call. A pinned host stands alone; blank ranks online active
::  hosts from dispatch and devices while skipping held or offline hosts.
::
++  reins-candidate-hosts
  |=  [pinned=@t dispatch=json devices=json]
  ^-  (list @p)
  ?.  =('' pinned)
    =/  p=(unit @p)  (slaw %p pinned)
    ?~(p ~ ~[u.p])
  =/  held=(set @t)  (reins-held-hosts dispatch devices)
  =|  raw=(list @t)
  =.  raw
    %+  roll  (ga dispatch 'machines')
    |=  [m=json acc=_raw]
    =/  sh=@t  (trim-cord (gs m 'ship'))
    ?:(=('' sh) acc (snoc acc sh))
  =/  def-j=json  (gj (gj dispatch 'defaults') '')
  =/  def-h=@t  (trim-cord (gs def-j 'host'))
  =?  raw  !=('' def-h)  (snoc raw def-h)
  =/  self-sh=@t  (trim-cord (gs (gj devices 'self') 'ship'))
  =?  raw  !=('' self-sh)  (snoc raw self-sh)
  =.  raw
    %+  roll  (ga devices 'devices')
    |=  [d=json acc=_raw]
    ?:  =(b+| (gj d 'online'))  acc
    ?:  =('down' (gs d 'harness'))  acc
    =/  sh=@t  (trim-cord (gs d 'ship'))
    ?:(=('' sh) acc (snoc acc sh))
  =/  st=[seen=(set @p) out=(list @p)]  [~ ~]
  =.  st
    %+  roll  raw
    |=  [sh=@t acc=_st]
    ^-  _st
    ?:  (~(has in held) sh)  acc
    =/  p=(unit @p)  (slaw %p sh)
    ?~  p  acc
    ?:  (~(has in seen.acc) u.p)  acc
    [(~(put in seen.acc) u.p) [u.p out.acc]]
  (flop out.st)
::  +reins-accounts: deduplicated account names reported by dispatch
::
++  reins-accounts
  |=  dispatch=json
  ^-  (list @t)
  =/  st=[seen=(set @t) out=(list @t)]  [~ ~]
  =.  st
    %+  roll  (ga dispatch 'accounts')
    |=  [a=json acc=_st]
    ^-  _st
    =/  id0=@t  (trim-cord (gs a 'id'))
    =/  id=@t   ?:(=('' id0) (trim-cord (gs a 'account')) id0)
    ?:  |(=('' id) (~(has in seen.acc) id))  acc
    [(~(put in seen.acc) id) [id out.acc]]
  (flop out.st)
::  +reins-agent-models: the models a chat-capable agent descriptor
::  offers. Requires the agent's meta features to advertise 'inference'
::  so only drivers with real tool-free isolation are ever offered or
::  started.
::
++  reins-agent-models
  |=  ag=json
  ^-  (list [id=@t label=@t])
  =/  aid=@t  (trim-cord (gs ag 'id'))
  ?.  (reins-chat-agent aid)  ~
  =/  meta=json  (fall (de:json:html (gs ag 'meta')) [%o ~])
  =/  feats=(list @t)  (strings (ga meta 'features'))
  ?.  (lien feats |=(f=@t =('inference' f)))  ~
  ?:  &(=('antigravity' aid) =(b+| (gj meta 'signedIn')))  ~
  =/  from-meta=(list [id=@t label=@t])
    %+  murn  (ga meta 'models')
    |=  m=json
    ^-  (unit [id=@t label=@t])
    =/  mid=@t  (trim-cord (gs m 'id'))
    ?:  =('' mid)  ~
    =/  lbl=@t  (trim-cord (gs m 'label'))
    `[mid ?:(=('' lbl) mid lbl)]
  ?^  from-meta  from-meta
  ?:  =('claude-code' aid)  reins-claude-models
  ~[['default' 'Default']]
::  +reins-host-agents: inference-capable chat agents on one online host
::
++  reins-host-agents
  |=  inv=json
  ^-  (list [id=@t name=@t models=(list [id=@t label=@t])])
  ?.  =('up' (gs inv 'harness'))  ~
  %+  murn  (ga inv 'agents')
  |=  ag=json
  ^-  (unit [id=@t name=@t models=(list [id=@t label=@t])])
  =/  aid=@t  (trim-cord (gs ag 'id'))
  ?.  (reins-chat-agent aid)  ~
  =/  ms=(list [id=@t label=@t])  (reins-agent-models ag)
  ?~  ms  ~
  =/  nm=@t  (trim-cord (gs ag 'name'))
  `[aid ?:(=('' nm) aid nm) ms]
::  +reins-has-agent: does this online inventory offer the named agent
::  with inference support
::
++  reins-has-agent
  |=  [want=@ta inv=json]
  ^-  ?
  =/  ags  (reins-host-agents inv)
  (lien ags |=([id=@t *] =(`@t`want id)))
::  +reins-host-has-account: does this inventory advertise the account
::  for the given agent (or does it omit an accounts list)
::
++  reins-host-has-account
  |=  [want=@ta acct=@t inv=json]
  ^-  ?
  ?:  =('' acct)  &
  %+  lien  (ga inv 'agents')
  |=  ag=json
  ?.  =(`@t`want (trim-cord (gs ag 'id')))  |
  =/  meta=json  (fall (de:json:html (gs ag 'meta')) [%o ~])
  =/  accts=(list @t)  (strings (ga meta 'accounts'))
  ?:  =(~ accts)  &
  (lien accts |=(a=@t =(acct a)))
::  +reins-import-rows: deduplicated disabled catalog rows across one or
::  more host inventories, each id shaped as <agent>/<model>
::
++  reins-import-rows
  |=  [provider=@t invs=(list json)]
  ^-  (list model-row)
  =/  st=[seen=(set @t) out=(list model-row)]  [~ ~]
  =.  st
    %+  roll  invs
    |=  [inv=json acc=_st]
    ^-  _st
    %+  roll  (reins-host-agents inv)
    |=  [[aid=@t * ms=(list [id=@t label=@t])] a2=_acc]
    ^-  _st
    %+  roll  ms
    |=  [[mid=@t *] a3=_a2]
    ^-  _st
    =/  full=@t  (rap 3 aid '/' mid ~)
    ?:  |((gth (met 3 full) max-model-id) (~(has in seen.a3) full))  a3
    :-  (~(put in seen.a3) full)
    [[full provider full 0 0 0 0 | ~] out.a3]
  (flop out.st)
::  +reins-parse-upstream: split a catalog upstream id into a chat agent
::  and model. Accepts "<agent>/<model>", a bare chat agent id (model
::  "default"), or a bare claude model id ("default" or "claude-*").
::  Rejects any non-chat agent or unrecognized bare name.
::
++  reins-parse-upstream
  |=  upstream=@t
  ^-  (unit [agent=@ta model=@t])
  =/  clean=@t  (trim-cord upstream)
  ?:  =('' clean)  ~
  =/  tap=tape  (trip clean)
  =/  at=(unit @ud)  (find "/" tap)
  ?~  at
    ?:  &((reins-chat-agent clean) ((sane %ta) clean))
      `[`@ta`clean 'default']
    ?:  |(=('default' clean) =("claude-" (scag 7 tap)))
      `[%claude-code clean]
    ~
  =/  ag=@t  (crip (scag u.at tap))
  =/  mo=@t  (crip (slag +(u.at) tap))
  ?.  &((reins-chat-agent ag) ((sane %ta) ag) !=('' mo))  ~
  `[`@ta`ag mo]
::  +reins-start-opts: opts JSON cord for start-session. Always sets
::  inference:true, review:true and permissionMode:"default" so Reins
::  strips tools, MCP servers and grants.
::
++  reins-start-opts
  |=  [model=@t account=@t]
  ^-  @t
  =/  ps=(list [@t json])
    ~[['inference' b+&] ['review' b+&] ['permissionMode' s+'default']]
  =?  ps  &(!=('' model) !=('default' model))
    (snoc ps `[@t json]`['model' s+model])
  =?  ps  !=('' account)
    (snoc ps `[@t json]`['account' s+account])
  (en:json:html (pairs:enjs:format ps))
++  reins-sid-json
  |=  [our=@p key=@uv]
  ^-  json
  (pairs:enjs:format ~[['controller' s+(scot %p our)] ['key' s+(scot %uv key)]])
++  reins-do-json
  |=  [host=@p cmd=json]
  ^-  json
  (pairs:enjs:format ~[['host' s+(scot %p host)] ['command' cmd]])
::  +reins-data-image: parse a data:image/<kind>[;params];base64,<b64>
::  URL for the four image types Reins accepts
::
++  reins-data-image
  |=  url=@t
  ^-  (unit [mime=@t data=@t])
  =/  tap=tape  (trip url)
  ?.  =("data:" (scag 5 tap))  ~
  =/  rest=tape  (slag 5 tap)
  =/  mark=(unit @ud)  (find ";base64," rest)
  ?~  mark  ~
  =/  head=tape  (scag u.mark rest)
  =/  semi=(unit @ud)  (find ";" head)
  =/  mime=@t  (crip (cass ?~(semi head (scag u.semi head))))
  =/  data=@t  (crip (slag (add u.mark 8) rest))
  ?:  =('' data)  ~
  ?.  ?|  =('image/jpeg' mime)
          =('image/png' mime)
          =('image/webp' mime)
          =('image/gif' mime)
      ==
    ~
  `[mime data]
::  +reins-req-why: refuse OpenAI chat request fields that a headless
::  Reins turn cannot honor (tools, or non-data-URI image URLs)
::
++  reins-req-why
  |=  jon=json
  ^-  (unit @t)
  ?.  ?=([%o *] jon)  ~
  ?:  |(?=(^ (ga jon 'tools')) ?=(^ (ga jon 'functions')))
    `'tools: not supported on a reins provider'
  =/  msgs=(list json)  (ga jon 'messages')
  |-  ^-  (unit @t)
  ?~  msgs  ~
  =/  c=json  (gj i.msgs 'content')
  ?.  ?=([%a *] c)  $(msgs t.msgs)
  =/  parts=(list json)  p.c
  =/  bad=?
    %+  lien  parts
    |=  part=json
    ?.  =('image_url' (gs part 'type'))  |
    =/  iu=json  (gj part 'image_url')
    =/  u=@t  ?:(?=([%s *] iu) p.iu (gs iu 'url'))
    ?=(~ (reins-data-image u))
  ?:  bad  `'images: only base64 data URIs (jpeg, png, webp, gif) are supported on a reins provider'
  $(msgs t.msgs)
::  +strip-reins-suggested: remove any tier or resolved model pointing
::  at a reins catalog row before writing a remote customer's view
::
++  strip-reins-suggested
  |=  [sug=json reins-models=(set @t)]
  ^-  json
  ?.  ?=([%o *] sug)  sug
  ?:  =(~ reins-models)  sug
  =/  rev=@ud  (gn sug 'rev')
  =/  tj=json  (gj sug 'tiers')
  =/  fj=json  (gj sug 'features')
  =/  tiers=(map @t @t)
    ?.  ?=([%o *] tj)  ~
    %-  malt
    %+  murn  ~(tap by p.tj)
    |=  [k=@t v=json]
    ?.  ?=([%s *] v)  ~
    ?:  (~(has in reins-models) p.v)  ~
    `[k p.v]
  =/  feats=(map @t @t)
    ?.  ?=([%o *] fj)  ~
    %-  malt
    %+  murn  ~(tap by p.fj)
    |=  [k=@t v=json]
    ?.  ?=([%s *] v)  ~
    ?.  (~(has by tiers) p.v)  ~
    `[k p.v]
  (en-suggestion rev [tiers feats])
::  +reins-msg-parts: read text and data-URI images out of an OpenAI
::  message's content (string or array of parts)
::
++  reins-msg-parts
  |=  content=json
  ^-  [text=@t images=(list [mime=@t data=@t])]
  ?:  ?=([%s *] content)  [p.content ~]
  ?.  ?=([%a *] content)  ['' ~]
  =/  st=[txts=(list @t) imgs=(list [mime=@t data=@t])]  [~ ~]
  =.  st
    %+  roll  p.content
    |=  [part=json acc=_st]
    ^-  _st
    =/  typ=@t  (gs part 'type')
    ?:  =('text' typ)
      =/  tx=@t  (gs part 'text')
      ?:(=('' tx) acc acc(txts [tx txts.acc]))
    ?.  =('image_url' typ)  acc
    =/  iu=json  (gj part 'image_url')
    =/  u=@t  ?:(?=([%s *] iu) p.iu (gs iu 'url'))
    =/  im=(unit [mime=@t data=@t])  (reins-data-image u)
    ?~(im acc acc(imgs [u.im imgs.acc]))
  [(join-cords '\0a' (flop txts.st)) (flop imgs.st)]
::  +reins-chat-prompt: convert an OpenAI /v1/chat/completions request
::  into a single headless Reins turn prompt plus any inline images
::
++  reins-chat-prompt
  |=  jon=json
  ^-  [text=@t images=(list [mime=@t data=@t])]
  =/  msgs=(list json)  (ga jon 'messages')
  =/  st=[sys=(list @t) turns=(list [role=@t text=@t]) imgs=(list [mime=@t data=@t])]
    [~ ~ ~]
  =.  st
    %+  roll  msgs
    |=  [m=json acc=_st]
    ^-  _st
    =/  role=@t  (gs m 'role')
    =/  got=[text=@t images=(list [mime=@t data=@t])]
      (reins-msg-parts (gj m 'content'))
    =.  imgs.acc  (weld imgs.acc images.got)
    ?:  |(=('system' role) =('developer' role))
      ?:(=('' text.got) acc acc(sys [text.got sys.acc]))
    ?:  =('' text.got)  acc
    acc(turns [[role text.got] turns.acc])
  =/  sys-t=@t  (join-cords '\0a\0a' (flop sys.st))
  =/  turns=(list [role=@t text=@t])  (flop turns.st)
  =/  body=@t
    ?:  &(?=([* ~] turns) =('user' role.i.turns))
      text.i.turns
    %+  join-cords  '\0a\0a'
    %+  turn  turns
    |=  [role=@t tx=@t]
    ^-  @t
    =/  who=@t
      ?:  =('user' role)       'User'
      ?:  =('assistant' role)  'Assistant'
      ?:  =('tool' role)       'Tool'
      role
    (rap 3 who ': ' tx ~)
  =/  rf=json  (gj jon 'response_format')
  =/  rft=@t   (gs rf 'type')
  =/  need-json=?  |(=('json_object' rft) =('json_schema' rft))
  =/  guard=@t
    ?:  need-json
      '[Headless single-turn mode: answer directly with the requested output only. Do not call tools or read or write files. Respond with valid JSON only.]'
    '[Headless single-turn mode: answer directly with the requested output only. Do not call tools or read or write files.]'
  =/  parts=(list @t)
    (skip `(list @t)`~[sys-t guard body] |=(t=@t =('' t)))
  [(join-cords '\0a\0a' parts) imgs.st]
::  +reins-fold-log: fold a /gx/reins/session/<our>/<key>/log/<seq>/json
::  page into accumulated text, token counts, terminal flags and any
::  permission requests to deny
::
++  reins-fold-log
  |=  [log=json cur-seq=@ud cur-text=@t cur-work=? cur-in=@ud cur-out=@ud]
  ^-  [next-seq=@ud text=@t done=? failed=(unit @t) saw-work=? perm-ids=(list @t) in=@ud out=@ud]
  =/  rows=(list json)  ?:(?=([%a *] log) p.log ~)
  =/  st=[nseq=@ud txt=@t done=? fail=(unit @t) work=? perms=(list @t) in=@ud out=@ud]
    [cur-seq cur-text | ~ cur-work ~ cur-in cur-out]
  =.  st
    %+  roll  rows
    |=  [row=json acc=_st]
    ^-  _st
    =/  sq=@ud  (gn row 'seq')
    ?:  (lth sq nseq.acc)  acc
    =.  nseq.acc  +(sq)
    =/  ev=json  (gj row 'event')
    =/  typ=@t  (gs ev 'type')
    ?:  =('permission-request' typ)
      =/  rid=@t  (gs ev 'reqId')
      ?:(=('' rid) acc acc(perms [rid perms.acc]))
    ?:  =('status' typ)
      =/  s=@t  (gs ev 'status')
      =/  det=@t  (gs ev 'detail')
      ?:  =('done' s)  acc(done &)
      ?:  |(=('failed' s) =('killed' s) =('orphaned' s) =('unreachable' s))
        acc(fail `?:(=('' det) s det))
      ?:  &(=('running' s) |(=('turn failed:' (end [3 12] det)) =('logged-out:' (end [3 11] det))))
        acc(fail `det)
      acc
    ?.  =('output' typ)  acc
    =/  inner=(unit json)  (de:json:html (gs ev 'content'))
    ?~  inner  acc
    ?.  ?=([%o *] u.inner)  acc
    =/  o=json  u.inner
    ?:  =('override-cap' (gs o 'action'))
      =/  nt=@t  (gs o 'note')
      acc(fail `?:(=('' nt) 'reins cost cap refused turn' nt))
    =/  chunk=@t  (gs o 'text')
    ?.  =('' chunk)
      =/  sep=@t  ?:(=('' txt.acc) '' '\0a\0a')
      acc(txt (rap 3 txt.acc sep chunk ~), work &)
    =/  trn=@t  (gs o 'turn')
    ?:  =('working' trn)  acc(work &)
    ?:  &(=('idle' trn) |(work.acc !=('' txt.acc) (gth in.acc 0) (gth out.acc 0)))
      acc(done &)
    =/  uj=json  (gj o 'usage')
    ?.  ?=([%o *] uj)  acc
    =/  in-t=@ud  (gn uj 'inputTokens')
    =/  out-t=@ud  (gn uj 'outputTokens')
    acc(in (add in.acc in-t), out (add out.acc out-t), work &)
  [nseq.st txt.st done.st fail.st work.st (flop perms.st) in.st out.st]
::  +reins-wrap-chat-resp: package a Reins answer as an OpenAI chat
::  completion JSON cord so every proxy caller, decision caller and
::  usage reader sees the exact standard shape
::
++  reins-wrap-chat-resp
  |=  [id=@t model=@t created=@ud text=@t in=@ud out=@ud]
  ^-  @t
  =/  msg=json  (pairs:enjs:format ~[['role' s+'assistant'] ['content' s+text]])
  =/  ch=json   (pairs:enjs:format ~[['index' (en-num 0)] ['message' msg] ['finish_reason' s+'stop']])
  =/  usg=json
    %-  pairs:enjs:format
    :~  ['prompt_tokens' (en-num in)]
        ['completion_tokens' (en-num out)]
        ['total_tokens' (en-num (add in out))]
    ==
  %-  en:json:html
  %-  pairs:enjs:format
  :~  ['id' s+id]
      ['object' s+'chat.completion']
      ['created' (en-num created)]
      ['model' s+model]
      ['choices' a+~[ch]]
      ['usage' usg]
  ==
::  +de-op-reins-track: record or drop an in-flight ephemeral Reins
::  session so tick can reap any left behind by a crash or reload
::
++  de-op-reins-track
  |=  jon=json
  ^-  (each [key=@t host=@t drop=?] @t)
  =/  key=@t  (gs jon 'key')
  ?:  =('' key)  [%| 'key: required']
  =/  drp=?  (gb jon 'drop')
  ?:  drp  [%& [key '' &]]
  [%& [key (gs jon 'host') |]]
::  +reins-gone-err: whether a %reins forget-session nack means the
::  session does not exist there (so keeping the tracking row would
::  retry forever)
::
++  reins-gone-err
  |=  err=@t
  ^-  ?
  =/  low=tape  (cass (trip err))
  ?|  ?=(^ (find "no-such-session" low))
      ?=(^ (find "no agent reins" low))
  ==
::  ==  host billing (Infinitum Systems stored-card link) and usage gauge
::
++  max-topup-micro        500.000.000         ::  $500.00 single in-situ top-up cap
++  min-stored-card-micro  1.000.000           ::  $1.00 minimum stored-card top-up
++  max-topup-daily-micro  1.000.000.000       ::  $1,000.00 rolling 24h stored-card cap
++  max-topup-daily-count  10                  ::  at most 10 stored-card charges per 24h
::  +clip-cord: truncate a cord to at most .cap UTF-8 bytes without
::  splitting a multi-byte UTF-8 sequence.
::
++  clip-cord
  |=  [t=@t cap=@ud]
  ^-  @t
  ?:  (lte (met 3 t) cap)  t
  =/  tap=tape  (scag cap (trip t))
  ::  if the cut fell mid-sequence (next byte is a UTF-8 continuation
  ::  byte 0x80..0xbf), trim trailing continuation bytes and their lead byte
  =/  nxt=@  (cut 3 [cap 1] t)
  ?.  =(0x80 (dis nxt 0xc0))  (crip tap)
  =/  rev=tape  (flop tap)
  |-  ^-  @t
  ?~  rev  ''
  ?:  =(0x80 (dis i.rev 0xc0))  $(rev t.rev)
  (crip (flop t.rev))
::  +$  host-billing: link to a hosting provider (e.g. Infinitum Systems)
::  that can charge the customer's stored payment method in situ. The
::  bearer token stays on this ship and is never returned in cleartext.
::
+$  host-billing
  $:  provider=@t
      url=@t
      token=@t
      label=@t
      card-hint=@t
      enabled=?
  ==
++  empty-host-billing  ^-(host-billing ['' '' '' '' '' |])
::  +host-billing-linked: true when an enabled host-billing endpoint and
::  auth token are both configured.
::
++  host-billing-linked
  |=  h=host-billing
  ^-  ?
  &(enabled.h !=('' url.h) !=('' token.h))
::  +ascii-token-ok: printable non-whitespace ASCII only (prevents CRLF /
::  header injection when placed into Authorization: Bearer <token>).
::
++  ascii-token-ok
  |=  t=@t
  ^-  ?
  (levy (trip t) |=(c=@ &((gte c 33) (lte c 126))))
::  +is-masked-token: whether an incoming token string is a masked value
::  returned by +mask (starts with UTF-8 bullets '••••').
::
++  is-masked-token
  |=  t=@t
  ^-  ?
  =/  pre=@t  '••••'
  =/  plen=@ud  (met 3 pre)
  &((gte (met 3 t) plen) =(pre (end [3 plen] t)))
::  +split-authority: extract URL authority up to first /, ?, or #.
::
++  split-authority
  |=  rest=tape
  ^-  tape
  |-  ^-  tape
  ?~  rest  ~
  ?:  |(=('/' i.rest) =('?' i.rest) =('#' i.rest))  ~
  [i.rest $(rest t.rest)]
::  +loop-authority-ok: exact loopback host, optionally with :digits port
::  (1..65535). Rejects userinfo like localhost:x@evil.com.
::
++  loop-authority-ok
  |=  [auth=tape host=tape]
  ^-  ?
  =/  hlen=@ud  (lent host)
  ?.  =(host (scag hlen auth))  |
  =/  tail=tape  (slag hlen auth)
  ?~  tail  &
  ?.  =(':' i.tail)  |
  =/  pstr=tape  t.tail
  ?:  |(=(~ pstr) (gth (lent pstr) 5))  |
  ?.  (levy pstr |=(c=@ &((gte c '0') (lte c '9'))))  |
  =/  port=(unit @ud)  (rush (crip pstr) dem)
  &(?=(^ port) (gth u.port 0) (lte u.port 65.535))
::  +ends-with: true if tape .a ends with tape .suf.
::
++  ends-with
  |=  [a=tape suf=tape]
  ^-  ?
  =/  al=@ud  (lent a)
  =/  sl=@ud  (lent suf)
  ?:  (lth al sl)  |
  =(suf (slag (sub al sl) a))
::  +host-of-authority: split authority into [host valid-port?],
::  rejecting userinfo (@), IPv6 brackets, or invalid ports.
::
++  host-of-authority
  |=  auth=tape
  ^-  (unit tape)
  ?:  =(~ auth)  ~
  ?:  ?=(^ (find "@" auth))  ~
  ?:  |(?=(^ (find "[" auth)) ?=(^ (find "]" auth)))  ~
  =/  col=(unit @ud)  (find ":" auth)
  ?~  col  `auth
  =/  host=tape  (scag u.col auth)
  =/  pstr=tape  (slag +(u.col) auth)
  ?:  |(=(~ host) =(~ pstr) (gth (lent pstr) 5))  ~
  ?.  (levy pstr |=(c=@ &((gte c '0') (lte c '9'))))  ~
  =/  port=(unit @ud)  (rush (crip pstr) dem)
  ?.  &(?=(^ port) (gth u.port 0) (lte u.port 65.535))  ~
  `host
::  +last-label: substring after the last '.' in a tape, or ~ if none.
::
++  last-label
  |=  t=tape
  ^-  tape
  =/  rev=tape  (flop t)
  =/  dot=(unit @ud)  (find "." rev)
  ?~  dot  ~
  (flop (scag u.dot rev))
::  +safe-https-url: strict https:// URL with a public DNS hostname (no
::  whitespace/control chars, no userinfo, no raw IPv4/IPv6/hex/octal/
::  decimal IP literals, no .localhost/.local/.localdomain/.internal/.arpa).
::
++  safe-https-url
  |=  [u=@t cap=@ud]
  ^-  ?
  =/  len=@ud  (met 3 u)
  ?:  |(=(0 len) (gth len cap))  |
  =/  tap=tape  (trip u)
  ?.  (levy tap |=(c=@ &((gte c 33) (lte c 126))))  |
  =/  low=tape  (cass tap)
  ?.  =("https://" (scag 8 low))  |
  =/  auth=tape  (split-authority (slag 8 low))
  =/  mhost=(unit tape)  (host-of-authority auth)
  ?~  mhost  |
  =/  h=tape  u.mhost
  ?~  h  |
  =/  ht=tape  h
  ?:  |(=('.' i.h) =('.' (rear `tape`ht)))  |
  ?:  ?=(^ (find ".." ht))  |
  ?.  (levy ht |=(c=@ |(&((gte c 'a') (lte c 'z')) &((gte c '0') (lte c '9')) =('-' c) =('.' c))))  |
  ::  require an alphabetic TLD of at least 2 letters ([a-z]{2,}), which
  ::  blocks all raw IPv4, hex (0x7f.0.0.1), octal, decimal, and single-label hosts
  =/  tld=tape  (last-label ht)
  ?:  (lth (lent tld) 2)  |
  ?.  (levy tld |=(c=@ &((gte c 'a') (lte c 'z'))))  |
  ?:  ?|  (ends-with ht ".localhost")
          (ends-with ht ".local")
          (ends-with ht ".localdomain")
          (ends-with ht ".internal")
          (ends-with ht ".arpa")
      ==
    |
  &
::  +safe-billing-url-mode: strict https:// URL, plus exact loopback
::  http:// (localhost, 127.0.0.1, [::1]) only when allow-loop is %.y
::  (stub/dev mode).
::
++  safe-billing-url-mode
  |=  [u=@t cap=@ud allow-loop=?]
  ^-  ?
  ?:  (safe-https-url u cap)  &
  ?.  allow-loop  |
  =/  len=@ud  (met 3 u)
  ?:  |(=(0 len) (gth len cap))  |
  =/  tap=tape  (trip u)
  ?.  (levy tap |=(c=@ &((gte c 33) (lte c 126))))  |
  =/  low=tape  (cass tap)
  ?.  =("http://" (scag 7 low))  |
  =/  auth=tape  (split-authority (slag 7 low))
  ?:  =(~ auth)  |
  ?:  ?=(^ (find "@" auth))  |
  ?|  (loop-authority-ok auth "localhost")
      (loop-authority-ok auth "127.0.0.1")
      (loop-authority-ok auth "[::1]")
  ==
++  safe-billing-url
  |=  [u=@t cap=@ud]
  ^-  ?
  (safe-billing-url-mode u cap |)
::  +de-host-billing-with: parse an incoming host-billing config document.
::  Loopback http:// URLs are accepted only when allow-loop is %.y.
::
++  de-host-billing-with
  |=  [jon=json allow-loop=?]
  ^-  (each host-billing @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  =/  url=@t  (trim-cord (gs jon 'url'))
  ?:  &(!=('' url) !(safe-billing-url-mode url max-url allow-loop))
    [%| ?:(allow-loop 'url: must be an https:// URL (or loopback http:// in stub mode), at most 500 bytes' 'url: must be a public https:// URL, at most 500 bytes')]
  =/  prov0=@t  (trim-cord (gs jon 'provider'))
  =/  prov=@t  ?:(&(=('' prov0) !=('' url)) 'infinitum' prov0)
  ?:  (gth (met 3 prov) max-id)  [%| 'provider: at most 64 bytes']
  =/  tok=@t  (trim-cord (gs jon 'token'))
  ?:  (gth (met 3 tok) max-url)  [%| 'token: at most 500 bytes']
  ?:  &(!=('' tok) !(is-masked-token tok) !(ascii-token-ok tok))
    [%| 'token: printable non-whitespace ASCII only']
  =/  lab0=@t  (trim-cord (gs jon 'label'))
  =/  lab=@t
    ?:  !=('' lab0)  lab0
    ?:  &(!=('' url) =('infinitum' prov))  'Infinitum Systems'
    prov
  ?:  (gth (met 3 lab) max-id)  [%| 'label: at most 64 bytes']
  =/  hint=@t  (trim-cord (gs jon 'card_hint'))
  ?:  (gth (met 3 hint) max-id)  [%| 'card_hint: at most 64 bytes']
  =/  en=?
    ?:  =('' url)  |
    ?:  (has-key jon 'enabled')  (gb jon 'enabled')
    &
  [%& [prov url tok lab hint en]]
++  de-host-billing
  |=  jon=json
  ^-  (each host-billing @t)
  (de-host-billing-with jon |)
::  +merge-host-billing: preserve the stored token only when the URL did
::  not change and the caller sent blank or a masked round-trip value.
::  Changing the URL clears any previous token so a URL edit cannot
::  exfiltrate a stored secret. Preserves stored enabled state when a
::  PUT to an existing URL omits enabled.
::
++  merge-host-billing
  |=  [fresh=host-billing incoming=json stored=host-billing]
  ^-  host-billing
  ?:  =('' url.fresh)  empty-host-billing
  =/  clear-tok=?  &((has-key incoming 'token') ?=(~ (gj incoming 'token')))
  =/  masked-tok=?
    ?|  (is-masked-token token.fresh)
        &(!=('' token.stored) =(token.fresh (mask token.stored)))
    ==
  =/  same-url=?  =(url.fresh url.stored)
  =/  tok=@t
    ?:  clear-tok  ''
    ?:  |(=('' token.fresh) masked-tok)
      ?:(same-url token.stored '')
    token.fresh
  =/  en=?
    ?:  (has-key incoming 'enabled')  enabled.fresh
    ?:  &(same-url !=('' url.stored))  enabled.stored
    &
  fresh(token tok, enabled en)
::  +de-host-billing-stored: read stored /host-billing.json defensively.
::  Preserves loopback dev links when reading disk so owners can view or
::  edit them; live-mode charges re-check +safe-billing-url-mode before
::  sending any request.
::
++  de-host-billing-stored
  |=  jon=json
  ^-  host-billing
  =/  got  (de-host-billing-with jon &)
  ?:(?=(%| -.got) empty-host-billing p.got)
::  +en-host-billing-full: stored shape, kept on disk only.
::
++  en-host-billing-full
  |=  h=host-billing
  ^-  json
  %-  pairs:enjs:format
  :~  ['provider' s+provider.h]
      ['url' s+url.h]
      ['token' s+token.h]
      ['label' s+label.h]
      ['card_hint' s+card-hint.h]
      ['enabled' b+enabled.h]
  ==
::  +en-host-billing-public: owner-safe view; token is masked and never
::  returned in cleartext.
::
++  en-host-billing-public
  |=  h=host-billing
  ^-  json
  %-  pairs:enjs:format
  :~  ['linked' b+(host-billing-linked h)]
      ['enabled' b+enabled.h]
      ['provider' s+provider.h]
      ['url' s+url.h]
      ['label' s+label.h]
      ['card_hint' s+card-hint.h]
      ['token_set' b+!=('' token.h)]
      ['token' s+(mask token.h)]
  ==
::  +en-host-billing-summary: minimal metadata for /api/usage and widgets.
::
++  en-host-billing-summary
  |=  h=host-billing
  ^-  json
  %-  pairs:enjs:format
  :~  ['linked' b+(host-billing-linked h)]
      ['provider' s+provider.h]
      ['label' s+label.h]
      ['card_hint' s+card-hint.h]
  ==
::  +pad2-num: zero-pad a 0..99 integer to two ASCII digits.
::
++  pad2-num
  |=  n=@ud
  ^-  tape
  ?:  (lth n 10)  ['0' (a-co:co n)]
  (a-co:co n)
::  +format-usd: format signed microdollars (1 USD = 1,000,000) into a
::  compact display string matching Grubbery's shell helper.
::
++  format-usd
  |=  [bal=@sd free=?]
  ^-  @t
  ?:  free  'Free (self-hosted)'
  ?:  =(--0 bal)  '$0.00'
  =/  neg=?  !(syn:si bal)
  =/  mag=@ud  (abs:si bal)
  ?:  (lth mag 10.000)
    (crip ?:(neg "-<$0.01" "<$0.01"))
  =/  cents=@ud  (div (add mag 5.000) 10.000)
  =/  dols=@ud  (div cents 100)
  =/  rem=@ud  (mod cents 100)
  =/  body=tape  (weld "$" (weld (a-co:co dols) (weld "." (pad2-num rem))))
  (crip ?:(neg ['-' body] body))
::  +sum-daily-30: compact 30-day usage totals derived from a daily-usage
::  document so remote status.json carries accurate 30-day totals under
::  grubbery's 8 KB inline remote-peek limit.
::
++  sum-daily-30
  |=  daily=json
  ^-  json
  =/  all=(list json)  (ga daily 'series')
  =/  n=@ud  (lent all)
  =/  last30=(list json)  ?:((gth n 30) (slag (sub n 30) all) all)
  =/  acc=[s=@ud q=@ud ti=@ud to=@ud]  [0 0 0 0]
  =.  acc
    %+  roll  last30
    |=  [day=json a=_acc]
    ^-  _acc
    :*  (add s.a (gn day 'spent'))
        (add q.a (gn day 'requests'))
        (add ti.a (gn day 'in'))
        (add to.a (gn day 'out'))
    ==
  %-  pairs:enjs:format
  :~  ['spent' (en-num s.acc)]
      ['requests' (en-num q.acc)]
      ['in' (en-num ti.acc)]
      ['out' (en-num to.acc)]
      ['tokens' (en-num (add ti.acc to.acc))]
  ==
::  +usage-summary: lightweight balance, usage gauge, recent history and
::  top-up capabilities for GET /api/usage and Grubbery's Ask Jake UI.
::
++  usage-summary
  |=  $:  self=@p
          vendor=@t
          free=?
          view=json
          hb=host-billing
          min-topup=@ud
          now=@da
      ==
  ^-  json
  =/  bal=@sd  (gsd view 'balance')
  =/  closed=?  (gb view 'closed')
  =/  configured=?  !=('' vendor)
  =/  funded=?  &(!closed |(free &((syn:si bal) !=(--0 bal))))
  =/  fetched=@t  (gs view 'fetched')
  =/  seen=(unit @da)  (gt view 'fetched')
  =/  stale=@ud
    ?~  seen  0
    ?:  (lth now u.seen)  0
    (div (sub now u.seen) ~s1)
  =/  ledger=(list json)  (ga view 'ledger')
  =/  cutoff=@da  ?:((lth now ~d30) *@da (sub now ~d30))
  =/  u30j=json  (gj view 'usage_30d')
  =/  series=(list json)  (ga (gj view 'daily') 'series')
  =/  cred=@ud
    %+  roll  ledger
    |=  [r=json acc=@ud]
    ^-  @ud
    ?:(=('credit' (gs r 'kind')) (add acc (gn r 'amount')) acc)
  =/  use30=[spent30=@ud reqs30=@ud toks30=@ud floor=?]
    ?:  &(?=([%o *] u30j) (has-key u30j 'spent'))
      =/  toks=@ud
        ?:  (has-key u30j 'tokens')  (gn u30j 'tokens')
        (add (gn u30j 'in') (gn u30j 'out'))
      [(gn u30j 'spent') (gn u30j 'requests') toks |]
    ?^  series
      =/  all=(list json)  series
      =/  n=@ud  (lent all)
      =/  last30=(list json)  ?:((gth n 30) (slag (sub n 30) all) all)
      =/  acc=[s=@ud q=@ud t=@ud]  [0 0 0]
      =.  acc
        %+  roll  last30
        |=  [day=json a=_acc]
        ^-  _acc
        :*  (add s.a (gn day 'spent'))
            (add q.a (gn day 'requests'))
            (add t.a (add (gn day 'in') (gn day 'out')))
        ==
      [s.acc q.acc t.acc |]
    =/  acc=[s=@ud q=@ud t=@ud]  [0 0 0]
    =.  acc
      %+  roll  ledger
      |=  [r=json a=_acc]
      ^-  _acc
      ?.  =('debit' (gs r 'kind'))  a
      =/  at=(unit @da)  (gt r 'at')
      ?.  &(?=(^ at) (gte u.at cutoff))  a
      :*  (add s.a (gn r 'amount'))
          +(q.a)
          (add t.a (add (gn r 'in') (gn r 'out')))
      ==
    =/  old-in=?
      ?~  ledger  |
      =/  last-row=json  (rear `(list json)`ledger)
      =/  old-at=(unit @da)  (gt last-row 'at')
      &(?=(^ old-at) (gte u.old-at cutoff))
    [s.acc q.acc t.acc &(old-in (gte (lent ledger) 20))]
  =/  remaining=@ud  ?:((syn:si bal) (abs:si bal) 0)
  =/  ref=@ud  (add remaining spent30.use30)
  =/  pct=@ud
    ?:  free  100
    ?:  |(!configured closed =(0 remaining))  0
    ?:  =(0 ref)  100
    =/  raw=@ud  (div (add (mul remaining 100) (div ref 2)) ref)
    ?:  =(0 raw)  1
    (min 100 raw)
  =/  tone=@t
    ?:  free  'free'
    ?.  configured  'unconfigured'
    ?:  closed  'closed'
    ?:  =(0 remaining)  'empty'
    ?:  |((lth remaining 1.000.000) (lte pct 20))  'low'
    'ok'
  =/  linked=?  (host-billing-linked hb)
  =/  can-topup=?  &(configured !free !closed)
  =/  method=@t  ?:(linked 'stored-card' 'checkout')
  =/  v-min=@ud  (gn view 'min_topup')
  =/  eff-min=@ud
    ?:  (gth v-min 0)  v-min
    ?:  (gth min-topup 0)  min-topup
    5.000.000
  ::  whitelist only public lease fields (never expose key/secret/hash)
  =/  lease=json
    =/  lj=json  (gj view 'lease')
    ?.  &(?=([%o *] lj) !=(~ p.lj))  ~
    %-  pairs:enjs:format
    :~  ['usage' (en-num (gn lj 'usage'))]
        ['limit' (en-num (gn lj 'limit'))]
        ['disabled' b+(gb lj 'disabled')]
    ==
  =/  gauge=json
    %-  pairs:enjs:format
    :~  ['percent' (en-num pct)]
        ['remaining' (en-num remaining)]
        ['spent_30d' (en-num spent30.use30)]
        ['credited' (en-num cred)]
        ['reference' (en-num ref)]
        ['requests_30d' (en-num reqs30.use30)]
        ['tokens_30d' (en-num toks30.use30)]
        ['floor' b+floor.use30]
        ['tone' s+tone]
    ==
  =/  topup=json
    %-  pairs:enjs:format
    :~  ['available' b+can-topup]
        ['method' s+method]
        ['stored_card' (en-host-billing-summary hb)]
        ['presets' a+~[(en-num 5.000.000) (en-num 10.000.000) (en-num 25.000.000)]]
        ['min_topup' (en-num eff-min)]
    ==
  %-  pairs:enjs:format
  :~  ['self' s+(scot %p self)]
      ['vendor' s+vendor]
      ['default_vendor' s+default-vendor-cord]
      ['configured' b+configured]
      ['free' b+free]
      ['closed' b+closed]
      ['funded' b+funded]
      ['balance' (en-sd bal)]
      ['balance_text' s+(format-usd bal free)]
      ['stale' (en-num stale)]
      ['fetched' s+fetched]
      ['status' s+tone]
      ['gauge' gauge]
      ['lease' lease]
      ['topup' topup]
      ['recent' a+(scag 10 ledger)]
      ['app_url' s+'/apps/armillary']
  ==
::  +balance-summary: compact live balance snapshot for GET /api/balance,
::  POST /api/balance/refresh, and Grubbery's AI conversation interface.
::
++  balance-summary
  |=  $:  self=@p
          vendor=@t
          free=?
          view=json
          mode=@t
          now=@da
          refreshed=?
      ==
  ^-  json
  =/  bal=@sd  (gsd view 'balance')
  =/  closed=?  (gb view 'closed')
  =/  configured=?  !=('' vendor)
  =/  funded=?  &(!closed |(free &((syn:si bal) !=(--0 bal))))
  =/  remaining=@ud  ?:((syn:si bal) (abs:si bal) 0)
  =/  low=?  &(!free configured !closed (gth remaining 0) (lth remaining 1.000.000))
  =/  status=@t
    ?:  free  'free'
    ?.  configured  'unconfigured'
    ?:  closed  'closed'
    ?:  =(0 remaining)  'empty'
    ?:  low  'low'
    'ok'
  =/  fetched=@t  (gs view 'fetched')
  =/  seen=(unit @da)  (gt view 'fetched')
  =/  stale=@ud
    ?~  seen  0
    ?:  (lth now u.seen)  0
    (div (sub now u.seen) ~s1)
  ::  whitelist only public lease fields (never expose key/secret/hash)
  =/  lease=json
    =/  lj=json  (gj view 'lease')
    ?.  &(?=([%o *] lj) !=(~ p.lj))  ~
    %-  pairs:enjs:format
    :~  ['usage' (en-num (gn lj 'usage'))]
        ['limit' (en-num (gn lj 'limit'))]
        ['disabled' b+(gb lj 'disabled')]
    ==
  %-  pairs:enjs:format
  :~  ['self' s+(scot %p self)]
      ['vendor' s+vendor]
      ['configured' b+configured]
      ['free' b+free]
      ['closed' b+closed]
      ['funded' b+funded]
      ['low_balance' b+low]
      ['balance' (en-sd bal)]
      ['balance_text' s+(format-usd bal free)]
      ['status' s+status]
      ['mode' s+mode]
      ['lease' lease]
      ['stale' (en-num stale)]
      ['fetched' s+fetched]
      ['fetch_ms' (en-num (gn view 'fetch_ms'))]
      ['rev' (en-num (gn view 'rev'))]
      ['refreshed' b+refreshed]
  ==
::  ==  in-situ top-up request and stored-card response codec
::
+$  topup-req
  $:  rail=?(%auto %stored-card %stripe %btcpay)
      plan=@t
      amount=@ud
      idem=@t
      wait=?
  ==
++  de-topup-req
  |=  jon=json
  ^-  (each topup-req @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  ?.  (wholes jon ~['amount'])  [%| 'amount: whole microdollars']
  =/  rraw=@t  (gs jon 'rail')
  =/  rail=(unit ?(%auto %stored-card %stripe %btcpay))
    ?:  |(=('' rraw) =('auto' rraw))  `%auto
    ?:  =('stored-card' rraw)          `%stored-card
    ?:  =('stripe' rraw)               `%stripe
    ?:  =('btcpay' rraw)               `%btcpay
    ~
  ?~  rail  [%| 'rail: auto, stored-card, stripe or btcpay']
  =/  plan=@t  (trim-cord (gs jon 'plan'))
  ?:  (gth (met 3 plan) max-id)  [%| 'plan: at most 64 bytes']
  =/  amt=@ud  (gn jon 'amount')
  ?:  &(=('' plan) =(0 amt))  [%| 'plan or amount required']
  ?:  &(!=('' plan) !=(0 amt))  [%| 'plan and amount: choose one']
  ?:  (gth amt max-topup-micro)
    [%| 'amount: exceeds $500.00 single top-up limit']
  =/  idem=@t  (trim-cord (gs jon 'idempotency_key'))
  ?:  &(!=('' idem) !(id-ok idem))
    [%| 'idempotency_key: letters, digits, _ and - only']
  =/  wt=?  ?:((has-key jon 'wait') (gb jon 'wait') &)
  [%& [u.rail plan amt idem wt]]
::  +en-stored-card-req: JSON body posted to the linked host-billing
::  stored-card charge endpoint (Infinitum Systems).
::
++  en-stored-card-req
  |=  [ship=@p vendor=@t plan=@t amount=@ud idem=@t]
  ^-  json
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p ship)]
      ['vendor' s+vendor]
      ['amount_micro' (en-num amount)]
      ['amount_cents' (en-num (div amount 10.000))]
      ['currency' s+'usd']
      ['plan' s+plan]
      ['idempotency_key' s+idem]
  ==
::  +$  stored-card-outcome: deterministic interpretation of the host
::  billing response. Only explicit no-card / fallback responses trigger
::  automatic Stripe checkout fallback; ambiguous failures (timeout, 5xx,
::  unrecognized 2xx) set ambiguous=%.y so callers never double-charge.
::
+$  stored-card-outcome
  $%  [%paid charge-id=@t credited=@ud]
      [%pending msg=@t]
      [%action url=@t msg=@t]
      [%fallback msg=@t]
      [%refused status=@ud msg=@t ambiguous=?]
  ==
++  parse-stored-card-resp
  |=  [status=@ud body=@t default-amount=@ud]
  ^-  stored-card-outcome
  ?:  =(0 status)
    [%refused 502 'host billing did not answer within two minutes; check your balance before retrying' &]
  =/  jon=json  (fall (de:json:html body) ~)
  =/  st=@t  (gs jon 'status')
  =/  ok=?  (gb jon 'ok')
  =/  code=@t  (gs jon 'code')
  =/  fb=?  (gb jon 'fallback')
  =/  raw-url=@t
    =/  u1=@t  (gs jon 'checkout_url')
    ?.  =('' u1)  u1
    =/  u2=@t  (gs jon 'next_action_url')
    ?.  =('' u2)  u2
    (gs jon 'url')
  =/  safe-url=@t  ?:((safe-https-url raw-url max-pay-url) raw-url '')
  =/  msg=@t
    =/  e1=@t  (read-error body)
    ?.  =('' e1)  e1
    =/  e2=@t  (gs jon 'detail')
    ?.  =('' e2)  e2
    (gs jon 'note')
  =/  is-fb-code=?
    ?|  =('no_payment_method' code)
        =('no_saved_card' code)
        =('not_linked' code)
        =('fallback_checkout' code)
    ==
  =/  is-paid-st=?
    ?|  =('paid' st)
        =('succeeded' st)
        =('credited' st)
    ==
  ?:  &((gte status 200) (lth status 300))
    ?:  &(=('requires_action' st) !=('' safe-url))
      [%action safe-url ?:(=('' msg) 'card requires confirmation' msg)]
    ?:  |(=('pending' st) =('processing' st))
      [%pending ?:(=('' msg) 'charge is processing; check your balance shortly' msg)]
    ?:  |(fb is-fb-code)
      [%fallback ?:(=('' msg) 'no saved card on file' msg)]
    ?:  |(is-paid-st &(ok =('' st)))
      =/  cid=@t
        =/  c1=@t  (gs jon 'charge_id')
        ?.  =('' c1)  c1
        =/  c2=@t  (gs jon 'payment_intent')
        ?.  =('' c2)  c2
        (gs jon 'id')
      =/  cred=@ud
        =/  cr1=@ud  (gn jon 'credited')
        ?:  (gth cr1 0)  cr1
        =/  cr2=@ud  (gn jon 'amount_micro')
        ?:  (gth cr2 0)  cr2
        default-amount
      [%paid cid cred]
    [%refused 502 ?:(=('' msg) 'host billing returned an unexpected response; check your balance before retrying' msg) &]
  ?:  &(|(=('requires_action' st) =('authentication_required' code)) !=('' safe-url))
    [%action safe-url ?:(=('' msg) 'card requires confirmation' msg)]
  =/  fb-status=?
    ?|  =(404 status)
        =(409 status)
        =(412 status)
        =(422 status)
    ==
  ?:  &(fb-status |(fb is-fb-code))
    [%fallback ?:(=('' msg) 'no saved card on file' msg)]
  ?:  =(402 status)
    [%refused 402 ?:(=('' msg) 'card was declined' msg) |]
  ?:  =(429 status)
    [%refused 429 ?:(=('' msg) 'host billing rate limited the request' msg) |]
  ?:  =(400 status)
    [%refused 400 ?:(=('' msg) 'invalid top-up request' msg) |]
  ?:  |(=(401 status) =(403 status))
    [%refused 502 ?:(=('' msg) 'host billing rejected the token' msg) |]
  [%refused 502 ?:(=('' msg) 'stored card charge failed; check your balance before retrying' msg) &]
::  ==  rolling 24h stored-card charge budget (stored in %fall /topup-budget.json)
::
++  prune-topup-budget
  |=  [doc=json now=@da]
  ^-  (list json)
  =/  rows=(list json)  ?:(?=([%a *] doc) p.doc ~)
  %+  skim  rows
  |=  r=json
  ^-  ?
  ?.  ?=([%o *] r)  |
  =/  at=(unit @da)  (gt r 'at')
  &(?=(^ at) (lth now (add u.at ~d1)))
++  check-topup-budget
  |=  [doc=json amount=@ud idem=@t now=@da]
  ^-  (each ~ @t)
  =/  rows=(list json)  (prune-topup-budget doc now)
  =/  same=(list json)  (skim rows |=(r=json =(idem (gs r 'idem'))))
  ?^  same
    ?:  =(amount (gn i.same 'amount'))  [%& ~]
    [%| 'idempotency_key: reused with a different amount']
  ?:  (gte (lent rows) max-topup-daily-count)
    [%| 'daily stored-card top-up count limit reached']
  =/  spent=@ud
    %+  roll  rows
    |=  [r=json acc=@ud]
    ^-  @ud
    (add acc (gn r 'amount'))
  ?:  (gth (add spent amount) max-topup-daily-micro)
    [%| 'daily stored-card top-up limit ($1,000 per 24 hours) exceeded']
  [%& ~]
++  reserve-topup-budget
  |=  [doc=json amount=@ud idem=@t now=@da]
  ^-  json
  =/  rows=(list json)  (prune-topup-budget doc now)
  ?:  (lien rows |=(r=json =(idem (gs r 'idem'))))
    [%a rows]
  :-  %a
  %+  snoc  rows
  %-  pairs:enjs:format
  :~  ['at' (en-time now)]
      ['amount' (en-num amount)]
      ['idem' s+idem]
  ==
++  release-topup-budget
  |=  [doc=json idem=@t now=@da]
  ^-  json
  =/  rows=(list json)  (prune-topup-budget doc now)
  [%a (skip rows |=(r=json =(idem (gs r 'idem'))))]
::  ==  direct checkout push and bounded status view
::
::  +de-pushed-checkout: validate and normalize a checkout row pushed
::  by our vendor inside a nudge poke, or ~ when malformed
::
++  de-pushed-checkout
  |=  jon=json
  ^-  (unit [nonce=@t row=json])
  ?.  ?=([%o *] jon)  ~
  =/  nonce=@t  (gs jon 'nonce')
  ?:  |(=('' nonce) (gth (met 3 nonce) max-id))  ~
  =/  rail=@t  (gs jon 'rail')
  ?:  (gth (met 3 rail) max-id)  ~
  =/  plan=@t  (gs jon 'plan')
  ?:  (gth (met 3 plan) max-name)  ~
  =/  status=@t  (gs jon 'status')
  ?:  |(=('' status) (gth (met 3 status) max-id))  ~
  =/  url=@t  (gs jon 'url')
  ?:  (gth (met 3 url) max-pay-url)  ~
  =/  sid=@t  (gs jon 'sid')
  ?:  (gth (met 3 sid) max-name)  ~
  =/  intent=@t  (gs jon 'intent')
  ?:  (gth (met 3 intent) max-name)  ~
  =/  expires=@t  (gs jon 'expires')
  ?:  (gth (met 3 expires) max-name)  ~
  =/  note=@t  (clip-cord (gs jon 'note') max-url)
  =/  row=json
    %-  pairs:enjs:format
    :~  ['nonce' s+nonce]
        ['rail' s+rail]
        ['plan' s+plan]
        ['amount' (en-num (gn jon 'amount'))]
        ['url' s+url]
        ['sid' s+sid]
        ['intent' s+intent]
        ['expires' s+expires]
        ['status' s+status]
        ['note' s+note]
    ==
  `[nonce row]
::  +merge-checkout-view: merge one pushed checkout row into the stored
::  view, scoping by vendor, rejecting older out-of-order pushes for the
::  same nonce via per-row row_rev, bumping view rev, and stamping fetched
::
++  merge-checkout-view
  |=  [view=json vendor=@t nonce=@t row=json rev=@ud now=@da]
  ^-  json
  =/  ov=@t  (gs view 'vendor')
  =/  same-v=?  |(=('' ov) =('' vendor) =(ov vendor))
  =/  base=json  ?:(same-v view [%o ~])
  =/  vm=(map @t json)  ?:(?=([%o *] base) p.base ~)
  =/  cj=json  (gj base 'checkouts')
  =/  cm=(map @t json)  ?:(?=([%o *] cj) p.cj ~)
  =/  cur-rev=@ud  (gn base 'rev')
  =/  next-rev=@ud  ?:((gth rev cur-rev) rev cur-rev)
  =/  prev=(unit json)  (~(get by cm) nonce)
  =/  prev-rev=@ud  ?~(prev 0 (gn u.prev 'row_rev'))
  =/  stamped=json
    ?.  &(?=([%o *] row) (gth rev 0))  row
    [%o (~(put by p.row) 'row_rev' (en-num rev))]
  =/  next-cm=(map @t json)
    ?:  &(!=(0 prev-rev) (lth rev prev-rev))  cm
    (~(put by cm) nonce stamped)
  =.  vm  (~(put by vm) 'checkouts' [%o next-cm])
  =?  vm  !=('' vendor)  (~(put by vm) 'vendor' s+vendor)
  =?  vm  (gth next-rev 0)  (~(put by vm) 'rev' (en-num next-rev))
  [%o (~(put by vm) 'fetched' (en-time now))]
::  +stamp-checkout-revs: stamp each checkout row in a view that has no
::  row_rev with the view's rev so later out-of-order pushes and
::  in-flight peeks compare per-row revisions accurately
::
++  stamp-checkout-revs
  |=  view=json
  ^-  json
  ?.  ?=([%o *] view)  view
  =/  rev=@ud  (gn view 'rev')
  ?:  =(0 rev)  view
  =/  cj=json  (gj view 'checkouts')
  ?.  ?=([%o *] cj)  view
  =/  stamped=(map @t json)
    %-  ~(urn by p.cj)
    |=  [k=@t row=json]
    ^-  json
    ?.  ?=([%o *] row)  row
    ?:  (gth (gn row 'row_rev') 0)  row
    [%o (~(put by p.row) 'row_rev' (en-num rev))]
  [%o (~(put by p.view) 'checkouts' [%o stamped])]
::  +preserve-newer-checkouts: keep pushed checkouts from .old when an
::  in-flight peek returned an older revision of the same vendor and
::  account, comparing per-row revisions so newer rows always win
::
++  preserve-newer-checkouts
  |=  [old=json fresh=json]
  ^-  json
  =/  f0=json  (stamp-checkout-revs fresh)
  ?.  &(?=([%o *] old) ?=([%o *] f0))  f0
  =/  ov=@t  (gs old 'vendor')
  =/  fv=@t  (gs f0 'vendor')
  ?:  &(!=('' ov) !=('' fv) !=(ov fv))  f0
  =/  os=@t  (gs old 'ship')
  =/  fs=@t  (gs f0 'ship')
  ?.  |(=('' os) =(os fs))  f0
  =/  or=@ud  (gn old 'rev')
  =/  fr=@ud  (gn f0 'rev')
  ?.  &((gth or fr) (lth (sub or fr) 100))  f0
  =/  oc=json  (gj old 'checkouts')
  ?.  ?=([%o *] oc)  f0
  =/  fc=json  (gj f0 'checkouts')
  =/  fcm=(map @t json)  ?:(?=([%o *] fc) p.fc ~)
  =/  merged=(map @t json)
    %+  roll  ~(tap by p.oc)
    |=  [[k=@t orow=json] acc=_fcm]
    =/  frow=(unit json)  (~(get by acc) k)
    ?~  frow  (~(put by acc) k orow)
    =/  orr=@ud  (gn orow 'row_rev')
    =/  frr=@ud  =/(r=@ud (gn u.frow 'row_rev') ?:((gth r 0) r fr))
    ?:  (gth orr frr)  (~(put by acc) k orow)
    acc
  :-  %o
  %-  ~(gas by p.f0)
  :~  ['checkouts' [%o merged]]
      ['rev' (en-num or)]
  ==
::  +trim-status-checkouts: strip long checkout URLs from closed rows
::  in status.json so the status payload stays under grubbery's 8 KB
::  inline limit; open rows keep their URLs intact
::
++  trim-status-checkouts
  |=  cj=json
  ^-  json
  ?.  ?=([%o *] cj)  cj
  :-  %o
  %-  ~(urn by p.cj)
  |=  [k=@t row=json]
  ^-  json
  ?.  ?=([%o *] row)  row
  =/  st=@t  (gs row 'status')
  ?:  |(=('pending' st) =('processing' st))  row
  [%o (~(put by p.row) 'url' s+'')]
::  +cap-checkout-urls: keep URLs on at most .keep newest open checkout
::  rows (by expires), stripping URLs on all other rows so oversized
::  open Stripe sessions do not crowd out the status ledger
::
++  cap-checkout-urls
  |=  [cj=json keep=@ud]
  ^-  json
  ?.  ?=([%o *] cj)  cj
  =/  open=(list [k=@t exp=@t])
    %+  murn  ~(tap by p.cj)
    |=  [k=@t row=json]
    ^-  (unit [@t @t])
    ?.  ?=([%o *] row)  ~
    =/  st=@t  (gs row 'status')
    ?.  |(=('pending' st) =('processing' st))  ~
    `[k (gs row 'expires')]
  ::  sort newest expires descending (ISO-8601 lexicographic order)
  =/  sorted=(list [k=@t exp=@t])
    %+  sort  open
    |=  [a=[k=@t exp=@t] b=[k=@t exp=@t]]
    !(aor exp.a exp.b)
  =/  kept=(set @t)
    (silt (turn (scag keep sorted) |=([k=@t exp=@t] k)))
  :-  %o
  %-  ~(urn by p.cj)
  |=  [k=@t row=json]
  ^-  json
  ?.  ?=([%o *] row)  row
  ?:  (~(has in kept) k)  row
  [%o (~(put by p.row) 'url' s+'')]
::  +fit-status-json: keep status.json safely below grubbery's 8192-byte
::  inline peek limit so remote reads stay single-RTT. Trims extra open
::  checkout URLs before shrinking the status ledger (history.json still
::  carries all 50 rows), and always keeps the newest open pay link.
::
++  fit-status-json
  |=  sj=json
  ^-  json
  ?.  ?=([%o *] sj)  sj
  ?:  (lte (met 3 (jam sj)) 7.200)  sj
  =/  cj=json  (gj sj 'checkouts')
  =/  rows=(list json)  (ga sj 'ledger')
  =/  try
    |=  [led=@ud keep=@ud]
    ^-  json
    :-  %o
    %-  ~(gas by p.sj)
    :~  ['ledger' a+(scag led rows)]
        ['checkouts' (cap-checkout-urls cj keep)]
    ==
  =/  c1=json  (try 20 2)
  ?:  (lte (met 3 (jam c1)) 7.200)  c1
  =/  c2=json  (try 10 2)
  ?:  (lte (met 3 (jam c2)) 7.200)  c2
  =/  c3=json  (try 5 2)
  ?:  (lte (met 3 (jam c3)) 7.200)  c3
  =/  c4=json  (try 5 1)
  ?:  (lte (met 3 (jam c4)) 7.200)  c4
  (try 0 1)
::  ==  automated billing: threshold auto top-up and scheduled
::      replenishment rules with safety caps and deterministic idempotency
::
++  max-auto-monthly-micro  5.000.000.000      ::  $5,000.00 rolling 30d ceiling
++  max-auto-monthly-count  100                ::  at most 100 auto charges per 30d
++  min-auto-cooldown-min   15                 ::  minimum 15m cooldown between auto top-ups
++  max-auto-cooldown-min   10.080             ::  maximum 7d cooldown
++  min-replenish-days      1
++  max-replenish-days      365
++  max-auto-failures       10
++  max-auto-history        100
++  auto-view-max-age       ~m20               ::  never auto-charge on a view older than 20m
::  +$  auto-topup-rule: threshold-based automatic credit top-up.
::
+$  auto-topup-rule
  $:  enabled=?
      threshold-micro=@ud
      amount-micro=@ud
      cooldown-minutes=@ud
  ==
::  +$  replenish-rule: scheduled subscription / periodic replenishment.
::  %fixed adds amount-micro each period; %top-to tops balance up to
::  amount-micro (clamped by single-charge cap and skipped when within
::  $1.00 of target). pause-when-subscribed avoids double billing when
::  an active vendor Stripe subscription is already running.
::
+$  replenish-rule
  $:  enabled=?
      mode=?(%fixed %top-to)
      interval=?(%weekly %monthly %custom)
      interval-days=@ud
      amount-micro=@ud
      pause-when-subscribed=?
  ==
::  +$  auto-billing-caps: owner-configurable safety caps bounded by
::  hard system ceilings.
::
+$  auto-billing-caps
  $:  max-single-micro=@ud
      max-daily-micro=@ud
      max-daily-count=@ud
      max-monthly-micro=@ud
      max-monthly-count=@ud
      max-consecutive-failures=@ud
  ==
+$  auto-billing-config
  $:  topup=auto-topup-rule
      replenish=replenish-rule
      caps=auto-billing-caps
  ==
++  default-auto-billing-config
  ^-  auto-billing-config
  :*  [| 2.000.000 10.000.000 60]
      [| %fixed %monthly 30 20.000.000 &]
      [50.000.000 100.000.000 3 500.000.000 20 3]
  ==
+$  auto-charge-status
  ?(%paid %pending %action %refused %ambiguous)
+$  auto-charge-kind
  ?(%auto-topup %replenish)
+$  auto-charge-entry
  $:  at=@da
      kind=auto-charge-kind
      amount=@ud
      idem=@t
      status=auto-charge-status
      charge-id=@t
      note=@t
      vendor=@t
  ==
+$  auto-billing-state
  $:  paused=?
      pause-reason=@t
      consecutive-failures=@ud
      refusal-seq=@ud
      last-topup-at=(unit @da)
      last-replenish-at=(unit @da)
      next-replenish-at=(unit @da)
      pending-idem=@t
      pending-kind=?(%none %auto-topup %replenish)
      pending-amount=@ud
      pending-at=(unit @da)
      pending-vendor=@t
      retry-idem=@t
      retry-kind=?(%none %auto-topup %replenish)
      retry-amount=@ud
      retry-vendor=@t
      action-url=@t
      last-checked-at=(unit @da)
      last-outcome=@t
      history=(list auto-charge-entry)
  ==
++  empty-auto-billing-state
  ^-  auto-billing-state
  [| '' 0 0 ~ ~ ~ '' %none 0 ~ '' '' %none 0 '' '' ~ '' ~]
+$  auto-decision
  $%  [%none reason=@t]
      [%stale-pending reason=@t]
      [%skip-replenish reason=@t next-at=@da]
      [%charge kind=auto-charge-kind amount=@ud idem=@t reason=@t]
  ==
::  +de-auto-billing-config: validate and parse an automated billing
::  configuration document. Missing sections inherit from .base so
::  partial updates preserve sibling rules.
::
++  de-auto-billing-config
  |=  [jon=json base=auto-billing-config]
  ^-  (each auto-billing-config @t)
  ?.  ?=([%o *] jon)  [%| 'a JSON object is required']
  =/  tj=json  (gj jon 'auto_topup')
  ?:  &(!?=(~ tj) !?=([%o *] tj))  [%| 'auto_topup: a JSON object is required']
  =/  rj=json  (gj jon 'replenish')
  ?:  &(!?=(~ rj) !?=([%o *] rj))  [%| 'replenish: a JSON object is required']
  =/  cj=json  (gj jon 'caps')
  ?:  &(!?=(~ cj) !?=([%o *] cj))  [%| 'caps: a JSON object is required']
  ::  validate whole numbers across all three sections
  ?.  (wholes tj ~['threshold_micro' 'amount_micro' 'cooldown_minutes'])
    [%| 'auto_topup: threshold_micro, amount_micro and cooldown_minutes must be whole numbers']
  ?.  (wholes rj ~['interval_days' 'amount_micro'])
    [%| 'replenish: interval_days and amount_micro must be whole numbers']
  ?.  (wholes cj ~['max_single_micro' 'max_daily_micro' 'max_daily_count' 'max_monthly_micro' 'max_monthly_count' 'max_consecutive_failures'])
    [%| 'caps: all limits must be whole numbers']
  ::  caps
  =/  msing=@ud
    ?:((has-key cj 'max_single_micro') (gn cj 'max_single_micro') max-single-micro.caps.base)
  ?:  |((lth msing min-stored-card-micro) (gth msing max-topup-micro))
    [%| 'caps.max_single_micro: between $1.00 and $500.00']
  ?.  =(0 (mod msing 10.000))
    [%| 'caps.max_single_micro: whole cents required']
  =/  mday=@ud
    ?:((has-key cj 'max_daily_micro') (gn cj 'max_daily_micro') max-daily-micro.caps.base)
  ?:  |((lth mday min-stored-card-micro) (gth mday max-topup-daily-micro))
    [%| 'caps.max_daily_micro: between $1.00 and $1,000.00']
  ?.  =(0 (mod mday 10.000))
    [%| 'caps.max_daily_micro: whole cents required']
  ?:  (lth mday msing)
    [%| 'caps.max_daily_micro: must be at least max_single_micro']
  =/  mdcnt=@ud
    ?:((has-key cj 'max_daily_count') (gn cj 'max_daily_count') max-daily-count.caps.base)
  ?:  |((lth mdcnt 1) (gth mdcnt max-topup-daily-count))
    [%| 'caps.max_daily_count: between 1 and 10']
  =/  mmon=@ud
    ?:((has-key cj 'max_monthly_micro') (gn cj 'max_monthly_micro') max-monthly-micro.caps.base)
  ?:  |((lth mmon min-stored-card-micro) (gth mmon max-auto-monthly-micro))
    [%| 'caps.max_monthly_micro: between $1.00 and $5,000.00']
  ?.  =(0 (mod mmon 10.000))
    [%| 'caps.max_monthly_micro: whole cents required']
  ?:  (lth mmon mday)
    [%| 'caps.max_monthly_micro: must be at least max_daily_micro']
  =/  mmcnt=@ud
    ?:((has-key cj 'max_monthly_count') (gn cj 'max_monthly_count') max-monthly-count.caps.base)
  ?:  |((lth mmcnt 1) (gth mmcnt max-auto-monthly-count))
    [%| 'caps.max_monthly_count: between 1 and 100']
  ?:  (lth mmcnt mdcnt)
    [%| 'caps.max_monthly_count: must be at least max_daily_count']
  =/  mfail=@ud
    ?:((has-key cj 'max_consecutive_failures') (gn cj 'max_consecutive_failures') max-consecutive-failures.caps.base)
  ?:  |((lth mfail 1) (gth mfail max-auto-failures))
    [%| 'caps.max_consecutive_failures: between 1 and 10']
  =/  caps=auto-billing-caps  [msing mday mdcnt mmon mmcnt mfail]
  ::  auto top-up rule
  =/  t-en=?
    ?:((has-key tj 'enabled') (gb tj 'enabled') enabled.topup.base)
  =/  t-thr=@ud
    ?:((has-key tj 'threshold_micro') (gn tj 'threshold_micro') threshold-micro.topup.base)
  ?:  (gth t-thr max-topup-micro)
    [%| 'auto_topup.threshold_micro: at most $500.00']
  ?.  =(0 (mod t-thr 10.000))
    [%| 'auto_topup.threshold_micro: whole cents required']
  =/  t-amt=@ud
    ?:((has-key tj 'amount_micro') (gn tj 'amount_micro') amount-micro.topup.base)
  ?:  |((lth t-amt min-stored-card-micro) (gth t-amt max-topup-micro))
    [%| 'auto_topup.amount_micro: between $1.00 and $500.00']
  ?.  =(0 (mod t-amt 10.000))
    [%| 'auto_topup.amount_micro: whole cents required']
  ?:  &(t-en (gth t-amt max-single-micro.caps))
    [%| 'auto_topup.amount_micro: exceeds caps.max_single_micro']
  =/  t-cd=@ud
    ?:((has-key tj 'cooldown_minutes') (gn tj 'cooldown_minutes') cooldown-minutes.topup.base)
  ?:  |((lth t-cd min-auto-cooldown-min) (gth t-cd max-auto-cooldown-min))
    [%| 'auto_topup.cooldown_minutes: between 15 and 10080 minutes']
  =/  topup=auto-topup-rule  [t-en t-thr t-amt t-cd]
  ::  replenishment rule
  =/  r-en=?
    ?:((has-key rj 'enabled') (gb rj 'enabled') enabled.replenish.base)
  =/  r-mode-raw=@t  (gs rj 'mode')
  =/  r-mode=(unit ?(%fixed %top-to))
    ?:  =('' r-mode-raw)      `mode.replenish.base
    ?:  =('fixed' r-mode-raw)  `%fixed
    ?:  =('top_to' r-mode-raw)  `%top-to
    ?:  =('top-to' r-mode-raw)  `%top-to
    ~
  ?~  r-mode  [%| 'replenish.mode: fixed or top_to']
  =/  r-int-raw=@t  (gs rj 'interval')
  =/  r-int=(unit ?(%weekly %monthly %custom))
    ?:  =('' r-int-raw)          `interval.replenish.base
    ?:  =('weekly' r-int-raw)    `%weekly
    ?:  =('monthly' r-int-raw)   `%monthly
    ?:  =('custom' r-int-raw)    `%custom
    ~
  ?~  r-int  [%| 'replenish.interval: weekly, monthly or custom']
  =/  r-days=@ud
    ?-  u.r-int
      %weekly   7
      %monthly  30
      %custom
        ?:  (has-key rj 'interval_days')  (gn rj 'interval_days')
        interval-days.replenish.base
    ==
  ?:  |((lth r-days min-replenish-days) (gth r-days max-replenish-days))
    [%| 'replenish.interval_days: between 1 and 365 days']
  =/  r-amt=@ud
    ?:((has-key rj 'amount_micro') (gn rj 'amount_micro') amount-micro.replenish.base)
  ?:  |((lth r-amt min-stored-card-micro) (gth r-amt max-topup-micro))
    [%| 'replenish.amount_micro: between $1.00 and $500.00']
  ?.  =(0 (mod r-amt 10.000))
    [%| 'replenish.amount_micro: whole cents required']
  ?:  &(r-en ?=(%fixed u.r-mode) (gth r-amt max-single-micro.caps))
    [%| 'replenish.amount_micro: exceeds caps.max_single_micro']
  =/  r-pws=?
    ?:  (has-key rj 'pause_when_subscribed')  (gb rj 'pause_when_subscribed')
    pause-when-subscribed.replenish.base
  =/  repl=replenish-rule  [r-en u.r-mode u.r-int r-days r-amt r-pws]
  [%& [topup repl caps]]
++  de-auto-billing-config-stored
  |=  jon=json
  ^-  auto-billing-config
  =/  got  (de-auto-billing-config jon default-auto-billing-config)
  ?:(?=(%| -.got) default-auto-billing-config p.got)
++  en-auto-billing-config
  |=  c=auto-billing-config
  ^-  json
  %-  pairs:enjs:format
  :~  :-  'auto_topup'
      %-  pairs:enjs:format
      :~  ['enabled' b+enabled.topup.c]
          ['threshold_micro' (en-num threshold-micro.topup.c)]
          ['amount_micro' (en-num amount-micro.topup.c)]
          ['cooldown_minutes' (en-num cooldown-minutes.topup.c)]
      ==
      :-  'replenish'
      %-  pairs:enjs:format
      :~  ['enabled' b+enabled.replenish.c]
          ['mode' s+?:(?=(%top-to mode.replenish.c) 'top_to' 'fixed')]
          ['interval' s+`@t`interval.replenish.c]
          ['interval_days' (en-num interval-days.replenish.c)]
          ['amount_micro' (en-num amount-micro.replenish.c)]
          ['pause_when_subscribed' b+pause-when-subscribed.replenish.c]
      ==
      :-  'caps'
      %-  pairs:enjs:format
      :~  ['max_single_micro' (en-num max-single-micro.caps.c)]
          ['max_daily_micro' (en-num max-daily-micro.caps.c)]
          ['max_daily_count' (en-num max-daily-count.caps.c)]
          ['max_monthly_micro' (en-num max-monthly-micro.caps.c)]
          ['max_monthly_count' (en-num max-monthly-count.caps.c)]
          ['max_consecutive_failures' (en-num max-consecutive-failures.caps.c)]
      ==
  ==
++  de-auto-charge-entry
  |=  jon=json
  ^-  (unit auto-charge-entry)
  ?.  ?=([%o *] jon)  ~
  =/  at=(unit @da)  (gt jon 'at')
  ?~  at  ~
  =/  kr=@t  (gs jon 'kind')
  =/  kind=(unit auto-charge-kind)
    ?:  =('auto-topup' kr)  `%auto-topup
    ?:  =('replenish' kr)   `%replenish
    ~
  ?~  kind  ~
  =/  sr=@t  (gs jon 'status')
  =/  st=(unit auto-charge-status)
    ?:  =('paid' sr)       `%paid
    ?:  =('pending' sr)    `%pending
    ?:  =('action' sr)     `%action
    ?:  =('refused' sr)    `%refused
    ?:  =('ambiguous' sr)  `%ambiguous
    ~
  ?~  st  ~
  `[u.at u.kind (gn jon 'amount') (gs jon 'idem') u.st (gs jon 'charge_id') (gs jon 'note') (gs jon 'vendor')]
++  en-auto-charge-entry
  |=  e=auto-charge-entry
  ^-  json
  %-  pairs:enjs:format
  :~  ['at' (en-time at.e)]
      ['kind' s+`@t`kind.e]
      ['amount' (en-num amount.e)]
      ['idem' s+idem.e]
      ['status' s+`@t`status.e]
      ['charge_id' s+charge-id.e]
      ['note' s+note.e]
      ['vendor' s+vendor.e]
  ==
++  de-auto-billing-state
  |=  jon=json
  ^-  auto-billing-state
  ?~  jon  empty-auto-billing-state
  ?.  ?=([%o *] jon)
    =/  e=auto-billing-state  empty-auto-billing-state
    e(paused &, pause-reason 'automated billing state unreadable; verify and resume')
  =/  pkr=@t  (gs jon 'pending_kind')
  =/  pk=?(%none %auto-topup %replenish)
    ?:  =('auto-topup' pkr)  %auto-topup
    ?:  =('replenish' pkr)   %replenish
    %none
  =/  rkr=@t  (gs jon 'retry_kind')
  =/  rk=?(%none %auto-topup %replenish)
    ?:  =('auto-topup' rkr)  %auto-topup
    ?:  =('replenish' rkr)   %replenish
    %none
  =/  hist=(list auto-charge-entry)
    (murn (ga jon 'history') de-auto-charge-entry)
  :*  (gb jon 'paused')
      (clip-cord (gs jon 'pause_reason') max-url)
      (gn jon 'consecutive_failures')
      (gn jon 'refusal_seq')
      (gt jon 'last_topup_at')
      (gt jon 'last_replenish_at')
      (gt jon 'next_replenish_at')
      (clip-cord (gs jon 'pending_idem') max-id)
      pk
      (gn jon 'pending_amount')
      (gt jon 'pending_at')
      (clip-cord (gs jon 'pending_vendor') max-id)
      (clip-cord (gs jon 'retry_idem') max-id)
      rk
      (gn jon 'retry_amount')
      (clip-cord (gs jon 'retry_vendor') max-id)
      =/(au=@t (gs jon 'action_url') ?:((safe-https-url au max-pay-url) au ''))
      (gt jon 'last_checked_at')
      (clip-cord (gs jon 'last_outcome') max-url)
      (scag max-auto-history hist)
  ==
++  en-auto-billing-state
  |=  s=auto-billing-state
  ^-  json
  %-  pairs:enjs:format
  :~  ['paused' b+paused.s]
      ['pause_reason' s+pause-reason.s]
      ['consecutive_failures' (en-num consecutive-failures.s)]
      ['refusal_seq' (en-num refusal-seq.s)]
      ['last_topup_at' (en-maybe-time last-topup-at.s)]
      ['last_replenish_at' (en-maybe-time last-replenish-at.s)]
      ['next_replenish_at' (en-maybe-time next-replenish-at.s)]
      ['pending_idem' s+pending-idem.s]
      ['pending_kind' s+`@t`pending-kind.s]
      ['pending_amount' (en-num pending-amount.s)]
      ['pending_at' (en-maybe-time pending-at.s)]
      ['pending_vendor' s+pending-vendor.s]
      ['retry_idem' s+retry-idem.s]
      ['retry_kind' s+`@t`retry-kind.s]
      ['retry_amount' (en-num retry-amount.s)]
      ['retry_vendor' s+retry-vendor.s]
      ['action_url' s+action-url.s]
      ['last_checked_at' (en-maybe-time last-checked-at.s)]
      ['last_outcome' s+last-outcome.s]
      ['history' a+(turn history.s en-auto-charge-entry)]
  ==
++  en-auto-billing-summary
  |=  [c=auto-billing-config s=auto-billing-state]
  ^-  json
  %-  pairs:enjs:format
  :~  ['auto_topup_enabled' b+enabled.topup.c]
      ['replenish_enabled' b+enabled.replenish.c]
      ['paused' b+paused.s]
      ['pause_reason' s+pause-reason.s]
      ['next_replenish_at' (en-maybe-time next-replenish-at.s)]
      ['pending' b+!=('' pending-idem.s)]
  ==
++  en-auto-decision
  |=  d=auto-decision
  ^-  json
  ?-    -.d
      %none
    (pairs:enjs:format ~[['action' s+'none'] ['reason' s+reason.d]])
      %stale-pending
    (pairs:enjs:format ~[['action' s+'stale-pending'] ['reason' s+reason.d]])
      %skip-replenish
    %-  pairs:enjs:format
    :~  ['action' s+'skip-replenish']
        ['reason' s+reason.d]
        ['next_at' (en-time next-at.d)]
    ==
      %charge
    %-  pairs:enjs:format
    :~  ['action' s+'charge']
        ['kind' s+`@t`kind.d]
        ['amount' (en-num amount.d)]
        ['idem' s+idem.d]
        ['reason' s+reason.d]
    ==
  ==
++  en-auto-stored-card-req
  |=  [ship=@p vendor=@t kind=auto-charge-kind amount=@ud idem=@t]
  ^-  json
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p ship)]
      ['vendor' s+vendor]
      ['amount_micro' (en-num amount)]
      ['amount_cents' (en-num (div amount 10.000))]
      ['currency' s+'usd']
      ['plan' s+'']
      ['idempotency_key' s+idem]
      ['trigger' s+`@t`kind]
  ==
::  +prune-auto-history: keep rolling 30-day history capped at 100 rows.
::
++  prune-auto-history
  |=  [rows=(list auto-charge-entry) now=@da]
  ^-  (list auto-charge-entry)
  =/  cutoff=@da  ?:((lth now ~d30) *@da (sub now ~d30))
  %+  scag  max-auto-history
  (skim rows |=(e=auto-charge-entry (gte at.e cutoff)))
::  +auto-window-totals: compute rolling 24h and 30d charge counts and
::  spend (counting paid, pending, action, and ambiguous charges, never
::  definitely-refused charges), plus the newest refused timestamp.
::
++  auto-window-totals
  |=  [rows=(list auto-charge-entry) now=@da]
  ^-  [day-cnt=@ud day-spent=@ud mon-cnt=@ud mon-spent=@ud last-refused=(unit @da)]
  =/  cut1=@da   ?:((lth now ~d1) *@da (sub now ~d1))
  =/  cut30=@da  ?:((lth now ~d30) *@da (sub now ~d30))
  %+  roll  rows
  |=  $:  e=auto-charge-entry
          acc=[dc=@ud ds=@ud mc=@ud ms=@ud lr=(unit @da)]
      ==
  ?:  ?=(%refused status.e)
    =/  nlr=(unit @da)
      ?~  lr.acc  `at.e
      ?:((gth at.e u.lr.acc) `at.e lr.acc)
    acc(lr nlr)
  =/  in30=?  (gte at.e cut30)
  =/  in1=?   (gte at.e cut1)
  :*  ?:(in1 +(dc.acc) dc.acc)
      ?:(in1 (add ds.acc amount.e) ds.acc)
      ?:(in30 +(mc.acc) mc.acc)
      ?:(in30 (add ms.acc amount.e) ms.acc)
      lr.acc
  ==
::  +auto-idem-key: deterministic idempotency key for an automated
::  charge, strictly id-ok (letters, digits, _ and -, <= 64 bytes).
::  Uses slot, attempt discriminator (for retry after definite decline),
::  mug of vendor, and amount cents so retries of one attempt reuse the
::  exact key while post-decline retries do not replay a cached decline.
::
++  auto-idem-key
  |=  [kind=auto-charge-kind slot=@ud attempt=@ud vendor=@t amount=@ud]
  ^-  @t
  =/  vh=@ud  (mug vendor)
  =/  cents=@ud  (div amount 10.000)
  =/  pre=tape  ?:(?=(%replenish kind) "autorep_" "autotop_")
  %-  crip
  ;:  weld
    pre
    (a-co:co slot)
    "_"
    (a-co:co attempt)
    "_"
    (a-co:co (mod vh 1.000.000))
    "_"
    (a-co:co cents)
  ==
::  +last-charge-attempt-at: newest timestamp of any automated charge
::  that may have moved money (last-topup-at, last-replenish-at,
::  pending-at, or non-refused history entry), used to require a fresh
::  vendor balance read before charging again.
::
++  last-charge-attempt-at
  |=  st=auto-billing-state
  ^-  (unit @da)
  =/  pick
    |=  [a=(unit @da) b=(unit @da)]
    ^-  (unit @da)
    ?~  a  b
    ?~  b  a
    ?:((gth u.a u.b) a b)
  =/  best=(unit @da)
    (pick last-topup-at.st (pick last-replenish-at.st pending-at.st))
  %+  roll  history.st
  |=  [e=auto-charge-entry acc=_best]
  ?:  ?=(%refused status.e)  acc
  (pick acc `at.e)
::  +check-auto-caps: enforce owner caps and hard system ceilings on a
::  candidate automated charge amount.
::
++  check-auto-caps
  |=  $:  caps=auto-billing-caps
          amount=@ud
          day-cnt=@ud
          day-spent=@ud
          mon-cnt=@ud
          mon-spent=@ud
      ==
  ^-  (each ~ @t)
  =/  sing-cap=@ud  (min max-single-micro.caps max-topup-micro)
  =/  day-cap=@ud   (min max-daily-micro.caps max-topup-daily-micro)
  =/  dcnt-cap=@ud  (min max-daily-count.caps max-topup-daily-count)
  =/  mon-cap=@ud   (min max-monthly-micro.caps max-auto-monthly-micro)
  =/  mcnt-cap=@ud  (min max-monthly-count.caps max-auto-monthly-count)
  ?:  (lth amount min-stored-card-micro)
    [%| 'charge amount below $1.00 minimum']
  ?:  (gth amount sing-cap)
    [%| 'single automated charge cap exceeded']
  ?:  (gte day-cnt dcnt-cap)
    [%| 'daily automated charge count cap reached']
  ?:  (gth (add day-spent amount) day-cap)
    [%| 'daily automated spend cap exceeded']
  ?:  (gte mon-cnt mcnt-cap)
    [%| '30-day automated charge count cap reached']
  ?:  (gth (add mon-spent amount) mon-cap)
    [%| '30-day automated spend cap exceeded']
  [%& ~]
::  +eval-auto-billing: pure rule evaluator for automated top-ups and
::  scheduled replenishment. Never recommends a charge on unfetched,
::  stale, closed, free, unlinked, paused, pending, or wrong-vendor
::  state.
::
++  eval-auto-billing
  |=  $:  cfg=auto-billing-config
          st=auto-billing-state
          vendor=@t
          free=?
          view=json
          hb=host-billing
          allow-loop=?
          now=@da
      ==
  ^-  auto-decision
  ?:  &(!enabled.topup.cfg !enabled.replenish.cfg)
    [%none 'automated billing is disabled']
  ?:  paused.st
    [%none ?:(=('' pause-reason.st) 'automated billing is paused' pause-reason.st)]
  ?:  !=('' pending-idem.st)
    ?:  &(?=(^ pending-at.st) (gth now (add u.pending-at.st ~m5)))
      [%stale-pending 'previous automated charge did not finish; verify your balance and resume']
    [%none 'pending automated charge awaits confirmation']
  ?:  =('' vendor)
    [%none 'vendor: not set']
  ?:  free
    [%none 'account is free']
  ?.  (host-billing-linked hb)
    [%none 'stored card billing is not linked']
  ?.  (safe-billing-url-mode url.hb max-url allow-loop)
    [%none 'host billing URL must use https:// in live mode']
  =/  fetched=(unit @da)  (gt view 'fetched')
  ?~  fetched
    [%none 'waiting for first balance read from vendor']
  =/  vv=@t  (gs view 'vendor')
  ?:  &(!=('' vv) !=(vv vendor))
    [%none 'cached view belongs to another vendor']
  ?:  (gb view 'closed')
    [%none 'account is closed']
  ?:  &((gth now u.fetched) (gth (sub now u.fetched) auto-view-max-age))
    [%none 'cached balance is stale; waiting for fresh vendor read']
  =/  last-chg=(unit @da)  (last-charge-attempt-at st)
  ?:  &(?=(^ last-chg) (lte u.fetched u.last-chg))
    [%none 'waiting for a balance read after the last charge']
  =/  tot  (auto-window-totals history.st now)
  ::  enforce failure retry backoff (at least max(cooldown, 60m))
  =/  backoff=@dr  (mul ~m1 (max 60 cooldown-minutes.topup.cfg))
  ?:  &(?=(^ last-refused.tot) (lth now (add u.last-refused.tot backoff)))
    [%none 'waiting for failure retry backoff']
  =/  bal=@sd  (gsd view 'balance')
  ::  1. Evaluate scheduled replenishment rule first. If replenishment is
  ::  blocked by caps, record the reason and fall through so a smaller
  ::  threshold top-up is not starved.
  =/  rep-res=[dec=(unit auto-decision) blocked=(unit @t)]
    ?.  enabled.replenish.cfg  [~ ~]
    =/  sub-active=?  (gb (gj view 'subscription') 'active')
    ?:  &(pause-when-subscribed.replenish.cfg sub-active)  [~ ~]
    =/  span=@dr  (mul ~d1 interval-days.replenish.cfg)
    =/  due=(unit @da)
      ?^  next-replenish-at.st  next-replenish-at.st
      ?^  last-replenish-at.st  `(add u.last-replenish-at.st span)
      `now
    ?~  due  [~ ~]
    ?:  (lth now u.due)  [~ ~]
    ::  compute candidate amount for %fixed vs %top-to
    =/  cand=(each @ud @t)
      ?:  ?=(%fixed mode.replenish.cfg)
        [%& amount-micro.replenish.cfg]
      =/  target=@ud  amount-micro.replenish.cfg
      ?:  &((syn:si bal) (gte (abs:si bal) target))
        [%| 'balance already at or above replenishment target']
      =/  deficit=@ud
        ?:  (syn:si bal)  (sub target (abs:si bal))
        (add target (abs:si bal))
      ::  round up to whole cents and clamp to single-charge cap
      =/  rounded=@ud  (mul 10.000 (div (add deficit 9.999) 10.000))
      ?:  (lth rounded min-stored-card-micro)
        [%| 'balance within $1.00 of replenishment target']
      =/  sing-cap=@ud  (min max-single-micro.caps.cfg max-topup-micro)
      [%& (min rounded sing-cap)]
    ?:  ?=(%| -.cand)
      [`[%skip-replenish p.cand (add now span)] ~]
    =/  reuse=?
      ?&  !=('' retry-idem.st)
          ?=(%replenish retry-kind.st)
          =(vendor retry-vendor.st)
          (gth retry-amount.st 0)
      ==
    =/  use-amt=@ud  ?:(reuse retry-amount.st p.cand)
    =/  cap  (check-auto-caps caps.cfg use-amt day-cnt.tot day-spent.tot mon-cnt.tot mon-spent.tot)
    ?:  ?=(%| -.cap)
      [~ `p.cap]
    =/  slot=@ud  (unix-secs u.due)
    =/  idem=@t
      ?:  reuse  retry-idem.st
      (auto-idem-key %replenish slot refusal-seq.st vendor use-amt)
    [`[%charge %replenish use-amt idem 'scheduled replenishment due'] ~]
  ?^  dec.rep-res  u.dec.rep-res
  ::  2. Evaluate threshold-based automatic credit top-up
  ?.  enabled.topup.cfg
    ?^  blocked.rep-res  [%none u.blocked.rep-res]
    =/  sub-active=?  (gb (gj view 'subscription') 'active')
    ?:  &(enabled.replenish.cfg pause-when-subscribed.replenish.cfg sub-active)
      [%none 'replenishment paused while vendor subscription is active']
    [%none 'next replenishment not due yet']
  =/  thr=@ud  threshold-micro.topup.cfg
  =/  below=?
    ?:  (gth thr 0)  |(!(syn:si bal) (lth (abs:si bal) thr))
    |(!(syn:si bal) =(--0 bal))
  ?.  below
    ?^  blocked.rep-res  [%none u.blocked.rep-res]
    [%none 'balance above auto top-up threshold']
  =/  cd=@dr  (mul ~m1 cooldown-minutes.topup.cfg)
  ?:  &(?=(^ last-topup-at.st) (lth now (add u.last-topup-at.st cd)))
    ?^  blocked.rep-res  [%none u.blocked.rep-res]
    [%none 'auto top-up cooldown active']
  =/  reuse=?
    ?&  !=('' retry-idem.st)
        ?=(%auto-topup retry-kind.st)
        =(vendor retry-vendor.st)
        (gth retry-amount.st 0)
    ==
  =/  amt=@ud  ?:(reuse retry-amount.st amount-micro.topup.cfg)
  =/  cap  (check-auto-caps caps.cfg amt day-cnt.tot day-spent.tot mon-cnt.tot mon-spent.tot)
  ?:  ?=(%| -.cap)
    [%none p.cap]
  =/  bucket=@ud  (div (unix-secs now) (mul 60 cooldown-minutes.topup.cfg))
  =/  idem=@t
    ?:  reuse  retry-idem.st
    (auto-idem-key %auto-topup bucket refusal-seq.st vendor amt)
  [%charge %auto-topup amt idem 'balance below auto top-up threshold']
::  +apply-auto-billing-config: update schedule state when config is
::  saved. Initializes next-replenish-at when replenishment turns on
::  (either immediately if charge-now, else one interval from now) and
::  clears it when turned off.
::
++  apply-auto-billing-config
  |=  $:  old-cfg=auto-billing-config
          new-cfg=auto-billing-config
          st=auto-billing-state
          charge-now=?
          resume=?
          now=@da
      ==
  ^-  auto-billing-state
  =/  s1=auto-billing-state
    ?.  resume  st
    (apply-auto-billing-resume st)
  =/  span=@dr  (mul ~d1 interval-days.replenish.new-cfg)
  =/  next=(unit @da)
    ?.  enabled.replenish.new-cfg  ~
    ?:  charge-now  `now
    ?:  |(!enabled.replenish.old-cfg ?=(~ next-replenish-at.s1))
      `(add now span)
    ?.  =(interval-days.replenish.old-cfg interval-days.replenish.new-cfg)
      `(add now span)
    next-replenish-at.s1
  s1(next-replenish-at next)
++  apply-auto-billing-begin
  |=  [st=auto-billing-state kind=auto-charge-kind amount=@ud idem=@t vendor=@t now=@da]
  ^-  auto-billing-state
  :*  paused.st
      pause-reason.st
      consecutive-failures.st
      refusal-seq.st
      ?:(?=(%auto-topup kind) `now last-topup-at.st)
      ?:(?=(%replenish kind) `now last-replenish-at.st)
      next-replenish-at.st
      idem
      kind
      amount
      `now
      vendor
      retry-idem.st
      retry-kind.st
      retry-amount.st
      retry-vendor.st
      action-url.st
      `now
      'charging'
      history.st
  ==
++  apply-auto-billing-skip
  |=  [st=auto-billing-state reason=@t next-at=@da now=@da]
  ^-  auto-billing-state
  :*  paused.st
      pause-reason.st
      consecutive-failures.st
      refusal-seq.st
      last-topup-at.st
      last-replenish-at.st
      `next-at
      pending-idem.st
      pending-kind.st
      pending-amount.st
      pending-at.st
      pending-vendor.st
      retry-idem.st
      retry-kind.st
      retry-amount.st
      retry-vendor.st
      action-url.st
      `now
      (clip-cord reason max-url)
      history.st
  ==
++  apply-auto-billing-pause
  |=  [st=auto-billing-state reason=@t]
  ^-  auto-billing-state
  :*  &
      (clip-cord reason max-url)
      consecutive-failures.st
      refusal-seq.st
      last-topup-at.st
      last-replenish-at.st
      next-replenish-at.st
      pending-idem.st
      pending-kind.st
      pending-amount.st
      pending-at.st
      pending-vendor.st
      retry-idem.st
      retry-kind.st
      retry-amount.st
      retry-vendor.st
      action-url.st
      last-checked-at.st
      last-outcome.st
      history.st
  ==
++  apply-auto-billing-resume
  |=  st=auto-billing-state
  ^-  auto-billing-state
  =/  keep-retry=?  !=('' pending-idem.st)
  :*  |
      ''
      0
      refusal-seq.st
      last-topup-at.st
      last-replenish-at.st
      next-replenish-at.st
      ''
      %none
      0
      ~
      ''
      ?:(keep-retry pending-idem.st retry-idem.st)
      ?:(keep-retry pending-kind.st retry-kind.st)
      ?:(keep-retry pending-amount.st retry-amount.st)
      ?:(keep-retry pending-vendor.st retry-vendor.st)
      ''
      last-checked-at.st
      last-outcome.st
      history.st
  ==
::  +apply-auto-billing-result: record the outcome of an automated
::  stored-card charge, update schedule/cooldown timestamps without
::  catch-up bursts, and trip the circuit breaker on permanent,
::  ambiguous, action-required, or repeated failures.
::
++  apply-auto-billing-result
  |=  $:  cfg=auto-billing-config
          st=auto-billing-state
          kind=auto-charge-kind
          amount=@ud
          idem=@t
          vendor=@t
          out=stored-card-outcome
          now=@da
      ==
  ^-  auto-billing-state
  =/  span=@dr  (mul ~d1 interval-days.replenish.cfg)
  ?-    -.out
      %paid
    =/  entry=auto-charge-entry
      [now kind amount idem %paid charge-id.out (format-usd (sun:si credited.out) |) vendor]
    =/  hist=(list auto-charge-entry)  (prune-auto-history [entry history.st] now)
    :*  paused.st
        pause-reason.st
        0
        refusal-seq.st
        ?:(?=(%auto-topup kind) `now last-topup-at.st)
        ?:(?=(%replenish kind) `now last-replenish-at.st)
        ?:(?=(%replenish kind) `(add now span) next-replenish-at.st)
        ''
        %none
        0
        ~
        ''
        ''
        %none
        0
        ''
        ''
        `now
        (clip-cord (rap 3 'paid ' (format-usd (sun:si credited.out) |) ~) max-url)
        hist
    ==
      %pending
    =/  entry=auto-charge-entry
      [now kind amount idem %pending '' (clip-cord msg.out max-url) vendor]
    =/  hist=(list auto-charge-entry)  (prune-auto-history [entry history.st] now)
    :*  &
        'last automated charge is still pending; verify your balance and resume'
        consecutive-failures.st
        refusal-seq.st
        ?:(?=(%auto-topup kind) `now last-topup-at.st)
        ?:(?=(%replenish kind) `now last-replenish-at.st)
        next-replenish-at.st
        idem
        kind
        amount
        `now
        vendor
        ''
        %none
        0
        ''
        action-url.st
        `now
        'pending'
        hist
    ==
      %action
    =/  entry=auto-charge-entry
      [now kind amount idem %action '' (clip-cord msg.out max-url) vendor]
    =/  hist=(list auto-charge-entry)  (prune-auto-history [entry history.st] now)
    :*  &
        'card requires 3DS confirmation; complete authentication and resume'
        consecutive-failures.st
        refusal-seq.st
        ?:(?=(%auto-topup kind) `now last-topup-at.st)
        ?:(?=(%replenish kind) `now last-replenish-at.st)
        next-replenish-at.st
        idem
        kind
        amount
        `now
        vendor
        ''
        %none
        0
        ''
        ?:((safe-https-url url.out max-pay-url) url.out '')
        `now
        'requires_action'
        hist
    ==
      %fallback
    =/  entry=auto-charge-entry
      [now kind amount idem %refused '' (clip-cord msg.out max-url) vendor]
    =/  hist=(list auto-charge-entry)  (prune-auto-history [entry history.st] now)
    :*  &
        (clip-cord ?:(=('' msg.out) 'no saved card on file' msg.out) max-url)
        +(consecutive-failures.st)
        +(refusal-seq.st)
        last-topup-at.st
        last-replenish-at.st
        next-replenish-at.st
        ''
        %none
        0
        ~
        ''
        ''
        %none
        0
        ''
        action-url.st
        `now
        (clip-cord msg.out max-url)
        hist
    ==
      %refused
    ?:  ambiguous.out
      =/  entry=auto-charge-entry
        [now kind amount idem %ambiguous '' (clip-cord msg.out max-url) vendor]
      =/  hist=(list auto-charge-entry)  (prune-auto-history [entry history.st] now)
      :*  &
          'last automated charge had an ambiguous outcome; verify your balance before resuming'
          consecutive-failures.st
          refusal-seq.st
          ?:(?=(%auto-topup kind) `now last-topup-at.st)
          ?:(?=(%replenish kind) `now last-replenish-at.st)
          next-replenish-at.st
          idem
          kind
          amount
          `now
          vendor
          ''
          %none
          0
          ''
          action-url.st
          `now
          (clip-cord msg.out max-url)
          hist
      ==
    =/  entry=auto-charge-entry
      [now kind amount idem %refused '' (clip-cord msg.out max-url) vendor]
    =/  hist=(list auto-charge-entry)  (prune-auto-history [entry history.st] now)
    =/  fails=@ud  +(consecutive-failures.st)
    =/  perm=?
      ?|  =(400 status.out)
          =(401 status.out)
          =(403 status.out)
          =(404 status.out)
          =(409 status.out)
      ==
    =/  trip=?  |(perm (gte fails max-consecutive-failures.caps.cfg))
    :*  ?:(trip & paused.st)
        ?:(trip (clip-cord ?:(=('' msg.out) 'automated billing paused after repeated failures' msg.out) max-url) pause-reason.st)
        fails
        +(refusal-seq.st)
        last-topup-at.st
        last-replenish-at.st
        next-replenish-at.st
        ''
        %none
        0
        ~
        ''
        ''
        %none
        0
        ''
        action-url.st
        `now
        (clip-cord msg.out max-url)
        hist
    ==
  ==
--
