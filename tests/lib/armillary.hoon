::  Unit tests for /lib/armillary: decimals, money, keys and the decoders.
::
::    Every case a client can send, plus the cases only a broken client
::    sends. A decoder never crashes: "answers the field that failed"
::    is the behaviour under test.
::
/+  *test, arm=armillary
|%
++  jo  |=(t=@t ^-(json (need (de:json:html t))))
::  +refused, +taken: a decoder's verdict, so a test may ask it of a
::  call rather than of a face
++  refused  |=(e=(each * @t) ^-(? ?=(%| -.e)))
++  taken    |=(e=(each * @t) ^-(? ?=(%& -.e)))
++  t0  ~2026.9.19..22.05.00
::  ==  time
::
++  test-iso-roundtrip
  =/  s=@t  '2026-09-19T22:05:00Z'
  ;:  weld
    (expect-eq !>(`(unit @da)`[~ t0]) !>((de-iso:arm s)))
    (expect-eq !>(s) !>((en-iso:arm t0)))
    (expect-eq !>(`(unit @da)`~) !>((de-iso:arm '2026-13-01T00:00:00Z')))
  ==
++  test-unix-secs
  ;:  weld
    (expect-eq !>(`@ud`1.789.855.500) !>((unix-secs:arm t0)))
    (expect-eq !>(`@ud`0) !>((unix-secs:arm ~1969.12.31)))
  ==
::  ==  decimals
::
++  test-de-dec
  ;:  weld
    (expect-eq !>(`(unit @ud)`[~ 3.000.000]) !>((de-dec:arm '0.000003' 12)))
    (expect-eq !>(`(unit @ud)`[~ 12.000.000.000.000]) !>((de-dec:arm '12' 12)))
    (expect-eq !>(`(unit @ud)`[~ 0]) !>((de-dec:arm '0' 12)))
    (expect-eq !>(`(unit @ud)`~) !>((de-dec:arm '1.2.3' 12)))
    (expect-eq !>(`(unit @ud)`~) !>((de-dec:arm 'abc' 12)))
    (expect-eq !>(`(unit @ud)`~) !>((de-dec:arm '' 12)))
  ==
++  test-de-dec-truncates
  (expect-eq !>(`(unit @ud)`[~ 0]) !>((de-dec:arm '0.0000000000005' 12)))
++  test-per-million
  ;:  weld
    (expect-eq !>(`(unit @ud)`[~ 3.000.000]) !>((per-million:arm '0.000003')))
    (expect-eq !>(`(unit @ud)`[~ 1.500.000]) !>((per-million:arm '0.0000015')))
    (expect-eq !>(`(unit @ud)`~) !>((per-million:arm '')))
  ==
++  test-en-dec
  ;:  weld
    (expect-eq !>('0.000003') !>((en-dec:arm 3.000.000 12)))
    (expect-eq !>('0.0000015') !>((en-dec:arm 1.500.000 12)))
    (expect-eq !>('0') !>((en-dec:arm 0 12)))
    (expect-eq !>('12') !>((en-dec:arm 12.000.000.000.000 12)))
  ==
::  ==  money
::
++  test-charge
  ;:  weld
    (expect-eq !>(`@ud`3.000) !>((charge:arm 1.000 3.000.000)))
    (expect-eq !>(`@ud`1) !>((charge:arm 1 1)))
    (expect-eq !>(`@ud`98) !>((charge:arm 5 19.500.000)))
    (expect-eq !>(`@ud`39) !>((charge:arm 10 3.900.000)))
    (expect-eq !>(`@ud`0) !>((charge:arm 0 3.900.000)))
  ==
++  test-markup-of
  ;:  weld
    (expect-eq !>(`@ud`1.300) !>((markup-of:arm 1.000 130)))
    (expect-eq !>(`@ud`3.900.000) !>((markup-of:arm 3.000.000 130)))
    (expect-eq !>(`@ud`0) !>((markup-of:arm 0 130)))
  ==
::  ==  the ledger
::
++  r-credit  ^-(row:arm [%credit 100 0 '' 0 0 '' 'owner' 'a' '' t0])
++  r-debit   ^-(row:arm [%debit 30 20 'stub/alpha' 10 5 'proxy' '' 'b' '' t0])
++  r-refund  ^-(row:arm [%refund 90 0 '' 0 0 '' '' 'c' '' t0])
++  test-fold-balance
  ;:  weld
    (expect-eq !>(`@sd`-20) !>((fold-balance:arm ~[r-credit r-debit r-refund])))
    (expect-eq !>(`@sd`--0) !>((fold-balance:arm ~)))
    (expect-eq !>(`@sd`--100) !>((fold-balance:arm ~[r-credit])))
  ==
++  test-en-sd
  ;:  weld
    (expect-eq !>(`json`n+'-20') !>((en-sd:arm -20)))
    (expect-eq !>(`json`n+'1500') !>((en-sd:arm --1.500)))
    (expect-eq !>(`json`n+'0') !>((en-sd:arm --0)))
  ==
++  test-row-name
  (expect-eq !>(`@ta`'1789855500-0') !>((row-name:arm t0 0)))
++  test-read-row
  ;:  weld
    (expect-eq !>(`(unit row:arm)`[~ r-debit]) !>((read-row:arm [%1 r-debit])))
    (expect-eq !>(`(unit row:arm)`~) !>((read-row:arm 0)))
  ==
++  test-de-row
  =/  got  (de-row:arm (en-row:arm r-debit))
  ;:  weld
    (expect !>(?=(%& -.got)))
    (expect-eq !>(`row:arm`r-debit) !>(?:(?=(%& -.got) p.got r-debit)))
  ==
::  ==  keys
::
++  test-parse-bearer
  ;:  weld
    (expect-eq !>(`(unit [@t @t])`[~ 'ab' 'cd']) !>((parse-bearer:arm 'Bearer ab.cd')))
    (expect-eq !>(`(unit [@t @t])`[~ 'ab' 'cd']) !>((parse-bearer:arm 'bearer ab.cd')))
    (expect-eq !>(`(unit [@t @t])`~) !>((parse-bearer:arm 'Bearer abcd')))
    (expect-eq !>(`(unit [@t @t])`~) !>((parse-bearer:arm 'Basic x')))
  ==
++  k1
  ^-  key:arm
  ['abc123' 'test' '0vsalt' (hash-token:arm '0vsalt' 'sekret') t0 ~]
++  test-key-ok
  ;:  weld
    (expect !>((key-ok:arm k1 'sekret')))
    (expect !>(!(key-ok:arm k1 'other')))
  ==
++  test-de-key
  ;:  weld
    (expect-eq !>(`(unit key:arm)`[~ k1]) !>((de-key:arm (en-key-row:arm k1))))
    (expect-eq !>(`(unit key:arm)`~) !>((de-key:arm (jo '{"id":"abc123"}'))))
  ==
++  test-en-key-public
  =/  txt=tape  (trip (en:json:html (en-key-public:arm k1)))
  ;:  weld
    (expect-eq !>(`(unit @ud)`~) !>((find "salt" txt)))
    (expect-eq !>(`(unit @ud)`~) !>((find "hash" txt)))
  ==
::  ==  masking
::
++  test-mask
  ;:  weld
    (expect-eq !>('') !>((mask:arm '')))
    (expect-eq !>(`(unit @ud)`~) !>((find "stub" (trip (mask:arm 'stub-key')))))
    (expect-eq !>(`(unit @ud)`[~ 12]) !>((find "-key" (trip (mask:arm 'stub-key')))))
  ==
::  ==  providers
::
++  test-de-provider-names-kind
  =/  got  (de-provider:arm (jo '{"id":"a","kind":"x"}'))
  ;:  weld
    (expect !>(?=(%| -.got)))
    (expect-eq !>('kind: openai-compatible, openrouter, decisions or reins') !>(?:(?=(%| -.got) p.got '')))
  ==
++  test-de-provider-names-id
  =/  got  (de-provider:arm (jo '{"kind":"openrouter"}'))
  (expect-eq !>('id: 1 to 64 bytes') !>(?:(?=(%| -.got) p.got '')))
++  p-blank
  (jo '{"id":"stub","name":"Stub","kind":"openrouter","base_url":"http://x/v1","api_key":""}')
++  test-de-provider-blank-key
  =/  got  (de-provider:arm p-blank)
  ;:  weld
    (expect !>(?=(%& -.got)))
    (expect-eq !>('') !>(?:(?=(%& -.got) api-key.p.got 'no')))
  ==
++  p-full
  ^-  provider:arm
  ['stub' 'Stub' %openrouter 'http://127.0.0.1:3399/v1' 'stub-key' 'prov-key' '' '' '']
++  test-en-provider-masked
  =/  txt=tape  (trip (en:json:html (en-provider-masked:arm p-full)))
  ;:  weld
    (expect-eq !>(`(unit @ud)`~) !>((find "stub-key" txt)))
    (expect-eq !>(`(unit @ud)`~) !>((find "prov-key" txt)))
    (expect-eq !>(`(unit @ud)`~) !>((find "prov-" txt)))
  ==
::  ==  the catalog
::
++  cat-json
  %-  jo
  '[{"id":"stub/alpha","provider":"stub","in":3900000,"enabled":true},{"id":"stub/beta","provider":"stub","in":1500000,"enabled":false}]'
++  test-de-catalog
  =/  got  (de-catalog:arm cat-json)
  ;:  weld
    (expect !>(?=(%& -.got)))
    (expect-eq !>(`@ud`2) !>(?:(?=(%& -.got) (lent p.got) 0)))
  ==
::  +test-de-catalog-fraction: a price that is not whole microdollars
::  is refused; read as 0 it would sell the model free
::
++  test-de-catalog-fraction
  =/  row  |=(p=@t (de-catalog:arm (jo (rap 3 '[{"id":"a","provider":"stub","in":' p '}]' ~))))
  ;:  weld
    (expect-eq !>('row 0 prices: whole microdollars') !>((why (row '0.5'))))
    (expect-eq !>('row 0 prices: whole microdollars') !>((why (row '1e6'))))
    (expect-eq !>('row 0 prices: whole microdollars') !>((why (row '"5"'))))
    (expect !>((taken (row 'null'))))
    (expect !>((taken (row '1500000'))))
  ==
++  test-wholes
  ;:  weld
    (expect !>((wholes:arm (jo '{"a":1,"b":null}') `(list @t)`~['a' 'b' 'c'])))
    (expect !>(!(wholes:arm (jo '{"a":1,"b":0.5}') `(list @t)`~['a' 'b'])))
    (expect !>(!(wholes:arm (jo '{"a":-1}') `(list @t)`~['a'])))
  ==
++  test-de-catalog-duplicate
  =/  bad  (jo '[{"id":"a","provider":"stub"},{"id":"b","provider":"stub"},{"id":"a","provider":"stub"}]')
  =/  got  (de-catalog:arm bad)
  (expect-eq !>('row 2 id: duplicate') !>(?:(?=(%| -.got) p.got '')))
++  test-de-catalog-bad-row
  =/  bad  (jo '[{"id":"a","provider":"stub"},{"provider":"stub"}]')
  =/  got  (de-catalog:arm bad)
  (expect-eq !>('row 1 id: 1 to 200 bytes') !>(?:(?=(%| -.got) p.got '')))
++  cat-rows
  ^-  (list model-row:arm)
  :~  ['stub/alpha' 'stub' 'stub/alpha' 3.900.000 19.500.000 3.000.000 15.000.000 & ~]
      ['stub/beta' 'stub' 'stub/beta' 1.500.000 6.000.000 0 0 | ~]
  ==
++  test-find-model
  =/  alpha  (find-model:arm cat-rows 'stub/alpha')
  =/  beta   (find-model:arm cat-rows 'stub/beta')
  =/  nope   (find-model:arm cat-rows 'stub/nope')
  ;:  weld
    (expect !>(?=(^ alpha)))
    (expect !>(?=(~ beta)))
    (expect !>(?=(~ nope)))
  ==
++  test-public-catalog
  =/  got=json  (public-catalog:arm cat-rows)
  (expect-eq !>(`@ud`1) !>(?:(?=([%a *] got) (lent p.got) 0)))
++  test-en-models-list
  =/  rows=(list model-row:arm)
    :~  ['a' 'stub' 'a' 3.000.000 1.500.000 0 0 & ~]
    ==
  =/  got=json  (en-models-list:arm rows)
  =/  data=(list json)  (ga:arm got 'data')
  =/  first=json  ?~(data ~ i.data)
  =/  pricing=json  (gj:arm first 'pricing')
  ;:  weld
    (expect-eq !>('0.000003') !>((gs:arm pricing 'prompt')))
    (expect-eq !>('0.0000015') !>((gs:arm pricing 'completion')))
    (expect-eq !>('stub') !>((gs:arm first 'owned_by')))
    (expect-eq !>('list') !>((gs:arm got 'object')))
  ==
::  ==  import
::
++  models-body
  %-  jo
  '{"data":[{"id":"stub/alpha","pricing":{"prompt":"0.000003","completion":"0.000015"}},{"id":"stub/beta","pricing":{"prompt":"0.0000015","completion":"0.000006"}}]}'
++  test-import-rows
  =/  got=(list model-row:arm)  (import-rows:arm 'stub' 130 models-body)
  =/  want=(list model-row:arm)
    :~  ['stub/alpha' 'stub' 'stub/alpha' 3.900.000 19.500.000 3.000.000 15.000.000 | ~]
        ['stub/beta' 'stub' 'stub/beta' 1.950.000 7.800.000 1.500.000 6.000.000 | ~]
    ==
  (expect-eq !>(want) !>(got))
++  test-import-rows-no-pricing
  =/  got=(list model-row:arm)  (import-rows:arm 'stub' 130 (jo '{"data":[{"id":"stub/free"}]}'))
  =/  want=(list model-row:arm)  ~[['stub/free' 'stub' 'stub/free' 0 0 0 0 | ~]]
  (expect-eq !>(want) !>(got))
++  test-merge-import
  =/  held=(list model-row:arm)
    ~[['stub/alpha' 'stub' 'stub/alpha' 1 2 0 0 & ~]]
  =/  fresh=(list model-row:arm)  (import-rows:arm 'stub' 130 models-body)
  =/  got=(list model-row:arm)  (merge-import:arm held fresh)
  =/  head=model-row:arm  ?~(got *model-row:arm i.got)
  ;:  weld
    (expect-eq !>(`@ud`2) !>((lent got)))
    (expect-eq !>(`@ud`1) !>(in.head))
    (expect !>(enabled.head))
  ==
::  a second provider offering a model id already sold comes in under
::  its own name, and importing it again adds nothing
::
++  test-merge-import-other-provider
  =/  held=(list model-row:arm)
    ~[['stub/alpha' 'stub' 'stub/alpha' 1 2 0 0 & ~]]
  =/  fresh=(list model-row:arm)  (import-rows:arm 'box' 130 models-body)
  =/  got=(list model-row:arm)  (merge-import:arm held fresh)
  =/  ids=(list @t)  (turn got |=(r=model-row:arm id.r))
  =/  ups=(list @t)  (turn got |=(r=model-row:arm upstream.r))
  ;:  weld
    (expect-eq !>(`(list @t)`~['stub/alpha' 'box/stub/alpha' 'stub/beta']) !>(ids))
    (expect-eq !>(`(list @t)`~['stub/alpha' 'stub/alpha' 'stub/beta']) !>(ups))
    (expect-eq !>(got) !>((merge-import:arm got fresh)))
  ==
::  a decision on a chat model: the request goes as one chat completion,
::  the provider rule and the cost ask only to OpenRouter
::
++  test-decision-chat
  =/  req=json  (jo '{"model":"box/d","state":{"x":1},"questions":{"q":{"type":"noul"}},"provider":{"zdr":true}}')
  =/  other=json  (decision-chat:arm 'llama3' req |)
  =/  router=json  (decision-chat:arm 'llama3' req &)
  =/  msgs=(list json)  (ga:arm other 'messages')
  =/  user=json  ?.(?=([* * ~] msgs) ~ (fall (de:json:html (gs:arm i.t.msgs 'content')) ~))
  ;:  weld
    (expect-eq !>('llama3') !>((gs:arm other 'model')))
    (expect-eq !>(`@ud`2) !>((lent msgs)))
    (expect-eq !>((jo '{"x":1}')) !>((gj:arm user 'state')))
    (expect-eq !>((jo '{"q":{"type":"noul"}}')) !>((gj:arm user 'questions')))
    (expect !>(!(has-key:arm other 'provider')))
    (expect !>(!(has-key:arm other 'usage')))
    (expect-eq !>((jo '{"zdr":true}')) !>((gj:arm router 'provider')))
    (expect-eq !>(b+&) !>((gj:arm (gj:arm router 'usage') 'include')))
  ==
::  the answers out of a chat reply: past a think block and prose, each
::  checked against its question, and nothing when any one fails
::
++  test-decision-answers
  =/  qs=json
    (jo '{"u":{"type":"noul"},"k":{"type":"choice","criteria":{"circumstance":"a","feeling":"b"}}}')
  =/  reply
    |=  content=@t
    (en:json:html (pairs:enjs:format ~[['choices' a+~[(pairs:enjs:format ~[['message' (pairs:enjs:format ~[['content' s+content]])]])]]]))
  =/  good=@t
    '<think>{"no": 1}</think>Sure: {"u": {"noul": 0.8}, "k": {"choice": "feeling", "probabilities": {"feeling": 0.7, "circumstance": 0.3}}} done'
  =/  want=json
    (jo '{"u":{"noul":0.8},"k":{"choice":"feeling","probabilities":{"feeling":0.7,"circumstance":0.3}}}')
  ;:  weld
    (expect-eq !>(`(unit json)``want) !>((decision-answers:arm qs (reply good))))
    %+  expect-eq  !>(`(unit json)``(jo '{"u":{"noul":1},"k":{"choice":"circumstance","probabilities":{"circumstance":1}}}'))
    !>((decision-answers:arm qs (reply '{"u":{"noul":true},"k":{"choice":"circumstance"}}')))
    (expect-eq !>(`(unit json)`~) !>((decision-answers:arm qs (reply '{"u":{"noul":1.5},"k":{"choice":"feeling"}}'))))
    (expect-eq !>(`(unit json)`~) !>((decision-answers:arm qs (reply '{"u":{"noul":0.2},"k":{"choice":"anger"}}'))))
    (expect-eq !>(`(unit json)`~) !>((decision-answers:arm qs (reply '{"u":{"noul":0.2}}'))))
    (expect-eq !>(`(unit json)`~) !>((decision-answers:arm qs (reply 'I cannot decide.'))))
  ==
::  a choice's probabilities must be numbers from 0 to 1 on its options,
::  empty criteria leave the options list in charge, and a type the
::  decisions API lacks is refused
::
++  test-decision-answer-strict
  =/  q=json  (jo '{"type":"choice","criteria":{"circumstance":"a","feeling":"b"}}')
  =/  qo=json  (jo '{"type":"choice","criteria":{},"options":["yes","no"]}')
  ;:  weld
    (expect-eq !>(`(unit json)`~) !>((decision-answer:arm q (jo '{"choice":"feeling","probabilities":{"anger":"high"}}'))))
    (expect-eq !>(`(unit json)`~) !>((decision-answer:arm q (jo '{"choice":"feeling","probabilities":{"feeling":1.5}}'))))
    (expect-eq !>(`(unit json)`~) !>((decision-answer:arm qo (jo '{"choice":"maybe"}'))))
    (expect !>(!=(~ (decision-answer:arm qo (jo '{"choice":"yes"}')))))
    (expect-eq !>(`(unit json)`~) !>((decision-answer:arm (jo '{"type":"rank"}') (jo '{"choice":"a"}'))))
    (expect-eq !>(`(unit json)`~) !>((decision-answer:arm (jo '{}') (jo '{"choice":"a"}'))))
  ==
::  one listing naming an id twice, or both of OpenRouter's naming it,
::  imports it once
::
++  test-merge-import-duplicates
  =/  fresh=(list model-row:arm)
    :~  ['x' 'stub' 'x' 0 0 0 0 | ~]
        ['x' 'stub' 'x' 0 0 0 0 | ~]
        ['y' 'stub' 'y' 0 0 0 0 | ~]
    ==
  =/  got=(list model-row:arm)  (merge-import:arm ~ fresh)
  (expect-eq !>(`(list @t)`~['x' 'y']) !>((turn got |=(r=model-row:arm id.r))))
::  a prompt with a line break cannot open a field of its own
::
++  test-audio-form-flat
  =/  got  (audio-form:arm (jo '{"model":"m","prompt":"a\\r\\n--x\\r\\nb","input_audio":{"data":"aGk=","format":"wav"}}'))
  =/  body=@t  ?~(got '' q.body.u.got)
  =/  want=tape  (trip (rap 3 'name="prompt"' '\0d\0a\0d\0a' 'a--xb' '\0d\0a' ~))
  (expect !>(!=(~ (find want (trip body)))))
++  test-unit-interval
  ;:  weld
    (expect !>((levy `(list @t)`~['0' '1' '0.25' '1.0' '1.000' '0.'] unit-interval:arm)))
    (expect !>((levy `(list @t)`~['-0.1' '1.5' '2' '8e-1' '' '01'] |=(t=@t !(unit-interval:arm t)))))
  ==
::  a model named for speech to text is one, whatever the provider
::  says, and a chat model is not
::
++  test-speech-named
  =/  rows=(list model-row:arm)
    :~  ['box/whisper-1' 'box' 'whisper-1' 0 0 0 0 | ~]
        ['gpt-4o-mini-transcribe' 'oa' 'gpt-4o-mini-transcribe' 0 0 0 0 | ~]
        ['Systran/faster-Whisper-large' 'box' 'Systran/faster-Whisper-large' 0 0 0 0 | ~]
        ['llama3.1:8b' 'box' 'llama3.1:8b' 0 0 0 0 | ~]
    ==
  %+  expect-eq
    !>(`(set @t)`(silt ~['whisper-1' 'gpt-4o-mini-transcribe' 'Systran/faster-Whisper-large']))
  !>((speech-named:arm rows))
::  ==  an upstream answer
::
++  test-read-usage
  =/  body=@t  '{"id":"stub-1","usage":{"prompt_tokens":10,"completion_tokens":5}}'
  ;:  weld
    (expect-eq !>(`(unit [@ud @ud])`[~ 10 5]) !>((read-usage:arm body)))
    (expect-eq !>(`(unit [@ud @ud])`[~ 9 0]) !>((read-usage:arm '{"usage":{"prompt_tokens":9}}')))
    (expect-eq !>(`(unit [@ud @ud])`~) !>((read-usage:arm '{"choices":[]}')))
    (expect-eq !>(`(unit [@ud @ud])`[~ 83 30]) !>((read-usage:arm '{"usage":{"input_tokens":83,"output_tokens":30}}')))
  ==
++  test-read-error
  ;:  weld
    (expect-eq !>('bad key') !>((read-error:arm '{"error":{"message":"bad key"}}')))
    (expect-eq !>('plain') !>((read-error:arm '{"message":"plain"}')))
    (expect-eq !>('') !>((read-error:arm '{"ok":true}')))
  ==
++  test-swap-model
  =/  body=json
    (jo '{"model":"stub/alpha","stream":true,"messages":[],"tools":[],"usage":{"include":true},"provider":{"zdr":true}}')
  =/  got=json  (swap-model:arm body 'up/x' &)
  =/  other=json  (swap-model:arm body 'up/x' |)
  ;:  weld
    (expect-eq !>('up/x') !>((gs:arm got 'model')))
    (expect !>(!(has-key:arm got 'stream')))
    (expect !>((has-key:arm got 'messages')))
  ::  OpenRouter's own fields go to OpenRouter and to no other server
    (expect !>(&((has-key:arm got 'usage') (has-key:arm got 'provider'))))
    (expect !>(!|((has-key:arm other 'usage') (has-key:arm other 'provider') (has-key:arm other 'stream'))))
    (expect !>(&((has-key:arm other 'messages') (has-key:arm other 'tools'))))
    (expect-eq !>('up/x') !>((gs:arm other 'model')))
  ==
++  test-is-stream
  ;:  weld
    (expect !>((is-stream:arm (jo '{"stream":true}'))))
    (expect !>(!(is-stream:arm (jo '{"stream":false}'))))
    (expect !>(!(is-stream:arm (jo '{}'))))
  ==
::  the decisions route sits beside a chat base, so OpenRouter's base
::  gives its own and the proxy's base gives the proxy's
::
++  test-decisions-url
  ;:  weld
    (expect-eq !>('https://openrouter.ai/api/alpha/decisions') !>((decisions-url:arm 'https://openrouter.ai/api/v1')))
    (expect-eq !>('https://x.io/apps/armillary/alpha/decisions') !>((decisions-url:arm 'https://x.io/apps/armillary/v1/')))
    (expect-eq !>('http://h:1/api/alpha/decisions') !>((decisions-url:arm 'http://h:1/api')))
    (expect-eq !>('https://litellm.lan/decision/alpha/decisions') !>((decisions-url:arm 'https://litellm.lan/decision/alpha/decisions')))
    (expect-eq !>('https://litellm.lan/decision/alpha/decisions') !>((decisions-url:arm 'https://litellm.lan/decision/alpha/decisions/')))
    (expect-eq !>('http://llama.lan:8080/v1/systemone') !>((decisions-url:arm 'http://llama.lan:8080/v1/systemone')))
    (expect-eq !>('http://llama.lan:8080/v1/systemone') !>((decisions-url:arm 'http://llama.lan:8080/v1/systemone/')))
  ==
++  test-de-provider-decisions
  =/  ok   (de-provider:arm (jo '{"id":"clef","name":"Clef-2","kind":"decisions","base_url":"https://litellm.lan/decision/v1","api_key":"","provisioning_key":"ignored","model":"  clef-2  "}'))
  =/  nom  (de-provider:arm (jo '{"id":"dec","kind":"decisions","base_url":"http://h:1/v1/systemone"}'))
  =/  bad  (de-provider:arm (jo '{"id":"d3","kind":"decisions","base_url":""}'))
  =/  enc  ?:(?=(%& -.ok) (en-provider-masked:arm p.ok) ~)
  ;:  weld
    (expect !>(?=(%& -.ok)))
    (expect-eq !>(%decisions) !>(?:(?=(%& -.ok) kind.p.ok %reins)))
    (expect-eq !>('clef-2') !>(?:(?=(%& -.ok) model.p.ok '')))
    (expect-eq !>('') !>(?:(?=(%& -.ok) provisioning-key.p.ok 'x')))
    (expect-eq !>('clef-2') !>((gs:arm enc 'model')))
    (expect !>(?=(%& -.nom)))
    (expect-eq !>('') !>(?:(?=(%& -.nom) model.p.nom 'x')))
    (expect !>(?=(%| -.bad)))
  ==
++  test-pick-decision-provider
  =/  or1=provider:arm  ['open' 'OpenRouter' %openrouter 'https://openrouter.ai/api/v1' 'k' 'p' '' '' '']
  =/  or2=provider:arm  ['alt' 'AltOR' %openrouter 'https://alt.lan/v1' 'k' '' '' '' '']
  =/  d1=provider:arm   ['clef' 'Clef-2' %decisions 'https://litellm.lan/decision/v1' '' '' '' '' 'clef-2']
  =/  d2=provider:arm   ['gen' 'Generic' %decisions 'https://gen.lan/v1' '' '' '' '' '']
  =/  box=provider:arm  ['box' 'Box' %openai-compatible 'http://box/v1' 'k' '' '' '' '']
  =/  pm1=(map @t provider:arm)  (malt ~[['open' or1] ['clef' d1] ['box' box]])
  =/  pm2=(map @t provider:arm)  (malt ~[['open' or1] ['alt' or2]])
  =/  pm3=(map @t provider:arm)  (malt ~[['open' or1] ['clef' d1] ['gen' d2]])
  =/  pm4=(map @t provider:arm)  (malt ~[['clef' d1]])
  =/  pm5=(map @t provider:arm)  (malt ~[['clef' d1] ['gen' d2]])
  =/  id-of  |=(u=(unit provider:arm) ^-(@t ?~(u '' id.u.u)))
  ;:  weld
    ::  explicit decision_provider beats lease_provider and model match
    (expect-eq !>('open') !>((id-of (pick-decision-provider:arm pm1 'open' 'open' 'clef-2'))))
    (expect-eq !>('clef') !>((id-of (pick-decision-provider:arm pm1 'clef' 'open' 'typesafe/jev-1.13'))))
    ::  non-decisions provider in decision_provider is ignored
    (expect-eq !>('clef') !>((id-of (pick-decision-provider:arm pm1 'box' 'open' 'clef-2'))))
    ::  decisions provider matching model beats lease_provider
    (expect-eq !>('clef') !>((id-of (pick-decision-provider:arm pm1 '' 'open' 'clef-2'))))
    ::  different model falls through fixed-model decisions provider to lease/openrouter
    (expect-eq !>('open') !>((id-of (pick-decision-provider:arm pm1 '' 'open' 'typesafe/jev-1.13'))))
    ::  blank-model decisions provider does not hijack live Jev from OpenRouter
    (expect-eq !>('open') !>((id-of (pick-decision-provider:arm pm3 '' 'open' 'typesafe/jev-1.13'))))
    (expect-eq !>('gen') !>((id-of (pick-decision-provider:arm pm3 'gen' 'open' 'typesafe/jev-1.13'))))
    ::  with no OpenRouter, blank-model decisions provider serves other models
    (expect-eq !>('gen') !>((id-of (pick-decision-provider:arm pm5 '' '' 'karpo-31b'))))
    ::  deterministic id sort among openrouter providers when no lease_provider
    (expect-eq !>('alt') !>((id-of (pick-decision-provider:arm pm2 '' '' 'typesafe/jev-1.13'))))
    ::  lease_provider breaks openrouter tie
    (expect-eq !>('open') !>((id-of (pick-decision-provider:arm pm2 '' 'open' 'typesafe/jev-1.13'))))
    ::  sole decisions provider serves even when model differs
    (expect-eq !>('clef') !>((id-of (pick-decision-provider:arm pm4 '' '' 'karpo-31b'))))
  ==
++  test-decision-test-helpers
  =/  req=json  (decision-test-body:arm 'clef-2')
  =/  a-noul=json  (jo '{"answers":{"ok":{"type":"noul","noul":0.95}}}')
  =/  a-yes=json   (jo '{"answers":{"ok":{"yes":0.7}}}')
  =/  a-empty=json  (jo '{"answers":{}}')
  =/  a-none=json  (jo '{"hello":"world"}')
  ;:  weld
    (expect-eq !>('clef-2') !>((gs:arm req 'model')))
    (expect-eq !>('noul') !>((gs:arm (gj:arm (gj:arm req 'questions') 'ok') 'type')))
    (expect-eq !>(`(unit @t)``'decisions ok: 0.95') !>((decision-test-text:arm a-noul)))
    (expect-eq !>(`(unit @t)``'decisions ok: 0.7') !>((decision-test-text:arm a-yes)))
    (expect-eq !>(`(unit @t)`~) !>((decision-test-text:arm a-empty)))
    (expect-eq !>(`(unit @t)`~) !>((decision-test-text:arm a-none)))
  ==
::  OpenRouter's JSON transcription as OpenAI's multipart form, byte for
::  byte, with audio that holds zero bytes kept whole
::
++  test-audio-form
  =/  got  (audio-form:arm (jo '{"model":"whisper-1","language":"en","input_audio":{"data":"aGk=","format":"wav"}}'))
  =/  b=@t  'armillary-0b7e2c94d1f6a35e'
  =/  want=@t
    %+  rap  3
    :~  '--'  b  '\0d\0aContent-Disposition: form-data; name="model"\0d\0a\0d\0awhisper-1\0d\0a'
        '--'  b  '\0d\0aContent-Disposition: form-data; name="response_format"\0d\0a\0d\0ajson\0d\0a'
        '--'  b  '\0d\0aContent-Disposition: form-data; name="language"\0d\0a\0d\0aen\0d\0a'
        '--'  b  '\0d\0aContent-Disposition: form-data; name="file"; filename="audio.wav"\0d\0a'
        'Content-Type: application/octet-stream\0d\0a\0d\0ahi\0d\0a--'  b  '--\0d\0a'
    ==
  =/  zeros  (audio-form:arm (jo '{"model":"whisper-1","language":"en","input_audio":{"data":"AAA=","format":"wav"}}'))
  =/  bad  |=(a=@t (audio-form:arm (jo (rap 3 '{"model":"m","input_audio":' a '}' ~))))
  ;:  weld
    %+  expect-eq
      !>(`(unit [@t octs])`[~ (cat 3 'multipart/form-data; boundary=' b) (as-octs:mimes:html want)])
    !>(`(unit [@t octs])`got)
    (expect-eq !>(?~(got 0 p.body.u.got)) !>(?~(zeros 0 p.body.u.zeros)))
    (expect-eq !>(`(unit [@t octs])`~) !>(`(unit [@t octs])`(bad '{"data":"aGk=","format":"w v"}')))
    (expect-eq !>(`(unit [@t octs])`~) !>(`(unit [@t octs])`(bad '{"data":"aGk=","format":""}')))
    (expect-eq !>(`(unit [@t octs])`~) !>(`(unit [@t octs])`(bad '{"data":"!!!","format":"wav"}')))
  ==
::  ==  accounts and settings
::
++  test-account-roundtrip
  =/  bare=account:arm  [~wex -20 t0 ~ | '' '' '' ~]
  =/  subbed=account:arm  [~wex -20 t0 `t0 | 'pro' 'cus_9' 'sub_9' `t0]
  ;:  weld
    (expect-eq !>(`(unit account:arm)`[~ bare]) !>((de-account:arm (en-account:arm bare))))
    (expect-eq !>(`(unit account:arm)`[~ subbed]) !>((de-account:arm (en-account:arm subbed))))
  ==
::  the customer's own view never carries the Stripe ids; the owner's
::  read of the same account does
::
++  test-en-subscription
  =/  mine=json  (en-subscription:arm 'sub_9' `t0 |)
  =/  theirs=json  (en-subscription:arm 'sub_9' `t0 &)
  =/  none=json  (en-subscription:arm '' ~ |)
  ;:  weld
    (expect !>((gb:arm mine 'active')))
    (expect-eq !>('') !>((gs:arm mine 'id')))
    (expect-eq !>('sub_9') !>((gs:arm theirs 'id')))
    (expect !>(!(gb:arm none 'active')))
    (expect-eq !>(`json`~) !>((gj:arm none 'renews')))
  ==
++  test-de-settings
  =/  got  (de-settings:arm starter-settings:arm)
  ;:  weld
    (expect !>(?=(%& -.got)))
    (expect-eq !>(`@ud`130) !>(?:(?=(%& -.got) markup.p.got 0)))
    (expect-eq !>(`@ud`5.000.000) !>(?:(?=(%& -.got) min-topup.p.got 0)))
    (expect-eq !>('https://api.stripe.com') !>(?:(?=(%& -.got) stripe-url.p.got '')))
    (expect-eq !>('') !>(?:(?=(%& -.got) stripe-key.p.got 'x')))
    (expect-eq !>('') !>(?:(?=(%& -.got) lease-provider.p.got 'x')))
    (expect-eq !>(|) !>(?:(?=(%& -.got) own-free.p.got &)))
    (expect-eq !>(|) !>(?:(?=(%& -.got) stub-open.p.got &)))
  ==
::  own_free is off when a document written before it has none, and it
::  round-trips when set
::
++  test-de-settings-own-free
  =/  old  (de-settings:arm (jo '{"markup_pct":130,"mode":"stub"}'))
  =/  got  (de-settings:arm (jo '{"markup_pct":130,"mode":"stub","own_free":true}'))
  =/  back=json  ?:(?=(%& -.got) (en-settings:arm p.got) ~)
  ;:  weld
    (expect-eq !>(|) !>(?:(?=(%& -.old) own-free.p.old &)))
    (expect-eq !>(b+&) !>((gj:arm back 'own_free')))
  ==
::  the provider whose provisioning key mints leases is a plain id, so
::  it round-trips unmasked while the keys beside it do not
::
++  test-de-settings-lease-provider
  =/  doc=@t  '{"markup_pct":130,"mode":"stub","lease_provider":"open","decision_provider":"clef"}'
  =/  got  (de-settings:arm (jo doc))
  =/  back=json  ?:(?=(%& -.got) (en-settings:arm p.got) ~)
  ;:  weld
    (expect-eq !>('open') !>((gs:arm back 'lease_provider')))
    (expect-eq !>('clef') !>((gs:arm back 'decision_provider')))
  ==
::  a blank stripe_url is the real Stripe, so a settings document written
::  before phase 3 still points somewhere
::
++  test-de-settings-stripe-url
  =/  got  (de-settings:arm (jo '{"markup_pct":130,"mode":"live","stripe_url":""}'))
  (expect-eq !>('https://api.stripe.com') !>(?:(?=(%& -.got) stripe-url.p.got '')))
::  the two Stripe secrets are masked by the same arm the provider keys
::  use, so nothing had to be added for them
::
++  test-mask-doc-stripe
  =/  doc=json  (jo '{"stripe_key":"sk_test_abcd","stripe_webhook_secret":"whsec_wxyz","stripe_url":"https://api.stripe.com"}')
  =/  masked=json  (mask-doc:arm doc)
  ;:  weld
    (expect-eq !>('••••abcd') !>((gs:arm masked 'stripe_key')))
    (expect-eq !>('••••wxyz') !>((gs:arm masked 'stripe_webhook_secret')))
    (expect-eq !>('https://api.stripe.com') !>((gs:arm masked 'stripe_url')))
  ==
::  ==  plans
::
++  test-de-plan
  =/  good=@t
    '{"id":"pro","name":"Pro","kind":"subscription","price":2500000,"credit":3000000,"interval":"month"}'
  =/  got  (de-plan:arm (jo good))
  ;:  weld
    (expect !>((taken (de-plan:arm (jo good)))))
    (expect-eq !>('pro') !>(?:(?=(%& -.got) id.p.got '')))
    (expect-eq !>('month') !>(?:(?=(%& -.got) interval.p.got '')))
    (expect-eq !>('') !>(?:(?=(%& -.got) stripe-price.p.got 'x')))
    %+  expect-eq  !>('id: 1 to 64 bytes')
    !>((why (de-plan:arm (jo '{"kind":"topup","price":1,"credit":1}'))))
    %+  expect-eq  !>('kind: topup or subscription')
    !>((why (de-plan:arm (jo '{"id":"a","kind":"x","price":1,"credit":1}'))))
    %+  expect-eq  !>('price: above zero')
    !>((why (de-plan:arm (jo '{"id":"a","kind":"topup","price":0,"credit":1}'))))
    %+  expect-eq  !>('credit: above zero')
    !>((why (de-plan:arm (jo '{"id":"a","kind":"topup","price":1,"credit":0}'))))
    %+  expect-eq  !>('interval: month or year')
    !>((why (de-plan:arm (jo '{"id":"a","kind":"subscription","price":1,"credit":1}'))))
    ::  a top-up plan needs no interval
    (expect !>((taken (de-plan:arm (jo '{"id":"a","kind":"topup","price":1,"credit":1}')))))
  ==
++  test-en-plans-public
  =/  doc=@t
    '{"pro":{"id":"pro","name":"Pro","kind":"subscription","price":2500000,"credit":3000000,"interval":"month","stripe_price":"price_1"},"ten":{"id":"ten","name":"Ten","kind":"topup","price":10000000,"credit":10000000,"interval":"","stripe_price":""}}'
  =/  plans=(list plan:arm)  (plans-sorted:arm (jo doc))
  =/  out=json  (en-plans-public:arm plans)
  =/  rows=(list json)  ?:(?=([%a *] out) p.out ~)
  =/  first=json  ?~(rows ~ i.rows)
  =/  ten=(unit plan:arm)  (find-plan:arm plans 'ten')
  =/  pro=(unit plan:arm)  (plan-by-price:arm plans 'price_1')
  ;:  weld
    (expect-eq !>(`@ud`2) !>((lent plans)))
    ::  by id, so a page and a gate see one order
    (expect-eq !>('pro') !>((gs:arm first 'id')))
    (expect-eq !>('price_1') !>((gs:arm first 'stripe_price')))
    (expect-eq !>(`(unit plan:arm)`~) !>((find-plan:arm plans 'nope')))
    (expect-eq !>('ten') !>(?~(ten '' id.u.ten)))
    (expect-eq !>('pro') !>(?~(pro '' id.u.pro)))
    (expect-eq !>(`(unit plan:arm)`~) !>((plan-by-price:arm plans '')))
  ==
++  test-de-op-plan
  =/  good=@t  '{"plan":{"id":"a","kind":"topup","price":1,"credit":1}}'
  ;:  weld
    (expect !>((taken (de-op-plan:arm (jo good)))))
    (expect !>((refused (de-op-plan:arm (jo '{"plan":{}}')))))
    (expect !>((taken (de-op-drop-plan:arm (jo '{"id":"a"}')))))
    (expect !>((refused (de-op-drop-plan:arm (jo '{}')))))
  ==
++  test-de-op-subscription
  =/  good=@t
    '{"ship":"~feb","customer":"cus_9","subscription":"sub_9","plan":"pro","renews":"2026-09-19T22:05:00Z"}'
  =/  got  (de-op-subscription:arm (jo good))
  ;:  weld
    (expect !>((taken (de-op-subscription:arm (jo good)))))
    (expect-eq !>('sub_9') !>(?:(?=(%& -.got) subscription.p.got '')))
    (expect-eq !>(`(unit @da)`[~ t0]) !>(?:(?=(%& -.got) renews.p.got ~)))
    (expect !>((refused (de-op-subscription:arm (jo '{"ship":"~feb"}')))))
    (expect !>((refused (de-op-subscription:arm (jo '{"subscription":"sub_9"}')))))
    (expect !>((taken (de-op-clear-subscription:arm (jo '{"ship":"~feb"}')))))
  ==
++  test-de-settings-fraction
  =/  got  (de-settings:arm (jo '{"markup_pct":130.5,"mode":"stub"}'))
  (expect-eq !>('markup_pct, min_topup and the minutes: whole numbers') !>(?:(?=(%| -.got) p.got '')))
++  test-de-plan-fraction
  =/  got  (de-plan:arm (jo '{"id":"a","kind":"topup","price":2500000.5,"credit":1}'))
  (expect-eq !>('price and credit: whole microdollars') !>(?:(?=(%| -.got) p.got '')))
++  test-de-settings-bad-mode
  =/  got  (de-settings:arm (jo '{"markup_pct":130,"mode":"nope"}'))
  (expect-eq !>('mode: stub or live') !>(?:(?=(%| -.got) p.got '')))
::  ==  the writer's ops
::
++  test-de-op-account
  ;:  weld
    (expect !>((refused (de-op-account:arm (jo '{"ship":"~not-a-ship"}')))))
    (expect !>((taken (de-op-account:arm (jo '{"ship":"~wex"}')))))
    (expect !>((refused (de-op-account:arm (jo '{}')))))
  ==
++  test-de-op-credit
  =/  good  (jo '{"ship":"~wex","amount":100,"rail":"owner","ref":"owner-1","note":"hi"}')
  =/  got  (de-op-credit:arm good)
  ;:  weld
    (expect !>(?=(%& -.got)))
    (expect-eq !>(`@ud`100) !>(?:(?=(%& -.got) amount.p.got 0)))
    (expect !>((refused (de-op-credit:arm (jo '{"ship":"~wex","amount":0,"rail":"owner","ref":"x"}')))))
    (expect !>((refused (de-op-credit:arm (jo '{"ship":"~wex","amount":5,"rail":"owner"}')))))
  ==
++  test-de-op-debit
  =/  good  (jo '{"ship":"~wex","amount":137,"cost":105,"model":"stub/alpha","in":10,"out":5,"mode":"proxy","ref":"stub-1"}')
  =/  got  (de-op-debit:arm good)
  ;:  weld
    (expect !>(?=(%& -.got)))
    (expect-eq !>(`@ud`137) !>(?:(?=(%& -.got) amount.p.got 0)))
    (expect !>((refused (de-op-debit:arm (jo '{"ship":"~wex","model":"a","mode":"x"}')))))
  ==
++  test-de-op-drop
  ;:  weld
    (expect !>((taken (de-op-drop:arm (jo '{"id":"stub"}')))))
    (expect !>((refused (de-op-drop:arm (jo '{}')))))
  ==
++  test-de-op
  (expect-eq !>('credit') !>((de-op:arm (jo '{"op":"credit"}'))))
::  ==  the ring
::
++  test-ring-push
  =/  e1=json  (jo '{"n":1}')
  =/  e2=json  (jo '{"n":2}')
  =/  e3=json  (jo '{"n":3}')
  =/  one=json  (ring-push:arm [%a ~] e1 2)
  =/  two=json  (ring-push:arm one e2 2)
  =/  three=json  (ring-push:arm two e3 2)
  =/  rows=(list json)  ?:(?=([%a *] three) p.three ~)
  =/  head=json  ?~(rows ~ i.rows)
  ;:  weld
    (expect-eq !>(`@ud`2) !>((lent rows)))
    (expect-eq !>(`@ud`3) !>((gn:arm head 'n')))
  ==
++  test-trail-entry
  =/  e=json  (trail-entry:arm 'credit' & '' '~wex' --100 t0)
  ;:  weld
    (expect-eq !>('credit') !>((gs:arm e 'op')))
    (expect-eq !>('~wex') !>((gs:arm e 'ship')))
    (expect-eq !>(`@sd`--100) !>((gsd:arm e 'amount')))
  ==
::  ==  the account channel
::
++  test-group-name
  ;:  weld
    (expect-eq !>('armillary-wex') !>((group-name:arm ~wex)))
    (expect-eq !>('armillary-sampel-palnet') !>((group-name:arm ~sampel-palnet)))
  ==
::  one group per account: its one ship peeks its own three files,
::  by roads relative to our root, and nothing else
++  test-account-groups
  =/  grp
    |=  s=@t
    ^-  json
    %-  pairs:enjs:format
    :~  ['members' a+~[s+(rap 3 '~' s ~)]]
        ['make' a+~]
        ['poke' a+~]
        :-  'peek'
        :-  %a
        :~  s+(rap 3 '/accounts/~' s '/view.json' ~)
            s+(rap 3 '/accounts/~' s '/status.json' ~)
            s+(rap 3 '/accounts/~' s '/history.json' ~)
        ==
    ==
  =/  want=json
    %-  pairs:enjs:format
    :~  ['armillary-wex' (grp 'wex')]
        ['armillary-sampel-palnet' (grp 'sampel-palnet')]
    ==
  ;:  weld
    (expect-eq !>(want) !>((account-groups:arm ~[~wex ~sampel-palnet])))
    ::  the order the accounts were listed in does not matter
    (expect-eq !>(want) !>((account-groups:arm ~[~sampel-palnet ~wex])))
    (expect-eq !>(`json`[%o ~]) !>((account-groups:arm ~)))
  ==
::  groups.json gains /public and /armillary/ and keeps every other
::  key; laid again it does not change, so nothing is written
++  test-put-groups
  =/  other=json  (jo '{"peek":["/x.json"]}')
  =/  pub=json
    (jo '{"poke":["/inbox.sig"],"peek":["/catalog-public.json","/plans.json","/tombstones/"],"make":[]}')
  =/  cur=json  (pairs:enjs:format ~[['/other' other] ['/public' s+'old']])
  =/  got=json  (put-groups:arm cur ~[~wex])
  =/  want=json
    %-  pairs:enjs:format
    :~  ['/other' other]
        ['/public' pub]
        ['/armillary/' (account-groups:arm ~[~wex])]
    ==
  ;:  weld
    (expect-eq !>(want) !>(got))
    (expect-eq !>(got) !>((put-groups:arm got ~[~wex])))
    ::  the last account gone, the key stays, empty
    %+  expect-eq
      !>((pairs:enjs:format ~[['/other' other] ['/public' pub] ['/armillary/' [%o ~]]]))
      !>((put-groups:arm got ~))
    ::  a file that is not an object starts over
    %+  expect-eq
      !>((pairs:enjs:format ~[['/public' pub] ['/armillary/' [%o ~]]]))
      !>((put-groups:arm s+'junk' ~))
  ==
::  a comet is any identity past 64 bits; the literal name is sixteen
::  syllables, so the test names one by its value instead
++  test-is-comet
  ;:  weld
    (expect-eq !>(|) !>((is-comet:arm ~wex)))
    (expect-eq !>(|) !>((is-comet:arm ~sampel-palnet-sampel-palnet)))
    (expect-eq !>(&) !>((is-comet:arm `@p`(bex 100))))
  ==
++  test-de-inbox-plain
  ;:  weld
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%hello ~]]) !>((de-inbox:arm (jo '{"op":"hello"}'))))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%refresh ~]]) !>((de-inbox:arm (jo '{"op":"refresh"}'))))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%lease ~]]) !>((de-inbox:arm (jo '{"op":"lease"}'))))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%drop-lease ~]]) !>((de-inbox:arm (jo '{"op":"drop-lease"}'))))
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%cancel-subscription ~]])
    !>((de-inbox:arm (jo '{"op":"cancel-subscription"}')))
  ==
++  test-de-inbox-keys
  ;:  weld
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%mint-key 'phone' 'n1']])
    !>((de-inbox:arm (jo '{"op":"mint-key","name":"phone","nonce":"n1"}')))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%got-key 'abc']]) !>((de-inbox:arm (jo '{"op":"got-key","id":"abc"}'))))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%drop-key 'abc']]) !>((de-inbox:arm (jo '{"op":"drop-key","id":"abc"}'))))
  ==
++  test-de-inbox-checkout
  ;:  weld
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%checkout 'stripe' '' 1.000.000 'n2']])
    !>((de-inbox:arm (jo '{"op":"checkout","rail":"stripe","amount":1000000,"nonce":"n2"}')))
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%checkout 'btcpay' 'pro' 0 'n3']])
    !>((de-inbox:arm (jo '{"op":"checkout","rail":"btcpay","plan":"pro","nonce":"n3"}')))
  ==
++  test-de-inbox-refusals
  ;:  weld
    (expect-eq !>('op: unknown') !>((why (de-inbox:arm (jo '{"op":"x"}')))))
    (expect-eq !>('op: unknown') !>((why (de-inbox:arm (jo '{}')))))
    %-  expect-eq
    :-  !>('nonce: 1 to 64 bytes')
    !>((why (de-inbox:arm (jo '{"op":"mint-key","name":"phone"}'))))
    %-  expect-eq
    :-  !>('name: 1 to 200 bytes')
    !>((why (de-inbox:arm (jo '{"op":"mint-key","nonce":"n1"}'))))
    %-  expect-eq
    :-  !>('plan or amount required')
    !>((why (de-inbox:arm (jo '{"op":"checkout","rail":"stripe","nonce":"n2"}'))))
    %-  expect-eq
    :-  !>('rail: stripe or btcpay')
    !>((why (de-inbox:arm (jo '{"op":"checkout","rail":"cash","nonce":"n2","amount":10}'))))
  ==
::  a cancel names its checkout as "checkout" and carries no "nonce", so
::  the client drops it once its send is taken
::
++  test-de-inbox-cancel-checkout
  ;:  weld
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%cancel-checkout 'n7']])
    !>((de-inbox:arm (jo '{"op":"cancel-checkout","checkout":"n7"}')))
    %-  expect-eq
    :-  !>('checkout: 1 to 64 bytes')
    !>((why (de-inbox:arm (jo '{"op":"cancel-checkout","nonce":"n7"}'))))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%cancel-checkout 'n7']]) !>((round [%cancel-checkout 'n7'])))
    (expect-eq !>('') !>((gs:arm (en-inbox:arm [%cancel-checkout 'n7']) 'nonce')))
  ==
::  +why: a refusal's text, so a test asks for the message by name
++  why  |=(e=(each * @t) ^-(@t ?:(?=(%| -.e) p.e '')))
::  +round: an op through en-inbox and back
++  round  |=(o=inbox-op:arm ^-((each inbox-op:arm @t) (de-inbox:arm (en-inbox:arm o))))
++  test-en-inbox-roundtrip
  ;:  weld
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%hello ~]]) !>((round [%hello ~])))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%refresh ~]]) !>((round [%refresh ~])))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%lease ~]]) !>((round [%lease ~])))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%drop-lease ~]]) !>((round [%drop-lease ~])))
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%cancel-subscription ~]])
    !>((round [%cancel-subscription ~]))
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%checkout 'stripe' '' 1.000.000 'n2']])
    !>((round [%checkout 'stripe' '' 1.000.000 'n2']))
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%mint-key 'phone' 'n1']])
    !>((round [%mint-key 'phone' 'n1']))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%got-key 'abc']]) !>((round [%got-key 'abc'])))
    (expect-eq !>(`(each inbox-op:arm @t)`[%& [%drop-key 'abc']]) !>((round [%drop-key 'abc'])))
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%delete-account 'n9-abc']])
    !>((round [%delete-account 'n9-abc']))
  ==
::  ==  account deletion
::
++  sixty-four  (crip (reap 64 'a'))
++  test-nonce-ok
  ;:  weld
    (expect !>((nonce-ok:arm 'abc-123')))
    (expect !>((nonce-ok:arm sixty-four)))
    (expect !>(!(nonce-ok:arm (cat 3 sixty-four 'a'))))
    (expect !>(!(nonce-ok:arm '')))
    (expect !>(!(nonce-ok:arm 'ABC')))
    (expect !>(!(nonce-ok:arm 'a/b')))
    (expect !>(!(nonce-ok:arm 'a b')))
    (expect !>(!(nonce-ok:arm 'a.json')))
  ==
++  test-de-inbox-delete-account
  ;:  weld
    %-  expect-eq
    :-  !>(`(each inbox-op:arm @t)`[%& [%delete-account 'abc-123']])
    !>((de-inbox:arm (jo '{"op":"delete-account","nonce":"abc-123"}')))
    %-  expect-eq
    :-  !>('nonce: 1 to 64 of a-z, 0-9 and -')
    !>((why (de-inbox:arm (jo '{"op":"delete-account"}'))))
    %-  expect-eq
    :-  !>('nonce: 1 to 64 of a-z, 0-9 and -')
    !>((why (de-inbox:arm (jo '{"op":"delete-account","nonce":"../x"}'))))
  ==
++  test-de-op-note-op-vendor
  =/  plain  (jo '{"nonce":"n1","payload":{"op":"hello"},"sent":false}')
  =/  named  (jo '{"nonce":"n1","payload":{"op":"delete-account","nonce":"n1"},"sent":true,"vendor":"~wex"}')
  =/  bad    (jo '{"nonce":"n1","payload":{"op":"hello"},"vendor":"nope"}')
  ;:  weld
    %-  expect-eq
    :-  !>(`(each [nonce=@t payload=json sent=? vendor=(unit @p)] @t)`[%& ['n1' (jo '{"op":"hello"}') | ~]])
    !>((de-op-note-op:arm plain))
    %-  expect-eq
    :-  !>(`(each [nonce=@t payload=json sent=? vendor=(unit @p)] @t)`[%& ['n1' (jo '{"op":"delete-account","nonce":"n1"}') & `~wex]])
    !>((de-op-note-op:arm named))
    (expect-eq !>('vendor: not an @p') !>((why (de-op-note-op:arm bad))))
  ==
++  test-de-op-delete-account
  ;:  weld
    %-  expect-eq
    :-  !>(`(each [ship=@p nonce=@t] @t)`[%& [~wex 'abc']])
    !>((de-op-delete-account:arm (jo '{"ship":"~wex","nonce":"abc"}')))
    %-  expect-eq
    :-  !>(`(each [ship=@p nonce=@t] @t)`[%& [~wex '']])
    !>((de-op-delete-account:arm (jo '{"ship":"~wex"}')))
    (expect-eq !>('ship: not an @p') !>((why (de-op-delete-account:arm (jo '{"nonce":"abc"}')))))
    %-  expect-eq
    :-  !>('nonce: 1 to 64 of a-z, 0-9 and -')
    !>((why (de-op-delete-account:arm (jo '{"ship":"~wex","nonce":"A"}'))))
  ==
++  test-de-op-tombstone
  ;:  weld
    %-  expect-eq
    :-  !>(`(each [ship=@p nonce=@t deleted=? why=@t] @t)`[%& [~wex 'abc' | 'stripe answered 503']])
    !>((de-op-tombstone:arm (jo '{"ship":"~wex","nonce":"abc","deleted":false,"why":"stripe answered 503"}')))
    %-  expect-eq
    :-  !>(`(each [ship=@p nonce=@t deleted=? why=@t] @t)`[%& [~wex 'abc' & '']])
    !>((de-op-tombstone:arm (jo '{"ship":"~wex","nonce":"abc","deleted":true}')))
    %-  expect-eq
    :-  !>('nonce: 1 to 64 of a-z, 0-9 and -')
    !>((why (de-op-tombstone:arm (jo '{"ship":"~wex","deleted":true}'))))
  ==
++  test-de-op-answer-op
  ;:  weld
    %-  expect-eq
    :-  !>(`(each [nonce=@t deleted=? why=@t] @t)`[%& ['abc' & '']])
    !>((de-op-answer-op:arm (jo '{"nonce":"abc","deleted":true}')))
    %-  expect-eq
    :-  !>('nonce: 1 to 64 of a-z, 0-9 and -')
    !>((why (de-op-answer-op:arm (jo '{"deleted":true}'))))
  ==
++  test-en-tombstone
  =/  j=json  (en-tombstone:arm ~wex 'abc' & '' t0)
  ;:  weld
    (expect-eq !>('') !>((gs:arm j 'ship')))
    (expect-eq !>('abc') !>((gs:arm j 'nonce')))
    (expect !>((gb:arm j 'deleted')))
    (expect-eq !>('') !>((gs:arm j 'why')))
    (expect-eq !>(`(unit @da)`[~ t0]) !>((gt:arm j 'at')))
    (expect-eq !>(4) !>(?:(?=([%o *] j) ~(wyt by p.j) 0)))
  ==
::  ==  the account view
::
++  a-view
  ^-  view:arm
  :*  ~wex
      --1.000.000
      'pro'
      [%o ~]
      ~[(jo '{"id":"abc","name":"phone"}')]
      ~[['n1' 'abc' 'phone' 'sss']]
      ~
      'not offered'
      (jo '{"n2":{"url":"http://x/pay","status":"pending"}}')
      ~[(jo '{"kind":"credit","amount":1000000}')]
      'https://vendor.example'
      7
      t0
  ==
++  test-view-roundtrip
  =/  back=(unit view:arm)  (de-view:arm (en-view:arm a-view))
  ;:  weld
    (expect-eq !>(`(unit view:arm)`[~ a-view]) !>(back))
    (expect-eq !>(`(unit view:arm)`~) !>((de-view:arm (jo '{"rev":1}'))))
    (expect-eq !>(`(unit view:arm)`~) !>((de-view:arm (jo '{"ship":"~wex"}'))))
  ==
++  test-view-nonces
  =/  ns=(set @t)  (view-nonces:arm a-view)
  ;:  weld
    (expect-eq !>(&) !>((~(has in ns) 'n1')))
    (expect-eq !>(&) !>((~(has in ns) 'n2')))
    (expect-eq !>(|) !>((~(has in ns) 'n9')))
    (expect-eq !>(`@ud`2) !>(~(wyt in ns)))
  ==
::  ==  the customer's own keys
::
++  test-held-key
  =/  k=held-key:arm  ['abc' 'phone' 'sss' t0]
  =/  back=(unit held-key:arm)  (de-held:arm (en-held:arm k))
  =/  pub=json  (en-held-public:arm k)
  ;:  weld
    (expect-eq !>(`(unit held-key:arm)`[~ k]) !>(back))
    (expect-eq !>('') !>((gs:arm pub 'secret')))
    (expect-eq !>('abc') !>((gs:arm pub 'id')))
    (expect-eq !>(`(unit held-key:arm)`~) !>((de-held:arm (jo '{"id":"abc"}'))))
  ==
++  test-inference-json
  =/  j=json  (inference-json:arm 'proxy' 'http://x/v1' 'abc.sss' ~['stub/alpha' 'stub/beta'])
  ;:  weld
    (expect-eq !>('proxy') !>((gs:arm j 'mode')))
    (expect-eq !>('http://x/v1') !>((gs:arm j 'base_url')))
    (expect-eq !>('abc.sss') !>((gs:arm j 'key')))
    (expect-eq !>(`@ud`2) !>((lent (ga:arm j 'models'))))
  ==
::  ==  the channel's writer ops
::
++  test-de-op-pending
  =/  full=@t  '{"ship":"~wex","id":"abc","secret":"s","nonce":"n1","name":"phone"}'
  ;:  weld
    (expect !>((taken (de-op-pending:arm (jo full)))))
    %-  expect-eq
    :-  !>('secret: required')
    !>((why (de-op-pending:arm (jo '{"ship":"~wex","id":"abc","nonce":"n1"}'))))
    (expect !>((refused (de-op-pending:arm (jo '{"id":"abc"}')))))
  ==
++  test-de-op-checkout
  =/  full=@t
    '{"ship":"~wex","nonce":"n2","rail":"stripe","amount":10,"url":"u","status":"pending"}'
  ;:  weld
    (expect !>((taken (de-op-checkout:arm (jo full)))))
    %-  expect-eq
    :-  !>('status: required')
    !>((why (de-op-checkout:arm (jo '{"ship":"~wex","nonce":"n2"}'))))
    ::  a real Stripe checkout url runs past 600 bytes: the hosted page
    ::  rides a long fragment. The cap is the rail's, not a base url's.
    =/  long=@t  (crip (weld "https://checkout.stripe.com/c/pay/cs_test_" (reap 700 'a')))
    =/  doc=@t
      %+  rap  3
      :~  '{"ship":"~wex","nonce":"n3","rail":"stripe","amount":10,"url":"'
          long
          '","status":"pending"}'
      ==
    (expect !>((taken (de-op-checkout:arm (jo doc)))))
    =/  huge=@t  (crip (weld "https://x/" (reap 4.100 'a')))
    =/  doc2=@t
      %+  rap  3
      :~  '{"ship":"~wex","nonce":"n4","rail":"stripe","amount":10,"url":"'
          huge
          '","status":"pending"}'
      ==
    (expect !>((refused (de-op-checkout:arm (jo doc2)))))
  ==
++  test-de-op-vendor
  ;:  weld
    (expect-eq !>(`(each (unit @p) @t)`[%& `~wex]) !>((de-op-vendor:arm (jo '{"ship":"~wex"}'))))
    (expect-eq !>(`(each (unit @p) @t)`[%& ~]) !>((de-op-vendor:arm (jo '{"ship":""}'))))
    (expect !>((refused (de-op-vendor:arm (jo '{"ship":"~not-a-ship"}')))))
  ==
++  test-de-op-client
  =/  kj=@t
    '{"key":{"id":"abc","name":"phone","secret":"s","made":"2026-09-19T22:05:00Z"}}'
  ;:  weld
    (expect !>((taken (de-op-store-key:arm (jo kj)))))
    (expect !>((refused (de-op-store-key:arm (jo '{"key":{"id":"abc"}}')))))
    (expect !>((taken (de-op-forget-key:arm (jo '{"id":"abc"}')))))
    (expect !>((refused (de-op-forget-key:arm (jo '{}')))))
    (expect !>((taken (de-op-store-view:arm (jo '{"view":{"ship":"~wex","rev":1}}')))))
    (expect !>((refused (de-op-store-view:arm (jo '{}')))))
    (expect !>((taken (de-op-note-op:arm (jo '{"nonce":"n1","payload":{"op":"hello"}}')))))
    (expect !>((refused (de-op-note-op:arm (jo '{"nonce":"n1"}')))))
    (expect !>((taken (de-op-drop-op:arm (jo '{"nonce":"n1"}')))))
  ==
::  ==  the lease
::
++  a-lease
  ^-  lease:arm
  ['open' 'h7' 'sk-or-v1-abc' 750.000 2.000.000 | t0 t0]
++  test-lease-roundtrip
  =/  back=(unit lease:arm)  (de-lease:arm (en-lease:arm a-lease))
  ;:  weld
    (expect-eq !>(`(unit lease:arm)`[~ a-lease]) !>(back))
    (expect-eq !>(`(unit lease:arm)`~) !>((de-lease:arm (jo '{"key":"x"}'))))
    (expect-eq !>(`(unit lease:arm)`~) !>((de-lease:arm (jo '{}'))))
  ==
++  test-lease-owner-hides-the-key
  =/  owner=json  (en-lease-owner:arm a-lease)
  =/  text=@t    (en:json:html owner)
  ;:  weld
    (expect-eq !>('h7') !>((gs:arm owner 'hash')))
    (expect-eq !>(`@ud`750.000) !>((gn:arm owner 'usage_seen')))
    (expect !>(=(~ (find "sk-or-v1-abc" (trip text)))))
  ==
++  test-lease-view
  =/  v=json  (en-lease-view:arm a-lease 'https://openrouter.ai/api/v1' ~['a/b'])
  ;:  weld
    (expect-eq !>('openrouter') !>((gs:arm v 'provider')))
    (expect-eq !>('https://openrouter.ai/api/v1') !>((gs:arm v 'base_url')))
    (expect-eq !>('sk-or-v1-abc') !>((gs:arm v 'key')))
    (expect-eq !>(`@ud`750.000) !>((gn:arm v 'usage')))
    (expect-eq !>(`(list @t)`~['a/b']) !>((strings:arm (ga:arm v 'models'))))
  ==
++  test-de-op-lease
  =/  full=@t
    '{"ship":"~wex","lease":{"hash":"h7","key":"k","provider":"open","checked":"2026-09-19T22:05:00Z"}}'
  ;:  weld
    (expect !>((taken (de-op-lease:arm (jo full)))))
    (expect !>((refused (de-op-lease:arm (jo '{"ship":"~wex","lease":{}}')))))
    (expect !>((taken (de-op-drop-lease:arm (jo '{"ship":"~wex"}')))))
    (expect !>((refused (de-op-drop-lease:arm (jo '{}')))))
  ==
++  test-de-op-touch-lease
  =/  both=@t
    '{"ship":"~wex","usage_seen":10,"limit":20,"disabled":true,"checked":"2026-09-19T22:05:00Z","hash":"h9"}'
  =/  bare=@t  '{"ship":"~wex","usage_seen":10,"checked":"2026-09-19T22:05:00Z"}'
  =/  got  (de-op-touch-lease:arm (jo both))
  =/  thin  (de-op-touch-lease:arm (jo bare))
  ;:  weld
    (expect-eq !>(`(unit @ud)`[~ 20]) !>(?:(?=(%& -.got) limit.p.got ~)))
    (expect-eq !>(`(unit ?)`[~ &]) !>(?:(?=(%& -.got) disabled.p.got ~)))
    (expect-eq !>(`(unit @ud)`~) !>(?:(?=(%& -.thin) limit.p.thin `99)))
    (expect-eq !>(`(unit ?)`~) !>(?:(?=(%& -.thin) disabled.p.thin `&)))
    (expect-eq !>('h9') !>(?:(?=(%& -.got) hash.p.got '')))
    (expect-eq !>('') !>(?:(?=(%& -.thin) hash.p.thin 'x')))
    (expect !>((refused (de-op-touch-lease:arm (jo '{"ship":"~wex"}')))))
  ==
++  test-de-op-lease-error
  ;:  weld
    (expect !>((taken (de-op-lease-error:arm (jo '{"ship":"~wex","why":"not offered"}')))))
    (expect !>((taken (de-op-lease-error:arm (jo '{"ship":"~wex","why":""}')))))
    (expect !>((refused (de-op-lease-error:arm (jo '{"why":"x"}')))))
  ==
::  ==  compaction
::
::  three months of rows, two kinds, plus one row inside the window and
::  one credit summary written before charges alone folded. Only the
::  two old charges fold; the credits stay, refs and all.
::
++  old-rows
  ^-  (list [name=@ta =row:arm])
  :~  ['a' [%credit 100 0 '' 0 0 '' 'stub' 'r1' '' ~2026.1.5]]
      ['b' [%credit 50 0 '' 0 0 '' 'stub' 'r2' '' ~2026.1.20]]
      ['c' [%debit 30 20 'x' 1 2 'proxy' '' 'r3' '' ~2026.2.3]]
      ['d' [%debit 7 5 'y' 1 1 'proxy' '' 'r4' '' ~2026.3.9]]
      ['e' [%credit 9 0 '' 0 0 '' 'stub' 'compact-2025-12-credit' '' ~2025.12.1]]
      ['f' [%debit 1 1 'z' 0 0 'proxy' '' 'r5' '' ~2026.9.18]]
  ==
++  test-month-start
  ;:  weld
    (expect-eq !>(`@da`~2026.2.1) !>((month-start:arm ~2026.2.3..11.30.00)))
    (expect-eq !>('2026-02') !>((month-of:arm ~2026.2.3..11.30.00)))
    (expect-eq !>('2026-11') !>((month-of:arm ~2026.11.30)))
  ==
++  test-is-summary
  ;:  weld
    (expect !>((is-summary:arm 'compact-2026-01-credit')))
    (expect !>(!(is-summary:arm 'stub-n1')))
    (expect !>(!(is-summary:arm '')))
  ==
++  test-compact-fold
  =/  got  (compact-fold:arm old-rows ~2026.6.1)
  =/  refs=(list @t)  (turn fresh.got |=(r=row:arm ref.r))
  ;:  weld
    (expect-eq !>(`(list @t)`~['compact-2026-02-debit' 'compact-2026-03-debit']) !>(refs))
    (expect-eq !>(`(set @ta)`(silt ~['c' 'd'])) !>((silt stale.got)))
    (expect-eq !>(`@ud`30) !>(amount:(snag 0 fresh.got)))
    (expect-eq !>(`@ud`20) !>(cost:(snag 0 fresh.got)))
    (expect-eq !>('1 rows') !>(note:(snag 0 fresh.got)))
    (expect-eq !>(`@da`~2026.2.1) !>(at:(snag 0 fresh.got)))
  ==
::  a month's summary folds again with that month's newly old charges,
::  so the month converges to one row; a summary with nothing new beside
::  it is left alone, and so are two passes in a row
::
++  test-compact-fold-converges
  =/  rows=(list [name=@ta =row:arm])
    :~  ['s' [%debit 40 30 '' 0 0 '' '' 'compact-2026-02-debit' '3 rows' ~2026.2.1]]
        ['g' [%debit 5 4 'x' 1 1 'lease' '' 'lease-9' '' ~2026.2.27]]
        ['t' [%debit 8 6 '' 0 0 '' '' 'compact-2026-01-debit' '2 rows' ~2026.1.1]]
    ==
  =/  got  (compact-fold:arm rows ~2026.6.1)
  =/  again  (compact-fold:arm (weld (turn fresh.got |=(r=row:arm [`@ta`'n' r])) `(list [name=@ta =row:arm])`~[(snag 2 rows)]) ~2026.6.1)
  ;:  weld
    (expect-eq !>(`@ud`1) !>((lent fresh.got)))
    (expect-eq !>(`(set @ta)`(silt ~['s' 'g'])) !>((silt stale.got)))
    (expect-eq !>(`@ud`45) !>(amount:(snag 0 fresh.got)))
    (expect-eq !>('4 rows') !>(note:(snag 0 fresh.got)))
    (expect-eq !>(`@ud`0) !>((lent fresh.again)))
  ==
++  test-compact-fold-keeps-the-balance
  ::  a fold moves nothing: the sum over the summaries plus the rows it
  ::  left alone is the sum over everything
  =/  got  (compact-fold:arm old-rows ~2026.6.1)
  =/  all=(list row:arm)  (turn old-rows |=([n=@ta r=row:arm] r))
  =/  kept=(list row:arm)
    %+  murn  old-rows
    |=([n=@ta r=row:arm] ^-((unit row:arm) ?:((lien stale.got |=(x=@ta =(x n))) ~ `r)))
  %+  expect-eq
    !>((fold-balance:arm all))
  !>((fold-balance:arm (weld fresh.got kept)))
++  test-compact-fold-nothing-old
  =/  got  (compact-fold:arm old-rows ~2025.1.1)
  ;:  weld
    (expect-eq !>(`@ud`0) !>((lent fresh.got)))
    (expect-eq !>(`@ud`0) !>((lent stale.got)))
  ==
++  test-de-op-store-lease
  ;:  weld
    (expect !>((taken (de-op-store-lease:arm (jo '{"lease":{"key":"k"}}')))))
    (expect !>((taken (de-op-store-lease:arm (jo '{"lease":null}')))))
    (expect !>((taken (de-op-store-lease:arm (jo '{}')))))
    (expect !>((refused (de-op-store-lease:arm (jo '{"lease":"k"}')))))
  ==
::  ==  the report
::
++  report-rows
  ^-  (list row:arm)
  :~  [%credit 1.000.000 0 '' 0 0 '' 'stripe' 'cs_1' '' ~2026.9.10]
      [%credit 500.000 0 '' 0 0 '' 'btcpay' 'inv_1' '' ~2026.9.11]
      [%credit 200.000 0 '' 0 0 '' 'owner' 'owner-1' '' ~2026.9.12]
      [%credit 100.000 0 '' 0 0 '' 'stub' 'stub-n1' '' ~2026.9.13]
      [%debit 137 100 'stub/alpha' 10 5 'proxy' '' 'r1' '' ~2026.9.14]
      [%debit 200 150 'stub/beta' 20 10 'proxy' '' 'r2' '' ~2026.9.15]
      [%debit 130.000 100.000 'openrouter' 0 0 'lease' '' 'lease-1' '' ~2026.9.16]
      [%refund 50.000 0 '' 0 0 '' '' 'ref-1' '' ~2026.9.17]
      [%credit 9.000.000 0 '' 0 0 '' 'stripe' 'cs_old' '' ~2026.1.1]
      [%credit 7 0 '' 0 0 '' 'stub' 'compact-2026-01-credit' '3 rows' ~2026.2.1]
  ==
++  a-report  (report-add:arm *report:arm report-rows ~2026.9.1)
++  test-report-credits
  =/  j=json  (en-report:arm a-report 2 30)
  =/  c=json  (gj:arm j 'credits')
  ;:  weld
    (expect-eq !>(`@ud`1.000.000) !>((gn:arm c 'stripe')))
    (expect-eq !>(`@ud`500.000) !>((gn:arm c 'btcpay')))
    (expect-eq !>(`@ud`200.000) !>((gn:arm c 'owner')))
    (expect-eq !>(`@ud`100.000) !>((gn:arm c 'stub')))
    (expect-eq !>(`@ud`2) !>((gn:arm j 'accounts')))
    (expect-eq !>(`@ud`30) !>((gn:arm j 'days')))
  ==
++  test-report-charges
  =/  j=json  (en-report:arm a-report 1 30)
  ;:  weld
    (expect-eq !>(`@ud`130.337) !>((gn:arm j 'charged')))
    (expect-eq !>(`@ud`100.250) !>((gn:arm j 'cost')))
    (expect-eq !>(`@sd`--30.087) !>((gsd:arm j 'margin')))
    (expect-eq !>(`@ud`50.000) !>((gn:arm j 'refunds')))
    (expect-eq !>(`@ud`2) !>((gn:arm j 'requests')))
    (expect-eq !>(`@ud`30) !>((gn:arm j 'tokens_in')))
    (expect-eq !>(`@ud`15) !>((gn:arm j 'tokens_out')))
    (expect-eq !>(`@ud`130.000) !>((gn:arm j 'lease_spend')))
  ==
++  test-report-top-models
  =/  j=json  (en-report:arm a-report 1 30)
  =/  rows=(list json)  (ga:arm j 'top_models')
  ;:  weld
    (expect-eq !>(`@ud`3) !>((lent rows)))
    (expect-eq !>('openrouter') !>((gs:arm (snag 0 rows) 'model')))
    (expect-eq !>('stub/beta') !>((gs:arm (snag 1 rows) 'model')))
    (expect-eq !>(`@ud`0) !>((gn:arm (snag 0 rows) 'requests')))
    (expect-eq !>(`@ud`1) !>((gn:arm (snag 1 rows) 'requests')))
    (expect-eq !>(`@ud`150) !>((gn:arm (snag 1 rows) 'cost')))
  ==
::  a summary row written by a compaction counts by its kind, and the
::  rows outside the window count for nothing
::
++  test-report-window
  =/  wide  (report-add:arm *report:arm report-rows ~2026.1.1)
  =/  j=json  (en-report:arm wide 1 365)
  =/  c=json  (gj:arm j 'credits')
  ;:  weld
    (expect-eq !>(`@ud`10.000.000) !>((gn:arm c 'stripe')))
    (expect-eq !>(`@ud`100.007) !>((gn:arm c 'stub')))
  ==
::  ==  a checkout's phase, for the page that says it while it waits
::
::  the vendor's row wins over the op, which the client drops once
::  the row shows; an op not sent yet is queued; nothing is placing
::
++  test-checkout-phase
  =/  view=json
    (jo '{"checkouts":{"n1":{"status":"pending","url":"https://pay/x","note":""},"n2":{"status":"refused","note":"plan: unknown"}}}')
  =/  client=json
    (jo '{"ops":{"n1":{"sent":true},"n3":{"sent":false},"n4":{"sent":true}}}')
  =/  ph  |=(n=@t (gs:arm (checkout-phase:arm view client n) 'phase'))
  ;:  weld
    (expect-eq !>('answered') !>((ph 'n1')))
    (expect-eq !>('https://pay/x') !>((gs:arm (checkout-phase:arm view client 'n1') 'url')))
    (expect-eq !>('refused') !>((gs:arm (checkout-phase:arm view client 'n2') 'status')))
    (expect-eq !>('plan: unknown') !>((gs:arm (checkout-phase:arm view client 'n2') 'note')))
    (expect-eq !>('queued') !>((ph 'n3')))
    (expect-eq !>('sent') !>((ph 'n4')))
    (expect-eq !>('placing') !>((ph 'n5')))
    (expect-eq !>('placing') !>((gs:arm (checkout-phase:arm ~ ~ 'n1') 'phase')))
  ==
::  ==  the AI a vendor drives
::
::  tiers name models, features name tiers, a blank drops either, and a
::  feature naming a tier with no model is refused
::
++  test-de-suggestion
  =/  ok  (de-suggestion:arm (jo '{"tiers":{"frontier":"a/b","zdr":"c/d","private":""},"features":{"catch_up":"zdr","assistant":"frontier","orrery_mail":""}}'))
  ;:  weld
    (expect-eq !>(%.y) !>(?=(%& -.ok)))
    (expect-eq !>(`(unit @t)``'zdr') !>(?.(?=(%& -.ok) ~ (~(get by features.p.ok) 'catch_up'))))
    (expect-eq !>(`(unit @t)`~) !>(?.(?=(%& -.ok) ~ (~(get by tiers.p.ok) 'private'))))
    (expect-eq !>(`(unit @t)`~) !>(?.(?=(%& -.ok) ~ (~(get by features.p.ok) 'orrery_mail'))))
    %-  expect-eq
    :-  !>('tiers: an object of tier to model id')
    !>((why (de-suggestion:arm (jo '{"features":{}}'))))
    %-  expect-eq
    :-  !>('tier huge: frontier, decision, zdr, private or transcription')
    !>((why (de-suggestion:arm (jo '{"tiers":{"huge":"x"}}'))))
    %-  expect-eq
    :-  !>('features.assistant: tier zdr has no model')
    !>((why (de-suggestion:arm (jo '{"tiers":{"frontier":"a/b"},"features":{"assistant":"zdr"}}'))))
    %-  expect-eq
    :-  !>('feature Bad: 1 to 64 of a-z, 0-9, _ and -')
    !>((why (de-suggestion:arm (jo '{"tiers":{"frontier":"a/b"},"features":{"Bad":"frontier"}}'))))
  ==
::  an app reads .models: each feature's model through its tier, and
::  default the frontier model, so version 18's readers keep working
::
++  test-en-suggestion
  =/  s=suggestion:arm  [(my ~[['frontier' 'a/b'] ['zdr' 'c/d']]) (my ~[['catch_up' 'zdr'] ['orrery_generator' 'frontier']])]
  =/  j=json  (en-suggestion:arm 5 s)
  =/  ms=json  (gj:arm j 'models')
  ;:  weld
    (expect-eq !>(`@ud`5) !>((gn:arm j 'rev')))
    (expect-eq !>('c/d') !>((gs:arm ms 'catch_up')))
    (expect-eq !>('a/b') !>((gs:arm ms 'orrery_generator')))
    (expect-eq !>('a/b') !>((gs:arm ms 'default')))
    (expect-eq !>('zdr') !>((gs:arm (gj:arm j 'features') 'catch_up')))
    (expect-eq !>(`(each suggestion:arm @t)`[%& s]) !>((de-suggestion:arm j)))
  ==
++  test-unsold
  =/  sold=(set @t)  (sy ~['a/b' 'c/d'])
  ;:  weld
    (expect-eq !>('') !>((unsold:arm (my ~[['default' 'a/b'] ['assistant' 'c/d']]) sold)))
    (expect-eq !>('x/y') !>((unsold:arm (my ~[['default' 'x/y']]) sold)))
    (expect-eq !>('') !>((unsold:arm ~ sold)))
  ==
::  Talon's dictation is mapped like any feature, on any tier: its
::  tier's model when mapped, and nothing when not, which Talon reads
::  as the customer's own assistant model, never as default
::
++  test-dictation-feature
  =/  tiers=(map @t @t)  (my ~[['frontier' 'f/1'] ['zdr' 'z/1']])
  =/  front  (de-features:arm ~[['dictation' s+'frontier']] tiers)
  =/  zdr    (de-features:arm ~[['dictation' s+'zdr']] tiers)
  ;:  weld
    %-  expect-eq
    :-  !>(`(unit @t)``'frontier')
    !>(?.(?=(%& -.front) ~ (~(get by p.front) 'dictation')))
    %-  expect-eq
    :-  !>(`(unit @t)``'zdr')
    !>(?.(?=(%& -.zdr) ~ (~(get by p.zdr) 'dictation')))
    %-  expect-eq
    :-  !>(`(unit @t)``'f/1')
    !>((~(get by (resolve:arm [tiers (my ~[['dictation' 'frontier']])])) 'dictation'))
    %-  expect-eq
    :-  !>(`(unit @t)`~)
    !>((~(get by (resolve:arm [tiers ~])) 'dictation'))
  ==
::  only a feature naming a tier counts toward the 32: the page sends a
::  blank for every feature it shows
::
++  test-features-cap
  =/  tiers=(map @t @t)  (my ~[['frontier' 'f/1']])
  =/  named=(list [@t json])
    (turn (gulf 1 32) |=(i=@ud [(crip (weld "f" (a-co:co i))) s+'frontier']))
  =/  ok  (de-features:arm [['blank' s+''] named] tiers)
  ;:  weld
    (expect-eq !>(%.y) !>(?=(%& -.ok)))
    %-  expect-eq
    :-  !>('features: 32 at most')
    !>((why (de-features:arm [['f33' s+'frontier'] named] tiers)))
  ==
::  the transcription tier names the speech to text model, which rides
::  in .models beside default; no feature may map onto it or take its
::  name
::
++  test-transcription-tier
  =/  tiers=(map @t @t)  (my ~[['frontier' 'f/1'] ['transcription' 'w/1']])
  ;:  weld
    %-  expect-eq
    :-  !>(`(unit @t)``'w/1')
    !>((~(get by (resolve:arm [tiers ~])) 'transcription'))
    %-  expect-eq
    :-  !>(`(unit @t)``'f/1')
    !>((~(get by (resolve:arm [tiers ~])) 'default'))
    %-  expect-eq
    :-  !>(`(unit @t)`~)
    !>((~(get by (resolve:arm [(my ~[['frontier' 'f/1']]) ~])) 'transcription'))
    %-  expect-eq
    :-  !>('features.assistant: the transcription tier is for speech to text, not a feature')
    !>((why (de-features:arm ~[['assistant' s+'transcription']] tiers)))
    %-  expect-eq
    :-  !>('features.transcription: the transcription tier is for speech to text, not a feature')
    !>((why (de-features:arm ~[['transcription' s+'frontier']] tiers)))
  ==
::  an import tags the provider's rows OpenRouter lists for
::  transcription, once, and leaves every other row alone
::
++  test-with-transcription
  =/  w=model-row:arm  ['or/whisper' 'or' 'or/whisper' 0 0 0 0 | ~]
  =/  c=model-row:arm  ['or/chat' 'or' 'or/chat' 0 0 0 0 | ~['zdr']]
  =/  o=model-row:arm  ['x/whisper' 'other' 'or/whisper' 0 0 0 0 | ~]
  =/  out  (with-transcription:arm ~[w c o] 'or' (sy ~['or/whisper']))
  ;:  weld
    (expect-eq !>(~['transcription']) !>(tags:(snag 0 out)))
    (expect-eq !>(~['zdr']) !>(tags:(snag 1 out)))
    (expect-eq !>(`(list @t)`~) !>(tags:(snag 2 out)))
    (expect-eq !>(~['transcription']) !>(tags:(snag 0 (with-transcription:arm out 'or' (sy ~['or/whisper'])))))
    (expect-eq !>(%.y) !>((is-transcription:arm (snag 0 out))))
    (expect-eq !>(%.n) !>((is-transcription:arm c)))
  ==
::  ==  Brave search, on the vendor's key
::
::  only the two searches the apps make pass, and every name and value
::  is encoded twice for the ship's HTTP client
::
++  test-brave
  ;:  weld
    (expect-eq !>(%.y) !>((brave-path-ok:arm ~['res' 'v1' 'web' 'search'])))
    (expect-eq !>(%.y) !>((brave-path-ok:arm ~['res' 'v1' 'local' 'place_search'])))
    (expect-eq !>(%.n) !>((brave-path-ok:arm ~['res' 'v1' 'news' 'search'])))
    (expect-eq !>(%.n) !>((brave-path-ok:arm ~)))
    %-  expect-eq
    :-  !>('https://b/res/v1/web/search?q=a%2520b&count=3')
    !>((brave-url:arm 'https://b' ~['res' 'v1' 'web' 'search'] ~[['q' 'a b'] ['count' '3']]))
    %-  expect-eq
    :-  !>('https://b/res/v1/web/search')
    !>((brave-url:arm 'https://b' ~['res' 'v1' 'web' 'search'] ~))
  ==
::  a search costs the vendor Brave's list price until it sets its own,
::  and a cost set to nothing makes searches free
::
++  test-brave-cost
  ;:  weld
    (expect-eq !>(`@ud`5.000) !>((brave-cost:arm (jo '{"key":"k"}'))))
    (expect-eq !>(`@ud`3.000) !>((brave-cost:arm (jo '{"key":"k","cost":3000}'))))
    (expect-eq !>(`@ud`0) !>((brave-cost:arm (jo '{"cost":0}'))))
    (expect-eq !>(`@ud`5.000) !>((brave-cost:arm ~)))
  ==
::  ==  ZDR tags from OpenRouter's list
::
::  the import tags zdr exactly the rows whose upstream model has a ZDR
::  endpoint: a stale hand tag goes, a new row gets one, other tags and
::  other providers stay
::
++  test-with-zdr
  =/  rows=(list model-row:arm)
    :~  ['a/x' 'or' 'a/x' 1 1 1 1 & ~['fast']]
        ['a/y' 'or' 'a/y' 1 1 1 1 | ~['zdr']]
        ['a/y:batch' 'or' 'a/y:batch' 1 1 1 1 | ~]
        ['b/z' 'other' 'b/z' 1 1 1 1 & ~['zdr']]
    ==
  =/  ids=(set @t)
    (zdr-ids:arm (need (de:json:html '{"data":[{"model_id":"a/x"},{"model_id":"a/x"},{"model_id":"q/r"},{"name":"no id"}]}')))
  =/  got  (with-zdr:arm rows 'or' ids)
  ;:  weld
    (expect-eq !>((silt `(list @t)`~['a/x' 'q/r'])) !>(ids))
    (expect-eq !>(`(list @t)`~['fast' 'zdr']) !>(tags:(snag 0 got)))
    (expect-eq !>(`(list @t)`~) !>(tags:(snag 1 got)))
    (expect-eq !>(`(list @t)`~) !>(tags:(snag 2 got)))
    (expect-eq !>(`(list @t)`~['zdr']) !>(tags:(snag 3 got)))
  ==
::  ==  usage by day, for the Data view
::
::  one row a day over the window, oldest first, zeros for a quiet day;
::  credits apart from spend, refunds and older rows left out; the cost
::  only for the vendor; a total per model, most spent first
::
++  test-daily-usage
  =/  now=@da  ~2026.10.9..12.00.00
  =/  rows=(list row:arm)
    :~  [%debit 1.000 400 'a/x' 10 20 'proxy' '' '' '' ~2026.10.9..08.00.00]
        [%debit 2.000 800 'a/x' 5 5 'proxy' '' '' '' ~2026.10.8..23.00.00]
        [%debit 7.000 3.000 'b/y' 1 1 'proxy' '' '' '' ~2026.10.9..09.30.00]
        [%credit 5.000.000 0 '' 0 0 '' 'stripe' '' '' ~2026.10.9..09.00.00]
        [%debit 9.000 0 'old' 0 0 'proxy' '' '' '' ~2026.10.1..00.00.00]
        [%refund 1 0 '' 0 0 '' '' '' '' ~2026.10.9..10.00.00]
    ==
  =/  j  (daily-usage:arm rows now 3 |)
  =/  v  (daily-usage:arm rows now 3 &)
  =/  series=(list json)  (ga:arm j 'series')
  =/  last=json  (rear series)
  =/  models=(list json)  (ga:arm j 'models')
  ;:  weld
    (expect-eq !>('2026-10-07') !>((gs:arm j 'from')))
    (expect-eq !>(3) !>((lent series)))
    (expect-eq !>(`@ud`0) !>((gn:arm (snag 0 series) 'spent')))
    (expect-eq !>(`@ud`2.000) !>((gn:arm (snag 1 series) 'spent')))
    (expect-eq !>(`@ud`8.000) !>((gn:arm last 'spent')))
    (expect-eq !>(`@ud`2) !>((gn:arm last 'requests')))
    (expect-eq !>(`@ud`5.000.000) !>((gn:arm last 'credited')))
    (expect-eq !>(`json`~) !>((gj:arm last 'cost')))
    (expect-eq !>(`@ud`3.400) !>((gn:arm (rear (ga:arm v 'series')) 'cost')))
    (expect-eq !>('b/y') !>((gs:arm (snag 0 models) 'model')))
    (expect-eq !>(`@ud`2) !>((gn:arm (snag 1 models) 'requests')))
    (expect-eq !>(2) !>((lent models)))
  ==
::  ==  a feature only the zdr tier may run
::
::  Orrery's browsing reader may be mapped to the zdr tier and no other,
::  and left unmapped it takes the zdr model rather than the default
::
++  test-zdr-only
  =/  tiers=(map @t @t)  (my ~[['frontier' 'f/1'] ['zdr' 'z/1']])
  =/  bad  (de-features:arm ~[['orrery_browsing' s+'frontier']] tiers)
  =/  ok   (de-features:arm ~[['orrery_browsing' s+'zdr']] tiers)
  ;:  weld
    (expect-eq !>(%.n) !>(?=(%& -.bad)))
    (expect-eq !>(%.y) !>(?=(%& -.ok)))
    %-  expect-eq
    :-  !>(`(unit @t)``'z/1')
    !>((~(get by (resolve:arm [tiers ~])) 'orrery_browsing'))
    %-  expect-eq
    :-  !>(`(unit @t)`~)
    !>((~(get by (resolve:arm [(my ~[['frontier' 'f/1']]) ~])) 'orrery_browsing'))
    %-  expect-eq
    :-  !>(`(unit @t)``'f/1')
    !>((~(get by (resolve:arm [tiers ~])) 'default'))
  ==
::  ==  reins provider and helpers
::
++  test-de-provider-reins
  =/  ok   (de-provider:arm (jo '{"id":"reins","name":"Reins","kind":"reins","base_url":"https://ignored","api_key":"secret"}'))
  =/  pin  (de-provider:arm (jo '{"id":"r2","kind":"reins","host":"  ~syx  ","account":"personal"}'))
  =/  bad  (de-provider:arm (jo '{"id":"r3","kind":"reins","host":"not-a-ship"}'))
  =/  long-acct=@t  (crip (reap 65 'a'))
  =/  bad-acct  (de-provider:arm (pairs:enjs:format ~[['id' s+'r4'] ['kind' s+'reins'] ['account' s+long-acct]]))
  =/  enc  ?:(?=(%& -.pin) (en-provider-masked:arm p.pin) ~)
  ;:  weld
    (expect !>(?=(%& -.ok)))
    (expect-eq !>('') !>(?:(?=(%& -.ok) base-url.p.ok 'x')))
    (expect-eq !>('') !>(?:(?=(%& -.ok) api-key.p.ok 'x')))
    (expect-eq !>(%reins) !>(?:(?=(%& -.ok) kind.p.ok %openrouter)))
    (expect !>(?=(%& -.pin)))
    (expect-eq !>('~syx') !>((gs:arm enc 'host')))
    (expect-eq !>('personal') !>((gs:arm enc 'account')))
    (expect !>(?=(%| -.bad)))
    (expect-eq !>('host: a ship name such as ~zod, or blank') !>(?:(?=(%| -.bad) p.bad '')))
    (expect !>(?=(%| -.bad-acct)))
    (expect-eq !>('account: at most 64 bytes') !>(?:(?=(%| -.bad-acct) p.bad-acct '')))
  ==
++  test-reins-candidate-hosts
  =/  disp=json
    %-  jo
    '{"machines":[{"ship":"~zod"},{"ship":"~nec"}],"projects":[{"held":[{"ship":"~nec"}]}],"defaults":{"":{"host":"~bus"}},"hermes":[]}'
  =/  devs=json
    %-  jo
    '{"self":{"ship":"~syx","state":"active"},"devices":[{"ship":"~bus","state":"paused","online":true},{"ship":"~wet","state":"active","online":true},{"ship":"~mar","state":"active","online":false},{"ship":"~dev","state":"active","online":true,"harness":"down"}]}'
  =/  auto  (reins-candidate-hosts:arm '' disp devs)
  =/  pin   (reins-candidate-hosts:arm '~nec' disp devs)
  ;:  weld
    ::  held (~nec, ~bus), offline (~mar) and down-harness (~dev) are skipped
    (expect-eq !>(`(list @p)`~[~zod ~syx ~wet]) !>(auto))
    (expect-eq !>(`(list @p)`~[~nec]) !>(pin))
  ==
++  test-reins-import-and-filter
  =/  inv1=json
    %-  jo
    '{"harness":"up","agents":[{"id":"claude-code","name":"Claude Code","meta":"{\\"features\\":[\\"general\\",\\"inference\\"],\\"accounts\\":[\\"personal\\"],\\"models\\":[{\\"id\\":\\"claude-opus-5-5\\",\\"label\\":\\"Opus 5.5\\"},{\\"id\\":\\"default\\",\\"label\\":\\"Default\\"}]}"},{"id":"antigravity","name":"Antigravity","meta":"{\\"signedIn\\":true}"},{"id":"hermes","name":"Hermes","meta":"{}"},{"id":"echo","name":"Echo","meta":"{\\"features\\":[\\"inference\\"]}"},{"id":"reclaim","name":"Free up space","meta":"{\\"features\\":[\\"inference\\"]}"},{"id":"drain-scan","name":"Drain check","meta":"{}"},{"id":"harness-config","name":"Harness settings","meta":"{}"}]}'
  =/  inv-old=json
    %-  jo
    '{"harness":"up","agents":[{"id":"claude-code","name":"Claude Code","meta":"{\\"features\\":[\\"general\\"],\\"models\\":[{\\"id\\":\\"claude-opus-5-5\\",\\"label\\":\\"Opus 5.5\\"}]}"}]}'
  =/  inv2=json
    %-  jo
    '{"harness":"up","agents":[{"id":"claude-code","name":"Claude Code","meta":"{\\"features\\":[\\"inference\\"],\\"models\\":[{\\"id\\":\\"claude-opus-5-5\\",\\"label\\":\\"Opus 5.5\\"}]}"},{"id":"antigravity","name":"Antigravity","meta":"{\\"features\\":[\\"inference\\"],\\"signedIn\\":true,\\"models\\":[{\\"id\\":\\"gemini-4-neon-high\\",\\"label\\":\\"Gemini 4 Neon\\"}]}"}]}'
  =/  down=json  (jo '{"harness":"down","agents":[{"id":"claude-code","name":"Claude Code","meta":"{\\"features\\":[\\"inference\\"]}"}]}')
  =/  rows  (reins-import-rows:arm 'reins' ~[inv1 inv-old inv2 down])
  =/  ids=(list @t)  (turn rows |=(r=model-row:arm id.r))
  ;:  weld
    ::  only agents advertising features:["inference"] are imported:
    ::  claude-code/claude-opus-5-5, claude-code/default, antigravity/gemini-4-neon-high (3 total)
    (expect-eq !>(3) !>((lent rows)))
    (expect !>((lien ids |=(i=@t =('claude-code/claude-opus-5-5' i)))))
    (expect !>((lien ids |=(i=@t =('claude-code/default' i)))))
    (expect !>((lien ids |=(i=@t =('antigravity/gemini-4-neon-high' i)))))
    ::  agents without inference feature (hermes, older claude-code, older antigravity) and non-chat agents are excluded
    (expect !>(!(lien ids |=(i=@t =('hermes/default' i)))))
    (expect !>(!(lien ids |=(i=@t =('echo/default' i)))))
    (expect !>(!(lien ids |=(i=@t =('reclaim/default' i)))))
    (expect-eq !>(0) !>((lent (reins-import-rows:arm 'reins' ~[inv-old]))))
    ::  signed-out antigravity is omitted even with inference feature
    =/  out=json  (jo '{"harness":"up","agents":[{"id":"antigravity","name":"Antigravity","meta":"{\\"features\\":[\\"inference\\"],\\"signedIn\\":false}"}]}')
    (expect-eq !>(0) !>((lent (reins-import-rows:arm 'reins' ~[out]))))
    ::  host account matching checks meta.accounts
    (expect !>((reins-host-has-account:arm %claude-code 'personal' inv1)))
    (expect !>(!(reins-host-has-account:arm %claude-code 'work' inv1)))
    (expect !>((reins-host-has-account:arm %claude-code '' inv1)))
  ==
++  test-reins-parse-upstream
  ;:  weld
    (expect-eq !>(`(unit [@ta @t])``[%claude-code 'claude-opus-5-5']) !>((reins-parse-upstream:arm 'claude-code/claude-opus-5-5')))
    (expect-eq !>(`(unit [@ta @t])``[%antigravity 'gemini-4-neon-high']) !>((reins-parse-upstream:arm 'antigravity/gemini-4-neon-high')))
    (expect-eq !>(`(unit [@ta @t])``[%hermes 'default']) !>((reins-parse-upstream:arm 'hermes')))
    (expect-eq !>(`(unit [@ta @t])``[%claude-code 'claude-sonnet-5-5']) !>((reins-parse-upstream:arm 'claude-sonnet-5-5')))
    (expect-eq !>(`(unit [@ta @t])``[%claude-code 'default']) !>((reins-parse-upstream:arm 'default')))
    (expect-eq !>(`(unit [@ta @t])`~) !>((reins-parse-upstream:arm 'shell')))
    (expect-eq !>(`(unit [@ta @t])`~) !>((reins-parse-upstream:arm 'reclaim')))
    (expect-eq !>(`(unit [@ta @t])`~) !>((reins-parse-upstream:arm 'shell/bash')))
    (expect-eq !>(`(unit [@ta @t])`~) !>((reins-parse-upstream:arm 'reclaim/default')))
    (expect-eq !>(`(unit [@ta @t])`~) !>((reins-parse-upstream:arm '')))
  ==
++  test-reins-start-opts
  =/  o1  (jo (reins-start-opts:arm 'default' ''))
  =/  o2  (jo (reins-start-opts:arm 'claude-opus-5-5' 'personal'))
  ;:  weld
    (expect-eq !>(%.y) !>((gb:arm o1 'inference')))
    (expect-eq !>(%.y) !>((gb:arm o1 'review')))
    (expect-eq !>('default') !>((gs:arm o1 'permissionMode')))
    (expect !>(!(has-key:arm o1 'model')))
    (expect !>(!(has-key:arm o1 'account')))
    (expect-eq !>('claude-opus-5-5') !>((gs:arm o2 'model')))
    (expect-eq !>('personal') !>((gs:arm o2 'account')))
  ==
++  test-reins-chat-prompt-and-req-why
  =/  one
    %-  reins-chat-prompt:arm
    (jo '{"messages":[{"role":"system","content":"Be brief."},{"role":"user","content":"Hello"}]}')
  =/  multi-j=json
    (jo '{"response_format":{"type":"json_object"},"messages":[{"role":"user","content":[{"type":"text","text":"Describe"},{"type":"image_url","image_url":{"url":"data:image/png;charset=utf-8;base64,AAAA"}}]},{"role":"assistant","content":"Sure"},{"role":"user","content":"Go"}]}')
  =/  multi  (reins-chat-prompt:arm multi-j)
  =/  with-tools  (jo '{"tools":[{"type":"function","function":{"name":"f"}}],"messages":[{"role":"user","content":"Hi"}]}')
  =/  with-funcs  (jo '{"functions":[{"name":"f"}],"messages":[{"role":"user","content":"Hi"}]}')
  =/  with-url-img  (jo '{"messages":[{"role":"user","content":[{"type":"image_url","image_url":{"url":"https://example.com/a.png"}}]}]}')
  ;:  weld
    (expect !>(?=(^ (find "Be brief." (trip text.one)))))
    (expect !>(?=(^ (find "Hello" (trip text.one)))))
    (expect-eq !>(0) !>((lent images.one)))
    (expect !>(?=(^ (find "User: Describe" (trip text.multi)))))
    (expect !>(?=(^ (find "Assistant: Sure" (trip text.multi)))))
    (expect !>(?=(^ (find "valid JSON only" (trip text.multi)))))
    (expect-eq !>(1) !>((lent images.multi)))
    (expect-eq !>([mime='image/png' data='AAAA']) !>((snag 0 images.multi)))
    (expect-eq !>(`(unit @t)`~) !>((reins-req-why:arm multi-j)))
    (expect-eq !>(`(unit @t)``'tools: not supported on a reins provider') !>((reins-req-why:arm with-tools)))
    (expect-eq !>(`(unit @t)``'tools: not supported on a reins provider') !>((reins-req-why:arm with-funcs)))
    (expect !>(?=(^ (reins-req-why:arm with-url-img))))
    (expect !>((reins-gone-err:arm '%no-such-session')))
    (expect !>((reins-gone-err:arm 'no agent reins running here')))
    (expect !>(!(reins-gone-err:arm '%session-live')))
  ==
++  test-reins-fold-and-wrap
  =/  p1=json
    %-  jo
    '[{"seq":0,"event":{"type":"output","content":"{\\"turn\\":\\"idle\\"}"}},{"seq":1,"event":{"type":"output","content":"{\\"turn\\":\\"working\\"}"}},{"seq":2,"event":{"type":"permission-request","reqId":"r1"}},{"seq":3,"event":{"type":"output","content":"{\\"text\\":\\"Part one\\"}"}}]'
  =/  f1  (reins-fold-log:arm p1 0 '' | 0 0)
  =/  p2=json
    %-  jo
    '[{"seq":4,"event":{"type":"output","content":"{\\"text\\":\\"Part two\\"}"}},{"seq":5,"event":{"type":"output","content":"{\\"usage\\":{\\"inputTokens\\":120,\\"outputTokens\\":30}}"}},{"seq":6,"event":{"type":"output","content":"{\\"turn\\":\\"idle\\"}"}}]'
  =/  f2  (reins-fold-log:arm p2 next-seq.f1 text.f1 saw-work.f1 in.f1 out.f1)
  =/  wrapped=@t  (reins-wrap-chat-resp:arm 'reins-1' 'claude-code/claude-opus-5-5' 1.700.000.000 text.f2 in.f2 out.f2)
  =/  usg  (read-usage:arm wrapped)
  =/  fail-turn  (reins-fold-log:arm (jo '[{"seq":0,"event":{"type":"status","status":"running","detail":"turn failed: bad auth"}}]') 0 '' | 0 0)
  =/  fail-kill  (reins-fold-log:arm (jo '[{"seq":0,"event":{"type":"status","status":"killed","detail":""}}]') 0 '' | 0 0)
  =/  fail-orph  (reins-fold-log:arm (jo '[{"seq":0,"event":{"type":"status","status":"orphaned","detail":"gone"}}]') 0 '' | 0 0)
  =/  fail-cap   (reins-fold-log:arm (jo '[{"seq":0,"event":{"type":"output","content":"{\\"action\\":\\"override-cap\\",\\"note\\":\\"cap hit\\"}"}}]') 0 '' | 0 0)
  ;:  weld
    ::  idle before any work does not terminate early
    (expect-eq !>(%.n) !>(done.f1))
    (expect-eq !>(4) !>(next-seq.f1))
    (expect-eq !>(`(list @t)`~['r1']) !>(perm-ids.f1))
    ::  second page finishes and merges text and usage
    (expect-eq !>(7) !>(next-seq.f2))
    (expect-eq !>('Part one\0a\0aPart two') !>(text.f2))
    (expect-eq !>(%.y) !>(done.f2))
    (expect-eq !>(`(unit @t)`~) !>(failed.f2))
    (expect-eq !>(`(unit [in=@ud out=@ud])``[120 30]) !>(usg))
    ::  terminal error states
    (expect-eq !>(`(unit @t)``'turn failed: bad auth') !>(failed.fail-turn))
    (expect-eq !>(`(unit @t)``'killed') !>(failed.fail-kill))
    (expect-eq !>(`(unit @t)``'gone') !>(failed.fail-orph))
    (expect-eq !>(`(unit @t)``'cap hit') !>(failed.fail-cap))
  ==
++  test-strip-reins-suggested
  =/  sug=json
    %-  en-suggestion:arm
    :-  3
    :-  (my ~[['frontier' 'claude-code/claude-opus-5-5'] ['zdr' 'or/zdr-1']])
    (my ~[['assistant' 'frontier'] ['orrery_browsing' 'zdr']])
  =/  stripped=json  (strip-reins-suggested:arm sug (sy ~['claude-code/claude-opus-5-5']))
  ;:  weld
    (expect-eq !>('') !>((gs:arm (gj:arm stripped 'tiers') 'frontier')))
    (expect-eq !>('or/zdr-1') !>((gs:arm (gj:arm stripped 'tiers') 'zdr')))
    (expect-eq !>('') !>((gs:arm (gj:arm stripped 'features') 'assistant')))
    (expect-eq !>('zdr') !>((gs:arm (gj:arm stripped 'features') 'orrery_browsing')))
    (expect-eq !>('') !>((gs:arm (gj:arm stripped 'models') 'default')))
    (expect-eq !>('or/zdr-1') !>((gs:arm (gj:arm stripped 'models') 'orrery_browsing')))
  ==
++  test-host-billing-url-and-merge
  =/  ok1  (de-host-billing:arm (jo '{"url":"https://join.infinitum.systems/api/armillary/topup","token":"tok_secret_1234","card_hint":"Visa 4242"}'))
  =/  hb1=host-billing:arm  ?:(?=(%& -.ok1) p.ok1 empty-host-billing:arm)
  ::  keep secret when URL is unchanged and token is blank
  =/  upd-same-j=json  (jo '{"url":"https://join.infinitum.systems/api/armillary/topup","token":"","card_hint":"Visa 9999"}')
  =/  upd-same  (de-host-billing:arm upd-same-j)
  =/  m-same=host-billing:arm
    (merge-host-billing:arm ?:(?=(%& -.upd-same) p.upd-same empty-host-billing:arm) upd-same-j hb1)
  ::  round-tripping masked token on same URL preserves stored secret
  =/  upd-mask-j=json  (jo '{"url":"https://join.infinitum.systems/api/armillary/topup","token":"••••1234","enabled":false}')
  =/  upd-mask  (de-host-billing:arm upd-mask-j)
  =/  m-mask=host-billing:arm
    (merge-host-billing:arm ?:(?=(%& -.upd-mask) p.upd-mask empty-host-billing:arm) upd-mask-j hb1)
  ::  omitting enabled on same URL preserves disabled state
  =/  upd-keep-dis-j=json  (jo '{"url":"https://join.infinitum.systems/api/armillary/topup","card_hint":"MC 1111"}')
  =/  upd-keep-dis  (de-host-billing:arm upd-keep-dis-j)
  =/  m-keep-dis=host-billing:arm
    (merge-host-billing:arm ?:(?=(%& -.upd-keep-dis) p.upd-keep-dis empty-host-billing:arm) upd-keep-dis-j m-mask)
  ::  clear secret when URL changes and no new token is given
  =/  upd-diff-j=json  (jo '{"url":"https://evil.example/steal","token":""}')
  =/  upd-diff  (de-host-billing:arm upd-diff-j)
  =/  m-diff=host-billing:arm
    (merge-host-billing:arm ?:(?=(%& -.upd-diff) p.upd-diff empty-host-billing:arm) upd-diff-j hb1)
  ::  explicit null clears secret even on same URL
  =/  upd-null-j=json  (jo '{"url":"https://join.infinitum.systems/api/armillary/topup","token":null}')
  =/  upd-null  (de-host-billing:arm upd-null-j)
  =/  m-null=host-billing:arm
    (merge-host-billing:arm ?:(?=(%& -.upd-null) p.upd-null empty-host-billing:arm) upd-null-j hb1)
  ::  reject token containing newline or space (header injection)
  =/  bad-tok  (de-host-billing:arm (jo '{"url":"https://join.infinitum.systems/topup","token":"abc\\r\\nX-Bad: 1"}'))
  =/  pub=json  (en-host-billing-public:arm hb1)
  ;:  weld
    (expect !>((safe-billing-url:arm 'https://join.infinitum.systems/api/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'http://127.0.0.1:4100/topup' 500)))
    (expect !>((safe-billing-url-mode:arm 'http://127.0.0.1:4100/topup' 500 &)))
    (expect !>((safe-billing-url-mode:arm 'http://localhost:8080/topup' 500 &)))
    (expect !>((safe-billing-url-mode:arm 'http://[::1]:8080/topup' 500 &)))
    (expect !>(!(safe-billing-url-mode:arm 'http://localhost:x@evil.com/topup' 500 &)))
    (expect !>(!(safe-billing-url-mode:arm 'http://localhost:abc/topup' 500 &)))
    (expect !>(!(safe-billing-url:arm 'https://user@evil.com/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'https://169.254.169.254/latest' 500)))
    (expect !>(!(safe-billing-url:arm 'https://10.0.0.1/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'https://localhost/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'https://2130706433/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'https://0x7f.0.0.1/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'https://0xa9.0xfe.0xa9.0xfe/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'https://127.1.0x1/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'https://localhost.localdomain/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'https://[::ffff:169.254.169.254]/x' 500)))
    (expect !>(!(safe-billing-url:arm 'https://metadata.google.internal/x' 500)))
    (expect !>(!(safe-billing-url:arm 'http://localhost.evil.com/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'http://join.infinitum.systems/topup' 500)))
    (expect !>(!(safe-billing-url:arm 'javascript:alert(1)' 500)))
    (expect !>(!(safe-billing-url:arm 'https://bad url/x' 500)))
    (expect !>(!(safe-https-url:arm 'http://localhost:8080/act' 500)))
    (expect !>((taken ok1)))
    (expect !>((refused bad-tok)))
    (expect !>((host-billing-linked:arm hb1)))
    (expect-eq !>('infinitum') !>(provider.hb1))
    (expect-eq !>('Infinitum Systems') !>(label.hb1))
    (expect-eq !>('tok_secret_1234') !>(token.m-same))
    (expect-eq !>('Visa 9999') !>(card-hint.m-same))
    (expect-eq !>('tok_secret_1234') !>(token.m-mask))
    (expect-eq !>(%.n) !>(enabled.m-mask))
    (expect-eq !>(%.n) !>(enabled.m-keep-dis))
    (expect-eq !>('') !>(token.m-diff))
    (expect !>(!(host-billing-linked:arm m-diff)))
    (expect-eq !>('') !>(token.m-null))
    ::  public view masks secret and never leaks cleartext
    (expect-eq !>(%.y) !>((gb:arm pub 'linked')))
    (expect-eq !>(%.y) !>((gb:arm pub 'token_set')))
    (expect-eq !>('••••1234') !>((gs:arm pub 'token')))
  ==
++  test-format-usd-and-usage-summary
  =/  hb=host-billing:arm  ['infinitum' 'https://join.infinitum.systems/api/topup' 'tok_1234' 'Infinitum Systems' 'Visa 4242' &]
  =/  vw=json
    %-  jo
    '{"balance":3500000,"fetched":"2026-09-19T22:00:00Z","lease":{"usage":500000,"limit":3500000,"disabled":false,"key":"sk-secret-must-not-leak","hash":"h1"},"ledger":[{"kind":"credit","amount":50000000,"at":"2026-01-01T00:00:00Z"},{"kind":"debit","amount":1500000,"in":1000,"out":500,"at":"2026-09-19T20:00:00Z"}]}'
  =/  sum=json  (usage-summary:arm ~zod '~nisfeb' | vw hb 5.000.000 t0)
  =/  g=json    (gj:arm sum 'gauge')
  =/  tp=json   (gj:arm sum 'topup')
  =/  ls=json   (gj:arm sum 'lease')
  =/  low-vw=json  (jo '{"balance":500000,"ledger":[{"kind":"credit","amount":5000000,"at":"2026-09-01T00:00:00Z"}]}')
  =/  low-sum=json  (usage-summary:arm ~zod '~nisfeb' | low-vw empty-host-billing:arm 5.000.000 t0)
  =/  daily-vw=json
    %-  jo
    '{"balance":6000000,"daily":{"days":2,"series":[{"day":"2026-09-18","spent":2500000,"requests":4,"in":400,"out":100},{"day":"2026-09-19","spent":1500000,"requests":2,"in":300,"out":200}]},"ledger":[]}'
  =/  daily-sum=json  (usage-summary:arm ~zod '~nisfeb' | daily-vw empty-host-billing:arm 5.000.000 t0)
  ::  remote status view carrying compact usage_30d and min_topup
  =/  u30-vw=json
    %-  jo
    '{"balance":2000000,"min_topup":10000000,"usage_30d":{"spent":8000000,"requests":42,"in":9000,"out":3000,"tokens":12000},"ledger":[]}'
  =/  u30-sum=json  (usage-summary:arm ~zod '~nisfeb' | u30-vw empty-host-billing:arm 5.000.000 t0)
  ::  20-row remote status view from an older vendor (no usage_30d/daily) sets floor=true
  =/  row20=json  (jo '{"kind":"debit","amount":100000,"in":50,"out":25,"at":"2026-09-19T20:00:00Z"}')
  =/  twenty=(list json)  (reap 20 row20)
  =/  old-rem-vw=json  (pairs:enjs:format ~[['balance' (en-num:arm 3.000.000)] ['ledger' a+twenty]])
  =/  old-rem-sum=json  (usage-summary:arm ~zod '~nisfeb' | old-rem-vw empty-host-billing:arm 5.000.000 t0)
  =/  free-sum=json  (usage-summary:arm ~zod '~zod' & (jo '{"balance":0,"ledger":[]}') empty-host-billing:arm 5.000.000 t0)
  ;:  weld
    (expect-eq !>('$0.00') !>((format-usd:arm --0 |)))
    (expect-eq !>('Free (self-hosted)') !>((format-usd:arm --0 &)))
    (expect-eq !>('<$0.01') !>((format-usd:arm --500 |)))
    (expect-eq !>('-<$0.01') !>((format-usd:arm -500 |)))
    (expect-eq !>('$3.50') !>((format-usd:arm --3.500.000 |)))
    (expect-eq !>('$1234.50') !>((format-usd:arm --1.234.500.000 |)))
    (expect-eq !>('-$1.25') !>((format-usd:arm -1.250.000 |)))
    (expect-eq !>('$3.50') !>((gs:arm sum 'balance_text')))
    (expect-eq !>('ok') !>((gs:arm sum 'status')))
    ::  gauge uses 30d cycle (3.50 / (3.50 + 1.50) = 70%), unaffected by old $50 credit
    (expect-eq !>(70) !>((gn:arm g 'percent')))
    (expect-eq !>(1.500.000) !>((gn:arm g 'spent_30d')))
    (expect-eq !>(1.500) !>((gn:arm g 'tokens_30d')))
    ::  daily.series preferred when present (6.00 / (6.00 + 4.00) = 60%, floor=false)
    (expect-eq !>(60) !>((gn:arm (gj:arm daily-sum 'gauge') 'percent')))
    (expect-eq !>(4.000.000) !>((gn:arm (gj:arm daily-sum 'gauge') 'spent_30d')))
    (expect-eq !>(1.000) !>((gn:arm (gj:arm daily-sum 'gauge') 'tokens_30d')))
    (expect-eq !>(%.n) !>((gb:arm (gj:arm daily-sum 'gauge') 'floor')))
    ::  usage_30d preferred over ledger (2.00 / (2.00 + 8.00) = 20% -> low, floor=false, min_topup=10M)
    (expect-eq !>(20) !>((gn:arm (gj:arm u30-sum 'gauge') 'percent')))
    (expect-eq !>('low') !>((gs:arm u30-sum 'status')))
    (expect-eq !>(42) !>((gn:arm (gj:arm u30-sum 'gauge') 'requests_30d')))
    (expect-eq !>(12.000) !>((gn:arm (gj:arm u30-sum 'gauge') 'tokens_30d')))
    (expect-eq !>(%.n) !>((gb:arm (gj:arm u30-sum 'gauge') 'floor')))
    (expect-eq !>(10.000.000) !>((gn:arm (gj:arm u30-sum 'topup') 'min_topup')))
    ::  20-row remote status without usage_30d/daily sets floor=true
    (expect-eq !>(2.000.000) !>((gn:arm (gj:arm old-rem-sum 'gauge') 'spent_30d')))
    (expect-eq !>(%.y) !>((gb:arm (gj:arm old-rem-sum 'gauge') 'floor')))
    ::  lease object whitelists only usage/limit/disabled, stripping key/hash
    (expect-eq !>(500.000) !>((gn:arm ls 'usage')))
    (expect-eq !>(3.500.000) !>((gn:arm ls 'limit')))
    (expect-eq !>('') !>((gs:arm ls 'key')))
    (expect-eq !>('') !>((gs:arm ls 'hash')))
    (expect-eq !>('stored-card') !>((gs:arm tp 'method')))
    (expect-eq !>(%.y) !>((gb:arm (gj:arm tp 'stored_card') 'linked')))
    ::  low balance without stored card falls back to checkout method
    (expect-eq !>('low') !>((gs:arm low-sum 'status')))
    (expect-eq !>('checkout') !>((gs:arm (gj:arm low-sum 'topup') 'method')))
    ::  free self-hosted ship reports free and disables top-up
    (expect-eq !>('free') !>((gs:arm free-sum 'status')))
    (expect-eq !>(100) !>((gn:arm (gj:arm free-sum 'gauge') 'percent')))
    (expect-eq !>(%.n) !>((gb:arm (gj:arm free-sum 'topup') 'available')))
  ==
++  test-balance-summary
  =/  vw=json
    %-  jo
    '{"balance":3500000,"fetched":"2026-09-19T22:00:00Z","fetch_ms":420,"rev":12,"lease":{"usage":500000,"limit":3500000,"disabled":false,"key":"sk-secret-must-not-leak","hash":"h1"}}'
  =/  ok-b=json    (balance-summary:arm ~zod '~nisfeb' | vw 'lease' t0 &)
  =/  ok-ls=json   (gj:arm ok-b 'lease')
  =/  low-b=json   (balance-summary:arm ~zod '~nisfeb' | (jo '{"balance":500000}') 'proxy' t0 |)
  =/  emp-b=json   (balance-summary:arm ~zod '~nisfeb' | (jo '{"balance":0}') 'proxy' t0 &)
  =/  cls-b=json   (balance-summary:arm ~zod '~nisfeb' | (jo '{"balance":5000000,"closed":true}') 'proxy' t0 |)
  =/  free-b=json  (balance-summary:arm ~zod '~zod' & (jo '{"balance":0}') 'proxy' t0 |)
  =/  unc-b=json   (balance-summary:arm ~zod '' | (jo '{}') 'none' t0 |)
  ;:  weld
    (expect-eq !>('$3.50') !>((gs:arm ok-b 'balance_text')))
    (expect-eq !>(--3.500.000) !>((gsd:arm ok-b 'balance')))
    (expect-eq !>('ok') !>((gs:arm ok-b 'status')))
    (expect-eq !>('lease') !>((gs:arm ok-b 'mode')))
    (expect-eq !>(%.y) !>((gb:arm ok-b 'configured')))
    (expect-eq !>(%.y) !>((gb:arm ok-b 'funded')))
    (expect-eq !>(%.n) !>((gb:arm ok-b 'low_balance')))
    (expect-eq !>(%.y) !>((gb:arm ok-b 'refreshed')))
    (expect-eq !>(420) !>((gn:arm ok-b 'fetch_ms')))
    (expect-eq !>(12) !>((gn:arm ok-b 'rev')))
    ::  lease whitelists usage/limit/disabled and strips key/hash
    (expect-eq !>(500.000) !>((gn:arm ok-ls 'usage')))
    (expect-eq !>(3.500.000) !>((gn:arm ok-ls 'limit')))
    (expect-eq !>('') !>((gs:arm ok-ls 'key')))
    (expect-eq !>('') !>((gs:arm ok-ls 'hash')))
    ::  low, empty, closed, free, unconfigured states
    (expect-eq !>('low') !>((gs:arm low-b 'status')))
    (expect-eq !>(%.y) !>((gb:arm low-b 'low_balance')))
    (expect-eq !>(%.y) !>((gb:arm low-b 'funded')))
    (expect-eq !>(%.n) !>((gb:arm low-b 'refreshed')))
    (expect-eq !>('empty') !>((gs:arm emp-b 'status')))
    (expect-eq !>(%.n) !>((gb:arm emp-b 'funded')))
    (expect-eq !>(%.n) !>((gb:arm emp-b 'low_balance')))
    (expect-eq !>('closed') !>((gs:arm cls-b 'status')))
    (expect-eq !>(%.n) !>((gb:arm cls-b 'funded')))
    (expect-eq !>('free') !>((gs:arm free-b 'status')))
    (expect-eq !>(%.y) !>((gb:arm free-b 'funded')))
    (expect-eq !>('unconfigured') !>((gs:arm unc-b 'status')))
    (expect-eq !>(%.n) !>((gb:arm unc-b 'configured')))
  ==
++  test-topup-req-and-stored-card-resp
  =/  r1  (de-topup-req:arm (jo '{"amount":5000000}'))
  =/  r2  (de-topup-req:arm (jo '{"rail":"stored-card","amount":10000000,"idempotency_key":"req_abc-1","wait":false}'))
  =/  r-bad-rail  (de-topup-req:arm (jo '{"rail":"wire","amount":5000000}'))
  =/  r-over-cap  (de-topup-req:arm (jo '{"amount":600000000}'))
  =/  r-bad-idem  (de-topup-req:arm (jo '{"amount":5000000,"idempotency_key":"bad/slash"}'))
  =/  r-both  (de-topup-req:arm (jo '{"amount":5000000,"plan":"p1"}'))
  =/  p-paid  (parse-stored-card-resp:arm 200 '{"ok":true,"status":"paid","charge_id":"ch_123","credited":5000000}' 5.000.000)
  =/  p-act   (parse-stored-card-resp:arm 200 '{"ok":true,"status":"requires_action","checkout_url":"https://checkout.stripe.com/c/pay/cs_1"}' 5.000.000)
  =/  p-pend  (parse-stored-card-resp:arm 200 '{"ok":true,"status":"pending"}' 5.000.000)
  =/  p-http  (parse-stored-card-resp:arm 200 '{"status":"requires_action","checkout_url":"http://localhost:8080/pay"}' 5.000.000)
  =/  p-xss   (parse-stored-card-resp:arm 200 '{"status":"requires_action","checkout_url":"javascript:alert(1)"}' 5.000.000)
  =/  p-fb    (parse-stored-card-resp:arm 409 '{"code":"no_payment_method","message":"No card on file"}' 5.000.000)
  =/  p-dec   (parse-stored-card-resp:arm 402 '{"error":{"message":"Card declined"}}' 5.000.000)
  =/  p-401   (parse-stored-card-resp:arm 401 '{"error":{"message":"Invalid token"}}' 5.000.000)
  =/  p-403   (parse-stored-card-resp:arm 403 '' 5.000.000)
  =/  p-500   (parse-stored-card-resp:arm 500 '{"error":{"message":"Upstream timeout"},"fallback":true}' 5.000.000)
  =/  p-0     (parse-stored-card-resp:arm 0 '' 5.000.000)
  ::  rolling 24h budget enforcement
  =/  b0=json  [%a ~]
  =/  b1=json  (reserve-topup-budget:arm b0 500.000.000 'k1' t0)
  =/  b2=json  (reserve-topup-budget:arm b1 500.000.000 'k2' (add t0 ~h1))
  =/  b-over   (check-topup-budget:arm b2 1.000.000 'k3' (add t0 ~h2))
  =/  b-retry  (check-topup-budget:arm b2 500.000.000 'k2' (add t0 ~h2))
  =/  b-diff   (check-topup-budget:arm b2 10.000.000 'k2' (add t0 ~h2))
  =/  b-rel    (release-topup-budget:arm b2 'k2' (add t0 ~h2))
  =/  b-after  (check-topup-budget:arm b-rel 500.000.000 'k3' (add t0 ~h2))
  =/  b-exp    (check-topup-budget:arm b2 500.000.000 'k3' (add t0 ~d2))
  ::  10-charge rolling 24h count cap
  =/  b10=json
    %+  roll  `(list @t)`~['c1' 'c2' 'c3' 'c4' 'c5' 'c6' 'c7' 'c8' 'c9' 'c10']
    |=  [k=@t acc=json]
    (reserve-topup-budget:arm acc 1.000.000 k t0)
  =/  b-cnt    (check-topup-budget:arm b10 1.000.000 'c11' (add t0 ~h1))
  ;:  weld
    (expect !>((taken r1)))
    (expect !>((taken r2)))
    (expect !>((refused r-bad-rail)))
    (expect !>((refused r-over-cap)))
    (expect !>((refused r-bad-idem)))
    (expect !>((refused r-both)))
    (expect-eq !>([%paid 'ch_123' 5.000.000]) !>(p-paid))
    (expect-eq !>([%action 'https://checkout.stripe.com/c/pay/cs_1' 'card requires confirmation']) !>(p-act))
    (expect !>(?=(%pending -.p-pend)))
    (expect !>(?=(%refused -.p-http)))
    (expect !>(?=(%refused -.p-xss)))
    (expect-eq !>([%fallback 'No card on file']) !>(p-fb))
    ::  definite 402/401/403 refusals are non-ambiguous (fallback_available=true)
    (expect-eq !>([%refused 402 'Card declined' |]) !>(p-dec))
    (expect-eq !>([%refused 502 'Invalid token' |]) !>(p-401))
    (expect-eq !>([%refused 502 'host billing rejected the token' |]) !>(p-403))
    ::  ambiguous 500 (even with fallback:true) or timeout sets ambiguous=true
    (expect-eq !>([%refused 502 'Upstream timeout' &]) !>(p-500))
    (expect !>(?=(%refused -.p-0)))
    (expect !>(?:(?=(%refused -.p-0) ambiguous.p-0 |)))
    ::  daily cap blocks $1,001 in 24h, blocks 11th charge, blocks key+amount mismatch,
    ::  allows same-amount retry, release, and 24h expiry
    (expect !>((refused b-over)))
    (expect !>((taken b-retry)))
    (expect !>((refused b-diff)))
    (expect !>((refused b-cnt)))
    (expect !>((taken b-after)))
    (expect !>((taken b-exp)))
    ::  clip-cord does not split multi-byte UTF-8 characters (bullet is 3 bytes)
    (expect-eq !>('a') !>((clip-cord:arm 'a•b' 2)))
    (expect-eq !>('a•') !>((clip-cord:arm 'a•b' 4)))
  ==
++  test-pushed-checkout-and-status-fit
  =/  t0=@da  ~2026.10.20..12.00.00
  =/  long-note=@t  (crip (reap 600 'e'))
  =/  raw=json
    %-  pairs:enjs:format
    :~  ['nonce' s+'n1']
        ['rail' s+'btcpay']
        ['plan' s+'']
        ['amount' (en-num:arm 5.000.000)]
        ['url' s+'https://btcpay.example/i/abc']
        ['sid' s+'inv_1']
        ['intent' s+'']
        ['expires' (en-time:arm (add t0 ~h1))]
        ['status' s+'pending']
        ['note' s+long-note]
        ['extra' s+'ignored']
    ==
  =/  ok   (de-pushed-checkout:arm raw)
  =/  bad  (de-pushed-checkout:arm (pairs:enjs:format ~[['nonce' s+''] ['status' s+'pending']]))
  =/  bad-non-obj  (de-pushed-checkout:arm s+'not-an-object')
  =/  bad-rail  (de-pushed-checkout:arm (pairs:enjs:format ~[['nonce' s+'n2'] ['status' s+'pending'] ['rail' s+(crip (reap 100 'r'))]]))
  =/  merged=json
    ?~  ok  ~
    (merge-checkout-view:arm [%o ~] '~syx' nonce.u.ok row.u.ok 5 t0)
  ::  out-of-order push: paid at rev 7, then stale pending at rev 5 must NOT overwrite paid
  =/  paid-row=json
    (pairs:enjs:format ~[['nonce' s+'n1'] ['status' s+'paid'] ['url' s+'']])
  =/  after-paid=json  (merge-checkout-view:arm merged '~syx' 'n1' paid-row 7 t0)
  =/  after-stale=json
    ?~  ok  ~
    (merge-checkout-view:arm after-paid '~syx' 'n1' row.u.ok 5 t0)
  ::  a push for a different nonce at rev 6 still lands even when view rev is 7
  =/  other-row=json
    (pairs:enjs:format ~[['nonce' s+'n2'] ['status' s+'pending'] ['url' s+'https://btcpay.example/i/n2']])
  =/  after-other=json  (merge-checkout-view:arm after-paid '~syx' 'n2' other-row 6 t0)
  ::  push from a different vendor starts a fresh view instead of carrying old vendor rows
  =/  other-vendor-push=json  (merge-checkout-view:arm after-paid '~nisfeb' 'n9' other-row 2 t0)
  =/  stale-peek=json
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['vendor' s+'~syx']
        ['rev' (en-num:arm 4)]
        ['checkouts' [%o ~]]
    ==
  =/  kept=json  (preserve-newer-checkouts:arm merged stale-peek)
  =/  newer-peek=json
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['vendor' s+'~syx']
        ['rev' (en-num:arm 6)]
        ['checkouts' [%o ~]]
    ==
  =/  replaced=json  (preserve-newer-checkouts:arm merged newer-peek)
  ::  vendor switch: different vendor MUST NOT merge old vendor checkouts even when old rev > fresh rev
  =/  diff-vendor-peek=json
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['vendor' s+'~nisfeb']
        ['rev' (en-num:arm 2)]
        ['checkouts' [%o ~]]
    ==
  =/  switched=json  (preserve-newer-checkouts:arm merged diff-vendor-peek)
  ::  rev gap >= 100 (e.g. account reset on vendor) MUST NOT merge old checkouts
  =/  old-high=json
    ?~  ok  ~
    (merge-checkout-view:arm [%o ~] '~syx' nonce.u.ok row.u.ok 150 t0)
  =/  reset-peek=json
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['vendor' s+'~syx']
        ['rev' (en-num:arm 1)]
        ['checkouts' [%o ~]]
    ==
  =/  reset-res=json  (preserve-newer-checkouts:arm old-high reset-peek)
  ::  finding 1a: peeked paid row (rev 7) gets row_rev stamped, so a
  ::  delayed rev 5 pending push cannot downgrade it back to pending
  =/  peeked-paid=json
    %-  stamp-checkout-revs:arm
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['vendor' s+'~syx']
        ['rev' (en-num:arm 7)]
        ['checkouts' (pairs:enjs:format ~[['n1' paid-row]])]
    ==
  =/  after-delayed-push=json
    ?~  ok  ~
    (merge-checkout-view:arm peeked-paid '~syx' 'n1' row.u.ok 5 t0)
  ::  finding 1b: peeked n1=pending at rev 4 + push for n2 at rev 6
  ::  followed by in-flight peek at rev 5 with n1=paid keeps n1=paid AND n2
  =/  peek4=json
    %-  stamp-checkout-revs:arm
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['vendor' s+'~syx']
        ['rev' (en-num:arm 4)]
        ['checkouts' (pairs:enjs:format ~[['n1' (pairs:enjs:format ~[['nonce' s+'n1'] ['status' s+'pending'] ['url' s+'https://pay/1']])]])]
    ==
  =/  old6=json  (merge-checkout-view:arm peek4 '~syx' 'n2' other-row 6 t0)
  =/  peek5=json
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['vendor' s+'~syx']
        ['rev' (en-num:arm 5)]
        ['checkouts' (pairs:enjs:format ~[['n1' paid-row]])]
    ==
  =/  merged56=json  (preserve-newer-checkouts:arm old6 peek5)
  ::  trim-status-checkouts keeps pending and processing URLs, clears closed URLs
  =/  checkouts=json
    %-  pairs:enjs:format
    :~  ['p1' (pairs:enjs:format ~[['status' s+'pending'] ['url' s+'https://pay/open']])]
        ['p2' (pairs:enjs:format ~[['status' s+'processing'] ['url' s+'https://pay/proc']])]
        ['d1' (pairs:enjs:format ~[['status' s+'paid'] ['url' s+'https://pay/old-long-url']])]
    ==
  =/  trimmed=json  (trim-status-checkouts:arm checkouts)
  ::  fit-status-json trims ledger when jammed status exceeds 7200 bytes
  ::  (each row must be distinct so jam does not deduplicate backrefs)
  =/  rows20=(list json)
    %+  turn  (gulf 1 20)
    |=  i=@ud
    =/  tag=tape  (a-co:co i)
    =/  pad=tape  (reap 380 'x')
    %-  pairs:enjs:format
    :~  ['kind' s+'debit']
        ['amount' (en-num:arm (mul i 1.000))]
        ['model' s+(crip (weld "anthropic/claude-opus-5-5-model-" tag))]
        ['ref' s+(crip (weld "ref-0123456789abcdef-" tag))]
        ['note' s+(crip (weld pad tag))]
    ==
  =/  big-sj=json
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['ledger' a+rows20]
        ['checkouts' [%o ~]]
    ==
  =/  fitted=json  (fit-status-json:arm big-sj)
  ::  when multiple open checkouts have huge URLs, fit-status-json trims
  ::  older open checkout URLs first while preserving ledger rows
  =/  huge-checkouts=json
    :-  %o
    %-  malt
    %+  turn  (gulf 1 4)
    |=  i=@ud
    =/  tag=tape  (a-co:co i)
    =/  url-pad=tape  (weld "https://checkout.stripe.com/c/pay/" (reap 2.200 (add 'a' i)))
    :-  (crip (weld "c" tag))
    %-  pairs:enjs:format
    :~  ['status' s+'pending']
        ['expires' (en-time:arm (add t0 (mul ~h1 i)))]
        ['url' s+(crip (weld url-pad tag))]
    ==
  =/  rows5=(list json)  (scag 5 rows20)
  =/  big-co-sj=json
    %-  pairs:enjs:format
    :~  ['ship' s+'~dyr']
        ['ledger' a+rows5]
        ['checkouts' huge-checkouts]
    ==
  =/  fitted-co=json  (fit-status-json:arm big-co-sj)
  ;:  weld
    (expect !>(?=(^ ok)))
    (expect !>(?=(~ bad)))
    (expect !>(?=(~ bad-non-obj)))
    (expect !>(?=(~ bad-rail)))
    ::  extra keys are stripped and note > 500 bytes is clipped instead of rejected
    (expect !>(?~(ok | !(has-key:arm row.u.ok 'extra'))))
    (expect-eq !>(max-url:arm) !>(?~(ok 0 (met 3 (gs:arm row.u.ok 'note')))))
    ::  merge-checkout-view stores row, rev, vendor, and fetched
    (expect-eq !>('https://btcpay.example/i/abc') !>((gs:arm (gj:arm (gj:arm merged 'checkouts') 'n1') 'url')))
    (expect-eq !>(5) !>((gn:arm merged 'rev')))
    (expect-eq !>('~syx') !>((gs:arm merged 'vendor')))
    ::  out-of-order push at lower row_rev does NOT downgrade paid to pending
    (expect-eq !>('paid') !>((gs:arm (gj:arm (gj:arm after-stale 'checkouts') 'n1') 'status')))
    (expect-eq !>(7) !>((gn:arm after-stale 'rev')))
    ::  push for a different nonce still merges even when its rev < view rev
    (expect-eq !>('https://btcpay.example/i/n2') !>((gs:arm (gj:arm (gj:arm after-other 'checkouts') 'n2') 'url')))
    ::  push from a different vendor resets checkouts instead of merging
    (expect !>(!(has-key:arm (gj:arm other-vendor-push 'checkouts') 'n1')))
    (expect !>((has-key:arm (gj:arm other-vendor-push 'checkouts') 'n9')))
    ::  stale in-flight peek (rev 4 < rev 5, same vendor) preserves pushed checkout
    (expect-eq !>('https://btcpay.example/i/abc') !>((gs:arm (gj:arm (gj:arm kept 'checkouts') 'n1') 'url')))
    (expect-eq !>(5) !>((gn:arm kept 'rev')))
    ::  newer peek (rev 6 > rev 5) wins cleanly
    (expect-eq !>(6) !>((gn:arm replaced 'rev')))
    (expect !>(!(has-key:arm (gj:arm replaced 'checkouts') 'n1')))
    ::  vendor switch does NOT carry old vendor checkouts or pin rev
    (expect-eq !>(2) !>((gn:arm switched 'rev')))
    (expect !>(!(has-key:arm (gj:arm switched 'checkouts') 'n1')))
    ::  rev gap >= 100 does NOT carry old checkouts
    (expect-eq !>(1) !>((gn:arm reset-res 'rev')))
    (expect !>(!(has-key:arm (gj:arm reset-res 'checkouts') 'n1')))
    ::  finding 1a: peeked paid row keeps paid despite delayed rev 5 pending push
    (expect-eq !>('paid') !>((gs:arm (gj:arm (gj:arm after-delayed-push 'checkouts') 'n1') 'status')))
    ::  finding 1b: rev 5 peek n1=paid beats rev 4 peeked n1=pending even after rev 6 push for n2
    (expect-eq !>('paid') !>((gs:arm (gj:arm (gj:arm merged56 'checkouts') 'n1') 'status')))
    (expect-eq !>('https://btcpay.example/i/n2') !>((gs:arm (gj:arm (gj:arm merged56 'checkouts') 'n2') 'url')))
    ::  trim-status-checkouts keeps pending and processing URLs, clears closed URLs
    (expect-eq !>('https://pay/open') !>((gs:arm (gj:arm trimmed 'p1') 'url')))
    (expect-eq !>('https://pay/proc') !>((gs:arm (gj:arm trimmed 'p2') 'url')))
    (expect-eq !>('') !>((gs:arm (gj:arm trimmed 'd1') 'url')))
    ::  fit-status-json brings oversized status.json under 7200 bytes jammed
    (expect !>((gth (met 3 (jam big-sj)) 7.200)))
    (expect !>((lte (met 3 (jam fitted)) 7.200)))
    (expect !>((lth (lent (ga:arm fitted 'ledger')) 20)))
    ::  fit-status-json trims extra open checkout URLs while keeping ledger rows and newest open pay link
    (expect !>((gth (met 3 (jam big-co-sj)) 7.200)))
    (expect !>((lte (met 3 (jam fitted-co)) 7.200)))
    (expect-eq !>(5) !>((lent (ga:arm fitted-co 'ledger'))))
    (expect !>(!=('' (gs:arm (gj:arm (gj:arm fitted-co 'checkouts') 'c4') 'url'))))
  ==
++  test-default-vendor-and-ship-parsing
  ;:  weld
    ::  parse-ship handles leading ~, omitted ~, whitespace, uppercase, planets
    (expect-eq !>(`~nisfeb) !>((parse-ship:arm '~nisfeb')))
    (expect-eq !>(`~nisfeb) !>((parse-ship:arm 'nisfeb')))
    (expect-eq !>(`~nisfeb) !>((parse-ship:arm '  ~NisFeb  ')))
    (expect-eq !>(`~ricsul-bilwyt) !>((parse-ship:arm '  RICSUL-BILWYT ')))
    (expect-eq !>(`~zod) !>((parse-ship:arm 'zod')))
    ::  rejects empty, double tilde, embedded whitespace, invalid syllables
    (expect-eq !>(~) !>((parse-ship:arm '')))
    (expect-eq !>(~) !>((parse-ship:arm '   ')))
    (expect-eq !>(~) !>((parse-ship:arm '~~zod')))
    (expect-eq !>(~) !>((parse-ship:arm '~')))
    (expect-eq !>(~) !>((parse-ship:arm '~zod ~bus')))
    (expect-eq !>(~) !>((parse-ship:arm 'not-a-ship')))
    ::  de-op-vendor accepts alternative providers without ~ and reset flag
    (expect-eq !>(`(each (unit @p) @t)`[%& `~wex]) !>((de-op-vendor:arm (jo '{"ship":"wex"}'))))
    (expect-eq !>(`(each (unit @p) @t)`[%& `~ricsul-bilwyt]) !>((de-op-vendor:arm (jo '{"ship":"  RICSUL-BILWYT "}'))))
    (expect-eq !>(`(each (unit @p) @t)`[%& `~nisfeb]) !>((de-op-vendor:arm (jo '{"reset":true}'))))
    (expect-eq !>(`(each (unit @p) @t)`[%& ~]) !>((de-op-vendor:arm (jo '{"ship":"   "}'))))
    (expect !>((refused (de-op-vendor:arm (jo '{"ship":"~~zod"}')))))
    ::  resolve-vendor defaults to ~nisfeb on fresh installs and preserves legacy {"ship":""}
    (expect-eq !>(`~nisfeb) !>((resolve-vendor:arm (jo '{}'))))
    (expect-eq !>(`~nisfeb) !>((resolve-vendor:arm (jo '{"ship":"~nisfeb","overridden":false}'))))
    (expect-eq !>(`~nisfeb) !>((resolve-vendor:arm (jo '{"ship":"","overridden":false}'))))
    (expect-eq !>('~nisfeb') !>((resolve-vendor-cord:arm (jo '{}'))))
    (expect !>((vendor-is-default:arm (jo '{}'))))
    (expect !>((vendor-is-default:arm (jo '{"ship":"~nisfeb","overridden":false}'))))
    ::  legacy {"ship":""} without overridden key stays unconfigured on upgrade
    (expect-eq !>(~) !>((resolve-vendor:arm (jo '{"ship":""}'))))
    (expect-eq !>('') !>((resolve-vendor-cord:arm (jo '{"ship":""}'))))
    (expect !>(!(vendor-is-default:arm (jo '{"ship":""}'))))
    ::  non-object JSON rejected by de-op-vendor
    (expect !>((refused (de-op-vendor:arm (jo '[]')))))
    ::  explicit clear and explicit alternative override are preserved
    (expect-eq !>(~) !>((resolve-vendor:arm (jo '{"ship":"","overridden":true}'))))
    (expect-eq !>('') !>((resolve-vendor-cord:arm (jo '{"ship":"","overridden":true}'))))
    (expect !>(!(vendor-is-default:arm (jo '{"ship":"","overridden":true}'))))
    (expect-eq !>(`~syx) !>((resolve-vendor:arm (jo '{"ship":"syx","overridden":true}'))))
    (expect-eq !>('~syx') !>((resolve-vendor-cord:arm (jo '{"ship":"syx","overridden":true}'))))
    (expect !>(!(vendor-is-default:arm (jo '{"ship":"~syx","overridden":true}'))))
    ::  reins provider host also accepts lenient @p formatting
    (expect-eq !>('~syx') !>(=/(g (de-provider:arm (jo '{"id":"r1","kind":"reins","host":" SYX "}')) ?:(?=(%& -.g) host.p.g ''))))
  ==
++  test-auto-billing-config-validation
  =/  def=auto-billing-config:arm  default-auto-billing-config:arm
  =/  ok-full
    %+  de-auto-billing-config:arm
      %-  jo
      '{"auto_topup":{"enabled":true,"threshold_micro":3000000,"amount_micro":15000000,"cooldown_minutes":30},"replenish":{"enabled":true,"mode":"top_to","interval":"weekly","amount_micro":25000000,"pause_when_subscribed":false},"caps":{"max_single_micro":50000000,"max_daily_micro":100000000,"max_daily_count":4,"max_monthly_micro":400000000,"max_monthly_count":15,"max_consecutive_failures":2}}'
    def
  =/  ok-custom
    (de-auto-billing-config:arm (jo '{"replenish":{"enabled":true,"interval":"custom","interval_days":14,"amount_micro":10000000}}') def)
  =/  bad-frac    (de-auto-billing-config:arm (jo '{"auto_topup":{"amount_micro":10.5}}') def)
  =/  bad-cents   (de-auto-billing-config:arm (jo '{"auto_topup":{"amount_micro":1005000}}') def)
  =/  bad-cd      (de-auto-billing-config:arm (jo '{"auto_topup":{"cooldown_minutes":5}}') def)
  =/  bad-single  (de-auto-billing-config:arm (jo '{"auto_topup":{"enabled":true,"amount_micro":60000000},"caps":{"max_single_micro":50000000}}') def)
  =/  bad-order   (de-auto-billing-config:arm (jo '{"caps":{"max_single_micro":60000000,"max_daily_micro":50000000}}') def)
  =/  bad-mon     (de-auto-billing-config:arm (jo '{"caps":{"max_daily_micro":100000000,"max_monthly_micro":50000000}}') def)
  =/  bad-mcnt    (de-auto-billing-config:arm (jo '{"caps":{"max_daily_count":5,"max_monthly_count":3}}') def)
  =/  bad-ceil    (de-auto-billing-config:arm (jo '{"caps":{"max_daily_micro":2000000000}}') def)
  =/  bad-days    (de-auto-billing-config:arm (jo '{"replenish":{"interval":"custom","interval_days":0}}') def)
  =/  bad-mode    (de-auto-billing-config:arm (jo '{"replenish":{"mode":"bogus"}}') def)
  ;:  weld
    (expect !>((taken ok-full)))
    (expect-eq !>(7) !>(?:(?=(%& -.ok-full) interval-days.replenish.p.ok-full 0)))
    (expect-eq !>(%top-to) !>(?:(?=(%& -.ok-full) mode.replenish.p.ok-full %fixed)))
    (expect !>((taken ok-custom)))
    (expect-eq !>(14) !>(?:(?=(%& -.ok-custom) interval-days.replenish.p.ok-custom 0)))
    ::  round-trip encode/decode preserves config
    (expect-eq !>(?:(?=(%& -.ok-full) p.ok-full def)) !>((de-auto-billing-config-stored:arm (en-auto-billing-config:arm ?:(?=(%& -.ok-full) p.ok-full def)))))
    ::  invalid configs are cleanly refused
    (expect !>((refused bad-frac)))
    (expect !>((refused bad-cents)))
    (expect !>((refused bad-cd)))
    (expect !>((refused bad-single)))
    (expect !>((refused bad-order)))
    (expect !>((refused bad-mon)))
    (expect !>((refused bad-mcnt)))
    (expect !>((refused bad-ceil)))
    (expect !>((refused bad-days)))
    (expect !>((refused bad-mode)))
  ==
++  test-auto-billing-topup
  =/  t0=@da  ~2026.12.21..12.00.00
  =/  hb=host-billing:arm  ['infinitum' 'https://billing.infinitum.example/api/topup' 'tok_live_1' 'Infinitum Systems' 'Visa 4242' &]
  =/  hb-loop=host-billing:arm  ['infinitum' 'http://127.0.0.1:3414/api/topup' 'tok_stub' 'Stub' '' &]
  =/  fresh-low=json   (jo '{"balance":1500000,"fetched":"2026-12-21T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  fresh-ok=json    (jo '{"balance":5000000,"fetched":"2026-12-21T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  fresh-neg=json   (jo '{"balance":-500000,"fetched":"2026-12-21T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  unfetched=json   (jo '{"balance":0,"vendor":"~nisfeb","closed":false}')
  =/  stale-vw=json    (jo '{"balance":0,"fetched":"2026-12-21T11:30:00Z","vendor":"~nisfeb","closed":false}')
  =/  wrong-v=json     (jo '{"balance":0,"fetched":"2026-12-21T12:00:00Z","vendor":"~syx","closed":false}')
  =/  closed-vw=json   (jo '{"balance":0,"fetched":"2026-12-21T12:00:00Z","vendor":"~nisfeb","closed":true}')
  =/  fresh-cd=json    (jo '{"balance":1500000,"fetched":"2026-12-21T13:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  fresh-cap=json   (jo '{"balance":1500000,"fetched":"2026-12-21T14:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  def=auto-billing-config:arm  default-auto-billing-config:arm
  =/  cfg-top=auto-billing-config:arm
    [[& 2.000.000 10.000.000 60] replenish.def caps.def]
  =/  st0=auto-billing-state:arm  empty-auto-billing-state:arm
  =/  d-dis     (eval-auto-billing:arm def st0 '~nisfeb' | fresh-low hb | t0)
  =/  d-unfet   (eval-auto-billing:arm cfg-top st0 '~nisfeb' | unfetched hb | t0)
  =/  d-stale   (eval-auto-billing:arm cfg-top st0 '~nisfeb' | stale-vw hb | t0)
  =/  d-wrongv  (eval-auto-billing:arm cfg-top st0 '~nisfeb' | wrong-v hb | t0)
  =/  d-closed  (eval-auto-billing:arm cfg-top st0 '~nisfeb' | closed-vw hb | t0)
  =/  d-free    (eval-auto-billing:arm cfg-top st0 '~nisfeb' & fresh-low hb | t0)
  =/  d-unlnk   (eval-auto-billing:arm cfg-top st0 '~nisfeb' | fresh-low empty-host-billing:arm | t0)
  =/  d-loop    (eval-auto-billing:arm cfg-top st0 '~nisfeb' | fresh-low hb-loop | t0)
  =/  d-loop-ok  (eval-auto-billing:arm cfg-top st0 '~nisfeb' | fresh-low hb-loop & t0)
  =/  d-above   (eval-auto-billing:arm cfg-top st0 '~nisfeb' | fresh-ok hb | t0)
  =/  d-fire1   (eval-auto-billing:arm cfg-top st0 '~nisfeb' | fresh-low hb | t0)
  =/  d-fire2   (eval-auto-billing:arm cfg-top st0 '~nisfeb' | fresh-low hb | (add t0 ~s30))
  =/  d-neg     (eval-auto-billing:arm cfg-top st0 '~nisfeb' | fresh-neg hb | t0)
  =/  st-paid=auto-billing-state:arm
    (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'k1' '~nisfeb' [%paid 'ch_1' 10.000.000] t0)
  =/  d-cd-hit  (eval-auto-billing:arm cfg-top st-paid '~nisfeb' | fresh-cd hb | (add t0 ~m30))
  =/  d-cd-ok   (eval-auto-billing:arm cfg-top st-paid '~nisfeb' | fresh-cd hb | (add t0 ~h1))
  ::  pre-charge view (fetched <= last-topup-at) must NOT double-charge even after 15m cooldown
  =/  cfg-cd15=auto-billing-config:arm
    [[& 2.000.000 10.000.000 15] replenish.def caps.def]
  =/  d-prechg  (eval-auto-billing:arm cfg-cd15 st-paid '~nisfeb' | fresh-low hb | (add t0 ~m16))
  =/  cfg-tight=auto-billing-config:arm
    [topup.cfg-top replenish.cfg-top [50.000.000 15.000.000 1 500.000.000 20 3]]
  =/  d-cap-cnt  (eval-auto-billing:arm cfg-tight st-paid '~nisfeb' | fresh-cap hb | (add t0 ~h2))
  =/  id1=@t  ?:(?=(%charge -.d-fire1) idem.d-fire1 '')
  =/  id2=@t  ?:(?=(%charge -.d-fire2) idem.d-fire2 '')
  ;:  weld
    (expect !>(?=(%none -.d-dis)))
    (expect !>(?=(%none -.d-unfet)))
    (expect !>(?=(%none -.d-stale)))
    (expect !>(?=(%none -.d-wrongv)))
    (expect !>(?=(%none -.d-closed)))
    (expect !>(?=(%none -.d-free)))
    (expect !>(?=(%none -.d-unlnk)))
    (expect !>(?=(%none -.d-loop)))
    (expect !>(?=(%charge -.d-loop-ok)))
    (expect !>(?=(%none -.d-above)))
    (expect !>(?=(%charge -.d-fire1)))
    (expect-eq !>(id1) !>(id2))
    (expect !>((id-ok:arm id1)))
    (expect !>(?=(%charge -.d-neg)))
    (expect !>(?=(%none -.d-cd-hit)))
    (expect !>(?=(%charge -.d-cd-ok)))
    (expect !>(?=(%none -.d-prechg)))
    (expect !>(?=(%none -.d-cap-cnt)))
  ==
++  test-auto-billing-replenish
  =/  t0=@da   ~2026.12.21..12.00.00
  =/  t10=@da  (add t0 ~d10)
  =/  t30=@da  (add t0 ~d30)
  =/  t90=@da  (add t0 ~d90)
  =/  hb=host-billing:arm  ['infinitum' 'https://billing.infinitum.example/api/topup' 'tok_live_1' 'Infinitum Systems' 'Visa 4242' &]
  =/  vw-10=json    (jo '{"balance":5000000,"fetched":"2026-12-31T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  vw-30=json    (jo '{"balance":5000000,"fetched":"2027-01-20T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  vw-sub=json   (jo '{"balance":1500000,"fetched":"2027-01-20T12:00:00Z","vendor":"~nisfeb","closed":false,"subscription":{"active":true}}')
  =/  vw-25=json    (jo '{"balance":25000000,"fetched":"2027-01-20T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  vw-1950=json  (jo '{"balance":19500000,"fetched":"2027-01-20T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  vw-12=json    (jo '{"balance":12000000,"fetched":"2027-01-20T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  vw-neg=json   (jo '{"balance":-5000000,"fetched":"2027-01-20T12:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  def=auto-billing-config:arm  default-auto-billing-config:arm
  =/  cfg-rep=auto-billing-config:arm
    [topup.def [& %fixed %monthly 30 20.000.000 &] caps.def]
  =/  st0=auto-billing-state:arm  empty-auto-billing-state:arm
  =/  st-sched=auto-billing-state:arm
    (apply-auto-billing-config:arm def cfg-rep st0 | | t0)
  =/  d-notdue  (eval-auto-billing:arm cfg-rep st-sched '~nisfeb' | vw-10 hb | t10)
  =/  d-due     (eval-auto-billing:arm cfg-rep st-sched '~nisfeb' | vw-30 hb | t30)
  =/  d-subskip  (eval-auto-billing:arm cfg-rep st-sched '~nisfeb' | vw-sub hb | t30)
  =/  cfg-both=auto-billing-config:arm
    [[& 2.000.000 10.000.000 60] replenish.cfg-rep caps.def]
  =/  d-overage  (eval-auto-billing:arm cfg-both st-sched '~nisfeb' | vw-sub hb | t30)
  =/  cfg-topto=auto-billing-config:arm
    [topup.def [& %top-to %monthly 30 20.000.000 &] [15.000.000 100.000.000 3 500.000.000 20 3]]
  =/  d-tt-skip1  (eval-auto-billing:arm cfg-topto st-sched '~nisfeb' | vw-25 hb | t30)
  =/  d-tt-skip2  (eval-auto-billing:arm cfg-topto st-sched '~nisfeb' | vw-1950 hb | t30)
  =/  d-tt-8      (eval-auto-billing:arm cfg-topto st-sched '~nisfeb' | vw-12 hb | t30)
  =/  d-tt-clamp  (eval-auto-billing:arm cfg-topto st-sched '~nisfeb' | vw-neg hb | t30)
  =/  st-late=auto-billing-state:arm
    (apply-auto-billing-result:arm cfg-rep st-sched %replenish 20.000.000 'rep90' '~nisfeb' [%paid 'ch_90' 20.000.000] t90)
  ::  after a 402 decline + owner resume, refusal-seq survives resume so retry uses a fresh key
  =/  st-rep-dec=auto-billing-state:arm
    (apply-auto-billing-result:arm cfg-rep st-sched %replenish 20.000.000 'rep1' '~nisfeb' [%refused 402 'declined' |] t30)
  =/  st-rep-res=auto-billing-state:arm
    (apply-auto-billing-resume:arm st-rep-dec)
  =/  vw-30b=json   (jo '{"balance":5000000,"fetched":"2027-01-20T14:00:00Z","vendor":"~nisfeb","closed":false}')
  =/  d-rep-ret  (eval-auto-billing:arm cfg-rep st-rep-res '~nisfeb' | vw-30b hb | (add t30 ~h2))
  =/  k-due=@t    ?:(?=(%charge -.d-due) `@t`kind.d-due '')
  =/  k-ov=@t     ?:(?=(%charge -.d-overage) `@t`kind.d-overage '')
  =/  id-rep1=@t  ?:(?=(%charge -.d-due) idem.d-due '')
  =/  id-rep2=@t  ?:(?=(%charge -.d-rep-ret) idem.d-rep-ret '')
  =/  a-tt8=@ud   ?:(?=(%charge -.d-tt-8) amount.d-tt-8 0)
  =/  a-ttc=@ud   ?:(?=(%charge -.d-tt-clamp) amount.d-tt-clamp 0)
  ;:  weld
    (expect !>(?=(%none -.d-notdue)))
    (expect !>(?=(%charge -.d-due)))
    (expect-eq !>('replenish') !>(k-due))
    (expect !>(?=(%none -.d-subskip)))
    (expect !>(?=(%charge -.d-overage)))
    (expect-eq !>('auto-topup') !>(k-ov))
    (expect !>(?=(%skip-replenish -.d-tt-skip1)))
    (expect !>(?=(%skip-replenish -.d-tt-skip2)))
    (expect-eq !>(8.000.000) !>(a-tt8))
    (expect-eq !>(15.000.000) !>(a-ttc))
    (expect-eq !>(`(add t90 ~d30)) !>(next-replenish-at.st-late))
    (expect !>(?=(%charge -.d-rep-ret)))
    (expect !>(!=(id-rep1 id-rep2)))
  ==
++  test-auto-billing-circuit-breaker
  =/  t0=@da  ~2026.12.21..12.00.00
  =/  hb=host-billing:arm  ['infinitum' 'https://billing.infinitum.example/api/topup' 'tok_live_1' 'Infinitum Systems' 'Visa 4242' &]
  =/  fresh-low=json
    %-  pairs:enjs:format
    :~  ['balance' (en-sd:arm --1.500.000)]
        ['fetched' (en-time:arm (add t0 ~m30))]
        ['vendor' s+'~nisfeb']
        ['closed' b+|]
    ==
  =/  def=auto-billing-config:arm  default-auto-billing-config:arm
  =/  cfg-top=auto-billing-config:arm
    [[& 2.000.000 10.000.000 60] replenish.def caps.def]
  =/  st0=auto-billing-state:arm  empty-auto-billing-state:arm
  =/  st-pend  (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'kp' '~nisfeb' [%pending 'processing'] t0)
  =/  st-amb   (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'ka' '~nisfeb' [%refused 502 'timeout' &] t0)
  =/  st-act   (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'k3' '~nisfeb' [%action 'https://stripe.com/3ds' '3ds'] t0)
  =/  st-fb    (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'kf' '~nisfeb' [%fallback 'no card'] t0)
  =/  st-402a  (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'k4a' '~nisfeb' [%refused 402 'declined' |] t0)
  =/  st-402b  (apply-auto-billing-result:arm cfg-top st-402a %auto-topup 10.000.000 'k4b' '~nisfeb' [%refused 402 'declined' |] (add t0 ~h2))
  =/  st-402c  (apply-auto-billing-result:arm cfg-top st-402b %auto-topup 10.000.000 'k4c' '~nisfeb' [%refused 402 'declined' |] (add t0 ~h4))
  =/  st-res   (apply-auto-billing-resume:arm st-amb)
  =/  d-402bk  (eval-auto-billing:arm cfg-top st-402a '~nisfeb' | fresh-low hb | (add t0 ~m30))
  ::  post-resume after ambiguous attempt still enforces cooldown and fresh-view gate
  =/  d-res-cd  (eval-auto-billing:arm cfg-top st-res '~nisfeb' | fresh-low hb | (add t0 ~m30))
  ::  429 is non-ambiguous transient refusal (does not pause immediately)
  =/  p-429    (parse-stored-card-resp:arm 429 '{"error":{"message":"slow down"}}' 10.000.000)
  =/  st-429   (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'k429' '~nisfeb' p-429 t0)
  ::  401 permanent refusal pauses immediately
  =/  st-401   (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'k401' '~nisfeb' [%refused 401 'bad tok' |] t0)
  ::  crashed in-flight begin (>5m old) triggers %stale-pending and stamps last-topup-at
  =/  st-beg   (apply-auto-billing-begin:arm st0 %auto-topup 10.000.000 'kbeg' '~nisfeb' t0)
  =/  st-beg-res  (apply-auto-billing-resume:arm st-beg)
  =/  d-inflt  (eval-auto-billing:arm cfg-top st-beg '~nisfeb' | fresh-low hb | (add t0 ~m2))
  =/  d-stlp   (eval-auto-billing:arm cfg-top st-beg '~nisfeb' | fresh-low hb | (add t0 ~m6))
  =/  d-beg-pre  (eval-auto-billing:arm cfg-top st-beg-res '~nisfeb' | (jo '{"balance":1500000,"fetched":"2026-12-21T12:00:00Z","vendor":"~nisfeb","closed":false}') hb | (add t0 ~m10))
  %-  zing
  :~  (expect !>(paused.st-pend))
      (expect-eq !>('kp') !>(pending-idem.st-pend))
      (expect-eq !>(`t0) !>(last-topup-at.st-pend))
      (expect !>(paused.st-amb))
      (expect-eq !>('ka') !>(pending-idem.st-amb))
      (expect-eq !>(`t0) !>(last-topup-at.st-amb))
      (expect !>(paused.st-act))
      (expect-eq !>('https://stripe.com/3ds') !>(action-url.st-act))
      (expect !>(paused.st-fb))
      (expect-eq !>('') !>(pending-idem.st-fb))
      (expect !>(!paused.st-402a))
      (expect !>(?=(%none -.d-402bk)))
      (expect !>(!paused.st-402b))
      (expect !>(paused.st-402c))
      (expect !>(!paused.st-429))
      (expect-eq !>([%refused 429 'slow down' |]) !>(p-429))
      (expect !>(paused.st-401))
      (expect !>(!paused.st-res))
      (expect-eq !>('') !>(pending-idem.st-res))
      (expect-eq !>(0) !>(consecutive-failures.st-res))
      (expect !>(?=(%none -.d-res-cd)))
      (expect !>(?=(%none -.d-inflt)))
      (expect !>(?=(%stale-pending -.d-stlp)))
      (expect-eq !>(`t0) !>(last-topup-at.st-beg))
      (expect !>(?=(%none -.d-beg-pre)))
  ==
++  test-auto-billing-ambiguous-retry-and-fallthrough
  =/  t0=@da  ~2026.12.21..12.00.00
  =/  t2=@da  (add t0 ~h2)
  =/  hb=host-billing:arm  ['infinitum' 'https://billing.infinitum.example/api/topup' 'tok_live_1' 'Infinitum Systems' 'Visa 4242' &]
  =/  def=auto-billing-config:arm  default-auto-billing-config:arm
  ::  1. Ambiguous top-up -> Resume preserves retry-idem & retry-amount across fresh view -> Paid clears retry-*
  =/  cfg-top=auto-billing-config:arm
    [[& 2.000.000 10.000.000 60] replenish.def caps.def]
  =/  st0=auto-billing-state:arm  empty-auto-billing-state:arm
  =/  st-amb=auto-billing-state:arm
    (apply-auto-billing-result:arm cfg-top st0 %auto-topup 10.000.000 'autotop_orig_key_1000' '~nisfeb' [%refused 502 'timeout' &] t0)
  =/  st-res=auto-billing-state:arm  (apply-auto-billing-resume:arm st-amb)
  =/  st-rt=auto-billing-state:arm   (de-auto-billing-state:arm (en-auto-billing-state:arm st-res))
  =/  vw-t2=json
    %-  pairs:enjs:format
    :~  ['balance' (en-sd:arm --1.000.000)]
        ['fetched' (en-time:arm t2)]
        ['vendor' s+'~nisfeb']
        ['closed' b+|]
    ==
  =/  d-retry  (eval-auto-billing:arm cfg-top st-rt '~nisfeb' | vw-t2 hb | t2)
  =/  rid=@t   ?:(?=(%charge -.d-retry) idem.d-retry '')
  =/  ramt=@ud  ?:(?=(%charge -.d-retry) amount.d-retry 0)
  =/  st-paid=auto-billing-state:arm
    (apply-auto-billing-result:arm cfg-top st-rt %auto-topup 10.000.000 rid '~nisfeb' [%paid 'ch_dedup' 10.000.000] t2)
  ::  2. Blocked replenishment (exceeds remaining daily spend cap) falls through to smaller threshold top-up
  =/  cfg-both=auto-billing-config:arm
    [[& 5.000.000 10.000.000 60] [& %fixed %monthly 30 25.000.000 |] [25.000.000 30.000.000 3 500.000.000 20 3]]
  ::  prior $15 paid 2h ago leaves $15 daily cap: $25 replenish is blocked, $10 auto-topup fits
  =/  st-prior=auto-billing-state:arm
    (apply-auto-billing-result:arm cfg-both st0 %auto-topup 15.000.000 'prior15' '~nisfeb' [%paid 'ch_15' 15.000.000] t0)
  =/  st-due=auto-billing-state:arm  st-prior(next-replenish-at `t2)
  =/  d-fall  (eval-auto-billing:arm cfg-both st-due '~nisfeb' | vw-t2 hb | t2)
  =/  fk=@t   ?:(?=(%charge -.d-fall) `@t`kind.d-fall '')
  =/  fa=@ud  ?:(?=(%charge -.d-fall) amount.d-fall 0)
  ::  3. Corrupt non-object state JSON pauses safely instead of wiping caps
  =/  st-bad=auto-billing-state:arm  (de-auto-billing-state:arm [%a ~[s+'corrupt']])
  ;:  weld
    (expect-eq !>('autotop_orig_key_1000') !>(retry-idem.st-res))
    (expect-eq !>('autotop_orig_key_1000') !>(retry-idem.st-rt))
    (expect !>(?=(%charge -.d-retry)))
    (expect-eq !>('autotop_orig_key_1000') !>(rid))
    (expect-eq !>(10.000.000) !>(ramt))
    (expect-eq !>('') !>(retry-idem.st-paid))
    (expect !>(?=(%charge -.d-fall)))
    (expect-eq !>('auto-topup') !>(fk))
    (expect-eq !>(10.000.000) !>(fa))
    (expect !>(paused.st-bad))
  ==
--
