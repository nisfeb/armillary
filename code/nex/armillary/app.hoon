::  armillary: sell model inference from your ship.
::  docs/superpowers/specs/2026-09-19-armillary-design.md
::
::  The tree this nexus owns (every persistent path has a row in +on-load):
::    /main.sig                          the writer: every mutation goes through it
::    /web.sig                           binds /apps/armillary; one fiber per request
::    /requests/<id>                     the ephemeral request fibers
::    /settings.json                     markup, minimum top-up, public url, mode
::    /providers.json                    the upstream connections, secrets inside
::    /catalog.json                      the models offered
::    /catalog-public.json               the enabled rows with prices
::    /plans.json                        the plans a customer may buy, by id
::    /vendor.json                       the vendor ship; ours on the vendor
::    /key-index.json                    a key id to the ship that holds it
::    /tick.sig                          the vendor's ten minute housekeeping
::    /tombstones/<nonce>.json           a delete op's answer, peekable by any ship, a day
::    /refunds-due.json                  bitcoin payments the owner refunds by hand
::    /accounts/<ship>/account.json      ship, cached balance, made, seen, closed
::    /accounts/<ship>/keys.json         one salted hash per key, by id
::    /accounts/<ship>/ledger/<name>     [/armillary %row], one per money move
::    /beacon/rev                        the change beacon the page streams
::    /tr/last                           the last writer outcome, as json
::    /tr/log                            the audit ring, the last 500 ops
::    /tr/crashes                        one row per fiber that crashed since the last load
::    /grant.json                        the shell's grant, kept across loads
::    /groups.json                       our usergroups, which the shell runs (+lay-groups)
::    the page and the manifests         laid fresh on every load, not %fall
::
::  ROADS ARE NEXUS-RELATIVE. A desk-installed app cannot learn its own
::  absolute path, so every road is [%| up lane], where up is the number
::  of steps from the calling fiber to the nexus root: 0 for the writer
::  and the binder, 1 for a request fiber at /requests/<id>.
::
::  THE WRITER MUST NOT CRASH. +rise restarts a failed process by
::  consuming the next poke without processing it, so every refusal is a
::  branch that returns cleanly and writes /tr/last.
::
::  SECRETS NEVER LEAVE. A provider key and a key's secret are stored
::  and sent upstream and nowhere else: no read route answers one, and
::  no audit row carries one.
::
::  THE CONSOLE IS SILENT. A ship within its parameters prints nothing:
::  no banner, no success, no progress, nothing per request. A refusal
::  goes to /tr/last and the rings, where it can be read back. The one
::  thing that prints is a fiber crash, once, at >>>, naming the fiber
::  and the remedy, after the fault is written to /tr/crashes; the trace
::  prints only when +dbg is on, since a trace can carry a secret.
::
/<  arm     /lib/armillary.hoon
/<  ahttp   /lib/armillary-http.hoon
/<  astripe  /lib/armillary-stripe.hoon
/<  abtc     /lib/armillary-btcpay.hoon
/<  aopen    /lib/armillary-openrouter.hoon
/&  icon  icon.svg
/&  page-html  armillary.html
/&  page-css   armillary.css
/&  page-js    armillary.js
/&  page-widget  widget.js
/&  page-return  return.html
=<  ^-  nexus:nexus
    |%
    ++  on-load
      |=  =ball:tarball
      ^-  bole:tarball
      =/  tile=json
        %-  pairs:enjs:format
        :~  title+s+'Armillary'
            info+s+'Sell model inference from your ship'
            color+s+'#c05621'
            image+s+'/grubbery/tiles/icon/armillary'
            href+s+'/apps/armillary'
            kind+s+'app'
        ==
      =/  link=json
        %-  pairs:enjs:format
        :~  ['name' s+'armillary']
            ['description' s+'Sell model inference from your ship']
        ==
      %+  spin:loader  ball
      :~  (manifest:loader 0)
          [%over %& [/ %'tile.json'] [[/ %json] tile]]
          [%over %& [/ %'link.json'] [[/ %json] link]]
          [%over %& [/ %'weir.json'] [[/ %json] weir-json]]
          [%over %& [/ %'icon.svg'] [[/ %mime] icon]]
          [%over %& [/ %'armillary.html'] [[/ %mime] page-html]]
          [%over %& [/ %'armillary.css'] [[/ %mime] page-css]]
          [%over %& [/ %'armillary.js'] [[/ %mime] page-js]]
          [%over %& [/ %'widget.js'] [[/ %mime] page-widget]]
          [%over %& [/ %'return.html'] [[/ %mime] page-return]]
          ::  the shell's record of the roads the owner granted, written
          ::  on approval; a load that dropped it would jail every fiber
          [%stay %& [/ %'grant.json']]
          ::  our groups for the shell to run, /public and the
          ::  /armillary/ accounts, written by the writer alone (+lay-groups)
          [%stay %& [/ %'groups.json']]
          [%fall %& [/ %'main.sig'] [[/ %sig] ~]]
          [%fall %& [/ %'web.sig'] [[/ %sig] ~]]
          [%fall %& [/ %'inbox.sig'] [[/ %sig] ~]]
          [%fall %& [/ %'client.sig'] [[/ %sig] ~]]
          [%fall %& [/ %'tick.sig'] [[/ %sig] ~]]
          [%fall %& [/ %'push.sig'] [[/ %sig] ~]]
          [%fall %| /requests empty-dir:loader]
          [%over %| /jobs empty-dir:loader]
          [%fall %| /accounts empty-dir:loader]
          [%fall %| /tr empty-dir:loader]
          [%fall %| /beacon empty-dir:loader]
          [%fall %| /tombstones empty-dir:loader]
          [%fall %& [/ %'refunds-due.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'settings.json'] [[/ %json] starter-settings:arm]]
          [%fall %& [/ %'providers.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'catalog.json'] [[/ %json] [%a ~]]]
          [%fall %& [/ %'catalog-public.json'] [[/ %json] [%a ~]]]
          [%fall %& [/ %'plans.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'suggested.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'vendor-suggested.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'app-inference.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'reins-active.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'brave.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'searches.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'vendor.json'] [[/ %json] vendor-starter]]
          [%fall %& [/ %'key-index.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'keys.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'lease.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'view.json'] [[/ %json] [%o ~]]]
          [%fall %& [/ %'client.json'] [[/ %json] client-starter]]
          [%fall %& [/ %'host-billing.json'] [[/ %json] (en-host-billing-full:arm empty-host-billing:arm)]]
          [%fall %& [/ %'auto-billing.json'] [[/ %json] (en-auto-billing-config:arm default-auto-billing-config:arm)]]
          [%fall %& [/ %'auto-billing-state.json'] [[/ %json] (en-auto-billing-state:arm empty-auto-billing-state:arm)]]
          [%fall %& [/ %'topup-budget.json'] [[/ %json] [%a ~]]]
          [%over %& [/ %'topup-lock.json'] [[/ %json] [%o ~]]]
          [%fall %& [/beacon %rev] [[/ %json] (numb:enjs:format 0)]]
          [%fall %& [/tr %last] [[/ %json] [%o ~]]]
          [%over %& [/tr %crashes] [[/ %json] [%o ~]]]
          [%fall %& [/tr %log] [[/ %json] [%a ~]]]
          [%fall %& [/tr %inbox] [[/ %json] [%a ~]]]
      ==
    ::
    ++  on-file
      |=  [=rail:tarball =blot:tarball]
      ^-  spool:fiber:nexus
      |=  =prod:fiber:nexus
      =/  m  (fiber:fiber:nexus ,~)
      ^-  process:fiber:nexus
      ?+    rail  stay:m
          ::  the writer. A jailed install (weir not yet approved) has
          ::  every bowl poke vetoed, so the first read, the drop of holds
          ::  at a clean start or a poke's own, parks it until the
          ::  approval reload, as it parks inbox, client and tick. A
          ::  crashed writer waits for the next poke before it runs again.
          [~ %'main.sig']
        ;<  ~  bind:m  (rise prod %'main.sig' %'main.sig' 0)
        ::  a clean start is a reload, which restarts every call in
        ::  flight from the top, each taking its hold again: the holds
        ::  on file belong to calls that are gone. A crash restarts the
        ::  writer alone, and leaves them.
        ;<  ~  bind:m  ?~(prod drop-holds (pure:m ~))
        ::  on every rise, so groups the shell dropped come back
        ;<  ~  bind:m  lay-groups
        |-
        ;<  [=from:fiber:nexus =sage:tarball]  bind:m  take-poke-from:io
        ;<  changed=?  bind:m  (apply from sage)
        ;<  ~  bind:m  ?.(changed (pure:m ~) bump-beacon)
        $
          ::  the HTTP binder. bind-http-self is veto-tolerant: jailed,
          ::  it logs and waits; the approval reload binds for real.
          [~ %'web.sig']
        ;<  ~  bind:m  (rise prod %'web.sig' %'web.sig' 0)
        ;<  ~  bind:m  (bind-http-self:io [~ /apps/armillary])
        http-dispatch:io
          ::  the vendor's inbox: any ship may poke an account op here,
          ::  through the /public group's weir. The source ship of the
          ::  poke is the account; nothing in the payload names a ship.
          ::  A local poke is this ship acting as its own customer.
          [~ %'inbox.sig']
        ;<  ~  bind:m  (rise prod %'inbox.sig' %'inbox.sig' 0)
        ::  the road a stranger pokes is in groups.json's /public key,
        ::  which the writer lays (+lay-groups)
        |-
        ;<  [=from:fiber:nexus =sage:tarball]  bind:m  take-poke-quiet
        ;<  our=@p  bind:m  get-our:io
        ::  a poke with no ship is our own client, from inside this
        ::  nexus; any other grub on this ship is not a customer
        =/  src=(unit @p)  (get-poke-src:io from)
        =/  who=(unit @p)  ?^(src src ?:(=(0 p.from) `our ~))
        ;<  ~  bind:m
          ?^  who  (take-inbox u.who sage)
          (note-inbox 'poke' | 'not a ship and not this nexus' '')
        $
          ::  the customer's client: send what is queued, peek the view,
          ::  and do it again every five minutes or whenever prodded
          [~ %'client.sig']
        ;<  ~  bind:m  (rise prod %'client.sig' %'client.sig' 0)
        client-loop
          ::  the vendor's housekeeping: reconcile every lease, expire
          ::  stale checkouts and fold old ledger rows, every ten
          ::  minutes or whenever prodded
          [~ %'tick.sig']
        ;<  ~  bind:m  (rise prod %'tick.sig' %'tick.sig' 0)
        (tick-round |)
          ::  the vendor's pushes: told by the writer whose view it wrote,
          ::  it nudges that customer's inbox, and the customer reads its
          ::  view at once instead of on its next pass. It waits on
          ::  nothing, so the writer that pokes it is never held.
          [~ %'push.sig']
        ;<  ~  bind:m  (rise prod %'push.sig' %'push.sig' 0)
        push-loop
          ::  one ephemeral fiber per in-flight request
          [[%requests ~] @]
        ::  one row for every request fiber, so the record stays bounded;
        ::  the line names the one that crashed
        ;<  ~  bind:m  (rise prod %requests (rap 3 'requests/' name.rail ~) 1)
        (handle-request name.rail)
          ::  one ephemeral fiber per HTTP-bound vendor inbox op, so a slow
          ::  rail call never blocks other customers in inbox.sig. A crash
          ::  is recorded and exits cleanly so grubbery removes /jobs/<id>.
          [[%jobs ~] @]
        ;<  ok=?  bind:m  (rise-job prod name.rail)
        ?.  ok  (pure:m ~)
        (handle-job name.rail)
      ==
    --
|%
::  ==  the console
::
::  +dbg: the one debug switch. Off in every release; on, a crash also
::  prints its trace, with no marker.
::
++  dbg  ^-(? |)
::  +rise: a fiber's first step, which is where a crash lands it again.
::  A clean start continues at once. A crash is recorded on the ship
::  first, in /tr/crashes, one row per key with the count, the time,
::  the error's first line and what clears it, and then one line goes
::  to the console at >>> with the remedy, the wording fixed and the
::  variable parts last, the way the kernel's parked line reads. The
::  trace itself never reaches the console or the record: a trace can
::  hold any noun, a key among them. Then the fiber waits for a poke,
::  as +rise-wait does, and that poke restarts it without being
::  applied, which the >> line says when it carried anything.
::
++  rise
  |=  [=prod:fiber:nexus key=@t where=@t up=@ud]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ::  the very first step takes the start's kick and nothing else.
  ::  After a reload the kernel queues that kick behind inputs already
  ::  waiting, a timer wake or a customer's poke, and a first step that
  ::  sent a dart would be offered the input instead and crash on it,
  ::  a crash whose restart then eats the input.
  ;<  ~  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?~(in [%done ~] [%skip ~])
  ?~  prod  (pure:m ~)
  ;<  cur=json  bind:m  (read-json (rf up /tr %crashes))
  =/  rows=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  =/  count=@ud  +((gn:arm (gj:arm cur key) 'count'))
  ;<  now=@da  bind:m  get-time:io
  =/  head=@t  (crash-head u.prod)
  =/  row=json
    %-  pairs:enjs:format
    :~  ['count' (en-num:arm count)]
        ['at' (en-time:arm now)]
        ['error' s+head]
        ['clears' s+'a reload of the instance']
    ==
  ;<  ~  bind:m
    (over:io (rf up /tr %crashes) [[/ %json] [%o (~(put by rows) key row)]])
  ;<  grub=@t  bind:m  (grub-path up where)
  =/  line=tape
    ;:  weld
      "armillary: fiber crashed; it waits for its next poke, which restarts it;"
      " the record is /tr/crashes, which a reload clears: "
      (trip grub)  ": "  (trip head)
      " ("  (a-co:co count)  " since the last load)"
    ==
  ~>  %slog.[3 leaf+line]
  %-  ?.(dbg same (slog u.prod))
  ;<  =sage:tarball  bind:m  take-poke:io
  ?:  =([/ %sig] p.sage)  (pure:m ~)
  =/  warn=tape
    %+  weld
      "armillary: a poke restarted a crashed fiber without being applied; send it again: "
    (trip grub)
  ~>  %slog.[2 leaf+warn]
  (pure:m ~)
::  +rise-job: first step for an ephemeral /jobs/<id> fiber. Unlike
::  +rise, a crash records /tr/crashes and /tr/inbox and returns %.n so
::  the fiber finishes immediately and grubbery deletes the job file
::  instead of parking it and blocking future ops on the same key.
::
++  rise-job
  |=  [=prod:fiber:nexus id=@ta]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  ~  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?~(in [%done ~] [%skip ~])
  ?~  prod  (pure:m %.y)
  ;<  cur=json  bind:m  (read-json (rf 1 /tr %crashes))
  =/  rows=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  =/  count=@ud  +((gn:arm (gj:arm cur %jobs) 'count'))
  ;<  now=@da  bind:m  get-time:io
  =/  head=@t  (crash-head u.prod)
  =/  row=json
    %-  pairs:enjs:format
    :~  ['count' (en-num:arm count)]
        ['at' (en-time:arm now)]
        ['error' s+head]
        ['clears' s+'a reload of the instance']
    ==
  ;<  ~  bind:m
    (over:io (rf 1 /tr %crashes) [[/ %json] [%o (~(put by rows) %jobs row)]])
  ;<  grub=@t  bind:m  (grub-path 1 (rap 3 'jobs/' id ~))
  =/  line=tape
    ;:  weld
      "armillary: job fiber crashed and was cleared; the record is /tr/crashes: "
      (trip grub)  ": "  (trip head)
      " ("  (a-co:co count)  " since the last load)"
    ==
  ~>  %slog.[3 leaf+line]
  %-  ?.(dbg same (slog u.prod))
  ;<  ~  bind:m  (note-inbox-at 1 'job' | head '')
  (pure:m %.n)
::  +grub-path: a grub's absolute path, from the shell's grant, which
::  carries the app's own address, or the name alone where there is no
::  grant
::
++  grub-path
  |=  [up=@ud name=@t]
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ;<  g=json  bind:m  (read-json (rf up / %'grant.json'))
  =/  here=@t  (gs:arm g 'here')
  (pure:m ?:(=('' here) name (rap 3 here '/' name ~)))
::  +crash-head: the first line of a trace, which is the error's own
::  name, cut to 200 bytes. The rest is the stack, which stays out.
::
++  crash-head
  |=  =tang
  ^-  @t
  ?~  tang  'no trace'
  =/  t=tape  ~(ram re i.tang)
  (crip (scag 200 t))
::  ==  roads
::
++  rf  |=([up=@ud p=path n=@ta] ^-(road:tarball [%| up [%& p n]]))
++  rv  |=([up=@ud p=path] ^-(road:tarball [%| up [%| p]]))
++  acct-dir  |=(who=@p ^-(path /accounts/[(scot %p who)]))
++  ledger-dir  |=(who=@p ^-(path /accounts/[(scot %p who)]/ledger))
::  develop's http-res is a core, the dist kernel's a door whose road is
::  unused: taken bare, it builds on both (version 41)
++  srv  http-res:io
::  +vendor-starter: the default vendor ship (~nisfeb unless explicitly
::  overridden via PUT /api/vendor or account deletion).
::
++  vendor-starter
  ^-  json
  %-  pairs:enjs:format
  :~  ['ship' s+default-vendor-cord:arm]
      ['overridden' b+|]
  ==
++  vendor-cleared
  ^-  json
  %-  pairs:enjs:format
  :~  ['ship' s+'']
      ['overridden' b+&]
  ==
::  +client-starter: the ops sent and not yet seen in the view, by nonce
::
++  client-starter  ^-(json (pairs:enjs:format ~[['ops' [%o ~]]]))
::  ==  the ask
::
::  every why says what refusing it costs, so consent is informed
::
++  weir-json
  ^-  json
  =/  line  |=([r=@t w=@t] `json`(pairs:enjs:format ~[['road' s+r] ['why' s+w]]))
  %-  pairs:enjs:format
  :~  :-  'poke'
      :-  %a
      :~  (line '/sys/bowl.sig' 'read the current time and our ship')
          (line '/sys/eyre/' 'bind /apps/armillary and answer requests, including the inference API')
          (line '/sys/iris/' 'talk to your model providers over HTTPS. Refuse this and no request can be answered')
          (line '/sys/behn/' 'give up on a provider that does not answer within two minutes')
          (line '/sys/gall/' 'poke the vendor\'s inbox and, if used, %reins on this ship. Refuse this and this ship cannot be a customer or use Reins models')
          (line '/sys/scry/' 'scry this ship (used to check whether %reins is installed and read its hosts, models and session logs). Refuse this and Reins models cannot be discovered or used')
        ::  nothing pokes the registry since version 42, but the line stays:
        ::  a kernel migrating an older ship reads a grant of this road as
        ::  the owner's consent to armillary's groups (+migrate-approval),
        ::  and an approved ask that loses it could lose those groups
          (line '/sys/ames/registry' 'let customer ships poke this ship\'s inbox. Refuse this and this ship cannot be a vendor')
      ==
      :-  'peek'
      :-  %a
      :~  (line '/sys/ames/ships/' 'read your account on the vendor ship. Refuse this and this ship cannot be a customer')
      ==
      ['make' a+~]
  ==
::  ==  the writer
::
::  +apply: one op from a poke. Answers whether the tree changed.
::
++  apply
  |=  [=from:fiber:nexus =sage:tarball]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ?.  =([/ %json] p.sage)  (pure:m |)
  ;<  our=@p  bind:m  get-our:io
  ::  +get-poke-src reads the ship off the transport. A fiber of this
  ::  nexus pokes from no steps up (observed 2026-10-17: the request,
  ::  client, inbox and tick fibers all arrive as 0); our own ship
  ::  arrives named through the agent-facing surface. Anything else,
  ::  another ship or another grub on this one, is refused.
  =/  src=(unit @p)  (get-poke-src:io from)
  ?.  ?|(&(?=(~ src) =(0 p.from)) =(`our src))
    (refuse 'poke' 'only this nexus and this ship may write here' '')
  =/  jon=json  (fall (mole |.(!<(json q.sage))) ~)
  =/  op=@t  (de-op:arm jon)
  ?:  =('set-settings' op)   (do-set-settings jon)
  ?:  =('set-provider' op)   (do-set-provider jon)
  ?:  =('drop-provider' op)  (do-drop-provider jon)
  ?:  =('set-catalog' op)    (do-set-catalog jon)
  ?:  =('set-plan' op)       (do-set-plan jon)
  ?:  =('drop-plan' op)      (do-drop-plan jon)
  ?:  =('set-subscription' op)    (do-set-subscription jon)
  ?:  =('set-stripe-customer' op)  (do-set-stripe-customer jon)
  ?:  =('clear-subscription' op)  (do-clear-subscription jon)
  ?:  =('open-account' op)   (do-open-account jon)
  ?:  =('credit' op)         (do-credit jon)
  ?:  =('debit' op)          (do-debit jon)
  ?:  =('refund' op)         (do-refund jon)
  ?:  =('take-back' op)      (do-take-back jon)
  ?:  =('add-key' op)        (do-add-key jon)
  ?:  =('drop-key' op)       (do-drop-key jon)
  ?:  =('touch-key' op)      (do-touch-key jon)
  ?:  =('seen' op)           (do-seen jon)
  ?:  =('close-account' op)  (do-close-account jon)
  ?:  =('delete-account' op)  (do-delete-account jon)
  ?:  =('tombstone' op)      (do-tombstone jon)
  ?:  =('expire-tombstones' op)  do-expire-tombstones
  ?:  =('refund-due' op)     (do-refund-due jon)
  ?:  =('drop-refund-due' op)  (do-drop-refund-due jon)
  ?:  =('rebuild' op)        do-rebuild
  ?:  =('note' op)           (do-note jon)
  ?:  =('write-view' op)     (do-op-write-view jon)
  ?:  =('set-pending' op)    (do-set-pending jon)
  ?:  =('drop-pending' op)   (do-drop-pending jon)
  ?:  =('set-checkout' op)   (do-set-checkout jon)
  ?:  =('set-lease' op)      (do-set-lease jon)
  ?:  =('drop-lease' op)     (do-drop-lease jon)
  ?:  =('touch-lease' op)    (do-touch-lease jon)
  ?:  =('lease-spend' op)    (do-lease-spend jon)
  ?:  =('hold' op)           (do-hold jon)
  ?:  =('expire-holds' op)   (do-expire-holds jon)
  ?:  =('lease-error' op)    (do-set-lease-error jon)
  ?:  =('expire-checkouts' op)  do-expire-checkouts
  ?:  =('compact' op)        (do-compact jon)
  ?:  =('set-vendor' op)     (do-set-vendor jon)
  ?:  =('store-key' op)      (do-store-key jon)
  ?:  =('forget-key' op)     (do-forget-key jon)
  ?:  =('store-view' op)     (do-store-view jon)
  ?:  =('store-checkout' op)  (do-store-checkout jon)
  ?:  =('store-lease' op)    (do-store-lease jon)
  ?:  =('note-op' op)        (do-note-op jon)
  ?:  =('drop-op' op)        (do-drop-op jon)
  ?:  =('answer-op' op)      (do-answer-op jon)
  ?:  =('forget-vendor' op)  do-forget-vendor
  ?:  =('set-suggested' op)  (do-set-suggested jon)
  ?:  =('set-brave' op)      (do-set-brave jon)
  ?:  =('count-search' op)   (do-count-search jon)
  ?:  =('reins-track' op)    (do-reins-track jon)
  ?:  =('set-host-billing' op)  (do-set-host-billing jon)
  ?:  =('topup-lock' op)     (do-topup-lock jon)
  ?:  =('set-auto-billing' op)     (do-set-auto-billing jon)
  ?:  =('auto-billing-begin' op)   (do-auto-billing-begin jon)
  ?:  =('auto-billing-finish' op)  (do-auto-billing-finish jon)
  ?:  =('auto-billing-skip' op)    (do-auto-billing-skip jon)
  ?:  =('auto-billing-pause' op)   (do-auto-billing-pause jon)
  ?:  =('auto-billing-resume' op)  (do-auto-billing-resume jon)
  (refuse op 'unknown op' '')
::  +refuse: a refusal that leaves the writer standing
::
++  refuse
  |=  [op=@t why=@t who=@t]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  ~  bind:m  (note op | why who --0)
  (pure:m |)
::  +note-then-no: a no-op that still leaves its reason in /tr/last
::
++  note-then-no
  |=  [op=@t why=@t who=@t]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  ~  bind:m  (note op & why who --0)
  (pure:m |)
::  +note: the last writer outcome at /tr/last, and the audit ring at
::  /tr/log (the last 500, newest first). The caller passes the op, the
::  ship and the amount: never a key, never a secret.
::
++  note
  |=  [op=@t ok=? why=@t who=@t amount=@sd]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  =/  entry=json  (trail-entry:arm op ok why who amount now)
  ;<  ~  bind:m  (over:io (rf 0 /tr %last) [[/ %json] entry])
  ;<  log=json  bind:m  (read-json (rf 0 /tr %log))
  (over:io (rf 0 /tr %log) [[/ %json] (ring-push:arm log entry ring-cap:arm)])
::  +do-note: one line in the audit ring, asked for by a request fiber.
::  A request fiber never writes a grub itself, so a webhook's outcome
::  comes through the writer like every other change.
::
++  do-note
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  what=@t  (gs:arm jon 'what')
  ?:  =('' what)  (refuse 'note' 'what: required' '')
  =/  amount=@sd  (gsd:arm jon 'amount')
  ;<  ~  bind:m
    (note what (gb:arm jon 'ok') (gs:arm jon 'why') (gs:arm jon 'ship') amount)
  (pure:m &)
::  +note-inbox: an outcome of ship traffic, in its own ring of 500, so
::  a stranger's pokes never push the owner's audit log out of /tr/log.
::  A secret never reaches here: the mint notes the op and nothing else.
::
++  note-inbox
  |=  [op=@t ok=? why=@t by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (note-inbox-at 0 op ok why by)
::  +note-inbox-at: the same ring from a fiber below the nexus root,
::  which a request fiber is
::
++  note-inbox-at
  |=  [up=@ud op=@t ok=? why=@t by=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  =/  entry=json  (trail-entry:arm op ok why by --0 now)
  ;<  log=json  bind:m  (read-json (rf up /tr %inbox))
  (over:io (rf up /tr %inbox) [[/ %json] (ring-push:arm log entry ring-cap:arm)])
::  +bump-beacon: the change beacon moves once per op that changed the
::  tree, never on a refusal or a no-op. Milliseconds since 1970, so a
::  browser keeps it exact.
::
++  bump-beacon
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  =/  ms=@ud  ?:((lth now ~1970.1.1) 0 (div (sub now ~1970.1.1) (div ~s1 1.000)))
  (over:io (rf 0 /beacon %rev) [[/ %json] (numb:enjs:format ms)])
::  +ensure-dirs: make each directory along base/segs, in order
::
++  ensure-dirs
  |=  [up=@ud base=path segs=(list @ta)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  segs  (pure:m ~)
  =/  dir=path  (weld base /[i.segs])
  ;<  ex=?  bind:m  (peek-exists:io (rv up dir))
  ;<  ~  bind:m
    ?:  ex  (pure:(fiber:fiber:nexus ,~) ~)
    ;<  *  bind:(fiber:fiber:nexus ,~)  (make-soft:io (rv up dir) &+empty-dir:loader)
    (pure:(fiber:fiber:nexus ,~) ~)
  (ensure-dirs up dir t.segs)
::  ==  ames: who may read what, and talking to a peer
::
::  +lay-groups: our groups.json, the facts the shell derives our
::  usergroups from. The shell owns /sys/ames/usergroups and undoes any
::  write there, so we only ever name groups here. /public lets any ship
::  poke our inbox and read the public documents; /armillary/ holds one
::  group per account, made whole from /accounts, so a group the shell
::  dropped comes back on the next lay. The writer alone calls this, on
::  its rise and when an account is opened, deleted or rebuilt, so two
::  writes never cross. Written only when it differs: each write has the
::  shell derive every group again.
::
++  lay-groups
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=json  bind:m  (read-json (rf 0 / %'groups.json'))
  ;<  ships=(list @p)  bind:m  account-ships
  =/  new=json  (put-groups:arm cur ships)
  ?:  =(new cur)  (pure:m ~)
  (over:io (rf 0 / %'groups.json') [[/ %json] new])
::  +account-ships: every ship with an account row under /accounts
::
++  account-ships
  =/  m  (fiber:fiber:nexus ,(list @p))
  ^-  form:m
  ;<  vw=(unit view:nexus)  bind:m  (peek-soft:io (rv 0 /accounts) ~)
  ?.  ?=([~ %ball *] vw)  (pure:m ~)
  %-  pure:m
  %+  murn  ~(tap by dir.ball.u.vw)
  |=  [nam=@ta ab=ball:tarball]
  ^-  (unit @p)
  ?~  fil.ab  ~
  ?.  (~(has by contents.u.fil.ab) %'account.json')  ~
  (slaw %p nam)
::  +remote-poke-wait: a poke to another ship's grubbery, answered or
::  timed out. A timer wake answers yes: grubbery's remote acks are
::  unobservable and a poke that timed out usually landed. A veto or a
::  nack answers no.
::
++  remote-poke-wait
  |=  [target=@p =lane:tarball jon=json]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  ws=[w=wire tw=wire]  bind:m  (remote-poke-fire target lane jon)
  ;<  res=poke-out  bind:m  (remote-poke-await target w.ws tw.ws %.n)
  (pure:m !=(%nack res))
::  +remote-poke-fire: the poke sent and its thirty seconds started,
::  with the wires +remote-poke-await takes its answer on. Every wait in
::  between leaves that answer queued for it.
::
++  remote-poke-fire
  |=  [target=@p =lane:tarball jon=json]
  =/  m  (fiber:fiber:nexus ,[w=wire tw=wire])
  ^-  form:m
  (remote-poke-fire-for target lane jon ~s30)
::  +remote-poke-fire-for: send a remote poke with an explicit ack deadline
::
++  remote-poke-fire-for
  |=  [target=@p =lane:tarball jon=json span=@dr]
  =/  m  (fiber:fiber:nexus ,[w=wire tw=wire])
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  ;<  tw=wire  bind:m  (nonce:io /remote)
  =/  req=load:remo:nexus  [[/inbox-poke lane] %poke [[/ %json] jon]]
  ;<  w=wire  bind:m  (nonce:io /inbox-poke)
  ;<  ~  bind:m
    %-  send-dart:io
    [%node w &+&+[/sys/gall %'main.sig'] %poke [[/ %gall-poke] [[target %grubbery] grubbery-load+req]]]
  ;<  ~  bind:m  (set-timer:io tw (add now span))
  (pure:m [w tw])
::  +is-abort-for: a vendor-switch prod meant to cancel a wait on an old
::  vendor without disturbing a wait already started for the new one
::
++  is-abort-for
  |=  [target=@p =sage:tarball]
  ^-  ?
  ?.  =([/ %json] p.sage)  %.n
  =/  jon=(unit json)  (mole |.(!<(json q.sage)))
  ?~  jon  %.n
  ?.  (gb:arm u.jon 'abort')  %.n
  !=(`@t`(scot %p target) (gs:arm u.jon 'vendor'))
::  +is-wake-prod: a vendor nudge or newly queued op prod that should
::  cut short an ack wait so the client services it at once
::
++  is-wake-prod
  |=  =sage:tarball
  ^-  ?
  ?.  =([/ %json] p.sage)  %.n
  =/  jon=(unit json)  (mole |.(!<(json q.sage)))
  ?~  jon  %.n
  |(=(b+& (gj:arm u.jon 'nudge')) =(b+& (gj:arm u.jon 'op')))
::  +remote-poke-await: the answer to a poke +remote-poke-fire sent.
::  Distinguishes an explicit ack, a veto/nack/abort, and an early wake
::  or deadline expiry (%late) so nonceless ops are not dropped before
::  their ack arrives.
::
+$  poke-out  ?(%ack %nack %late)
++  remote-poke-await
  |=  [target=@p w=wire tw=wire wake=?]
  =/  m  (fiber:fiber:nexus ,poke-out)
  ^-  form:m
  ;<  res=poke-out  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?+  in  [%skip ~]
        ~  [%wait ~]
        [~ %veto %node * * *]
      ?.(=(w wire.dart.u.in) [%skip ~] [%done %nack])
        [~ %pack * *]
      ?.  =(w wire.u.in)  [%skip ~]
      ?~(err.u.in [%wait ~] [%done %nack])
        [~ %poke * *]
      ?:  (is-abort-for target sage.u.in)  [%done %nack]
      ?:  &(wake (is-wake-prod sage.u.in))  [%done %late]
      ?:  =([/ %timer-wake] p.sage.u.in)
        ?.(=(tw !<(path q.sage.u.in)) [%skip ~] [%done %late])
      ?.  =([/ %poke-ack] p.sage.u.in)  [%skip ~]
      =/  [aw=wire err=(unit tang)]  !<([wire (unit tang)] q.sage.u.in)
      ?.  =(w aw)  [%skip ~]
      [%done ?~(err %ack %nack)]
    ==
  ;<  ~  bind:m  (cancel-timer:io tw)
  (pure:m res)
::  +peek-remote-wait: a deep peek of another ship's file, ~ on veto, a
::  miss or a timeout. A ship that is down must not park the fiber.
::
++  peek-remote-wait
  |=  [target=@p road=road:tarball]
  =/  m  (fiber:fiber:nexus ,(unit view:nexus))
  ^-  form:m
  ;<  res=[got=(unit view:nexus) timed-out=? aborted=?]  bind:m
    (peek-remote-for target road ~s20)
  (pure:m got.res)
::  +peek-remote-for: a deep remote peek with an explicit deadline,
::  telling a timeout and an abort apart from an explicit veto or miss
::
++  peek-remote-for
  |=  [target=@p road=road:tarball span=@dr]
  =/  m  (fiber:fiber:nexus ,[got=(unit view:nexus) timed-out=? aborted=?])
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  =/  until=@da  (add now span)
  ;<  tw=wire  bind:m  (nonce:io /remote)
  ::  the wire names the ship and the file read. A read waits for its
  ::  own answer. One to an earlier read of the same file from the same
  ::  ship, come after its deadline, is held meanwhile and taken only if
  ::  the read's own does not come: a slow vendor's views keep coming,
  ::  and no read is left one answer behind. A late answer from any
  ::  other ship is dropped. A tombstone's name is its own nonce.
  =/  tag=@ta
    ?-  -.road
      %|  %local
      %&  ?-(-.p.road %& name.p.p.road, %| ?~(p.p.road %dir (rear `path`p.p.road)))
    ==
  ;<  pw=wire  bind:m  (nonce:io /remote-peek/[(scot %p target)]/[tag])
  =/  rr=road:tarball
    ?-  -.road
      %|  road
      %&
        =/  prefix=path  /sys/ames/ships/[(scot %p target)]/root
        ?-  -.p.road
          %&  [%& %& (weld prefix path.p.p.road) name.p.p.road]
          %|  [%& %| (weld prefix p.p.road)]
        ==
    ==
  ;<  ~  bind:m  (send-dart:io %node pw rr %peek ~ ~ %.y)
  ;<  ~  bind:m  (set-timer:io tw until)
  ;<  res=[got=(unit view:nexus) timed-out=? aborted=?]  bind:m  (take-peek target pw tw ~)
  ;<  ~  bind:m  (cancel-timer:io tw)
  (pure:m res)
::  +take-peek: one remote read's answer, as +peek-remote-for says,
::  with .late the newest late answer to the same read held so far
::
+$  peek-in
  $%  [%mine v=view:nexus]
      [%late v=view:nexus]
      [%drop ~]
      [%none ~]
      [%abort ~]
      [%time ~]
  ==
++  take-peek
  |=  [target=@p pw=wire tw=wire late=(unit view:nexus)]
  =/  m  (fiber:fiber:nexus ,[got=(unit view:nexus) timed-out=? aborted=?])
  ^-  form:m
  ;<  in=peek-in  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?+  in  [%skip ~]
        ~  [%wait ~]
        [~ %veto %node * * *]
      ?.(=(pw wire.dart.u.in) [%skip ~] [%done %none ~])
        [~ %peek * *]
      ?:  =(pw wire.u.in)  [%done %mine view.u.in]
      ::  a late answer to this same read is held; any other read's is
      ::  dropped, since reads here run one at a time and nobody else
      ::  waits for it
      ?.  ?&  ?=([%remote-peek *] wire.u.in)
              =((scag 3 pw) (scag 3 `path`wire.u.in))
          ==
        [%done %drop ~]
      [%done %late view.u.in]
        ::  the answer to a poke sent without waiting: nobody takes it
        [~ %pack *]  [%done %drop ~]
        [~ %poke * *]
      ?:  (is-abort-for target sage.u.in)  [%done %abort ~]
      ?.  =([/ %timer-wake] p.sage.u.in)  [%skip ~]
      ?.(=(tw !<(path q.sage.u.in)) [%skip ~] [%done %time ~])
    ==
  ?-  -.in
    %mine   (pure:m [`v.in | |])
    %late   (take-peek target pw tw `v.in)
    %drop   (take-peek target pw tw late)
    %none   (pure:m [~ | |])
    %abort  (pure:m [~ | &])
    %time   (pure:m [late ?=(~ late) |])
  ==
::  ==  the writer's ops
::
::  +do-set-settings: replace the document whole
::
++  do-set-settings
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-settings:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-settings' p.got '')
  ;<  cur=json  bind:m  (read-json (rf 0 / %'settings.json'))
  ::  the two Stripe secrets follow the provider rule: a blank field
  ::  keeps what is stored, an explicit null clears it. The page reads
  ::  them masked, so a save that sent the mask back would otherwise
  ::  store the mask.
  =/  kept=settings:arm  (kept-secrets p.got (gj:arm jon 'settings') cur)
  ?.  =('' (live-gap kept))
    (refuse 'set-settings' (live-gap kept) '')
  =/  doc=json  (en-settings:arm kept)
  ?:  =(cur doc)  (note-then-no 'set-settings' 'unchanged' '')
  ;<  ~  bind:m  (over:io (rf 0 / %'settings.json') [[/ %json] doc])
  ;<  ~  bind:m  (note 'set-settings' & '' '' --0)
  (pure:m &)
::  +kept-secrets: a settings row with its four rail secrets resolved
::  against what is stored. Both the writer and the route that answers
::  the save use it, so the answer says what was kept.
::
++  kept-secrets
  |=  [s=settings:arm incoming=json stored=json]
  ^-  settings:arm
  =/  key=@t  (keep-secret incoming `stored 'stripe_key' stripe-key.s)
  =/  hook=@t
    (keep-secret incoming `stored 'stripe_webhook_secret' stripe-webhook-secret.s)
  =/  bkey=@t  (keep-secret incoming `stored 'btcpay_key' btcpay-key.s)
  =/  bhook=@t
    (keep-secret incoming `stored 'btcpay_webhook_secret' btcpay-webhook-secret.s)
  %=  s
    stripe-key             key
    stripe-webhook-secret  hook
    btcpay-key             bkey
    btcpay-webhook-secret  bhook
  ==
::  +live-gap: what a settings row still needs before it may go live,
::  or blank when it is ready. Live mode with a key and no signing
::  secret would take real money on a webhook nobody signed, so it is
::  refused rather than warned about. Stub mode is local and needs
::  neither.
::
++  live-gap
  |=  s=settings:arm
  ^-  @t
  ?.  ?=(%live mode.s)  ''
  ?:  &(!=('' stripe-key.s) =('' stripe-webhook-secret.s))
    'stripe_webhook_secret: required in live mode'
  ?:  &(!=('' btcpay-key.s) =('' btcpay-webhook-secret.s))
    'btcpay_webhook_secret: required in live mode'
  ''
::  +keep-secret: a blank incoming secret keeps the stored one, an
::  explicit null clears it, anything else replaces it
::
++  keep-secret
  |=  [incoming=json old=(unit json) k=@t fresh=@t]
  ^-  @t
  =/  present=?  (has-key:arm incoming k)
  =/  v=json  (gj:arm incoming k)
  ?:  &(present ?=(~ v))  ''
  ?.  =('' fresh)  fresh
  ?~  old  ''
  (gs:arm u.old k)
::  +do-set-provider: one upstream connection, laid or replaced
::
++  do-set-provider
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-provider:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-provider' p.got '')
  =/  p=provider:arm  p.got
  ;<  provs=json  bind:m  (read-json (rf 0 / %'providers.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] provs) p.provs ~)
  =/  old=(unit json)  (~(get by pm) id.p)
  ?:  &(?=(~ old) (gte ~(wyt by pm) max-providers:arm))
    (refuse 'set-provider' 'providers: over 200' '')
  ;<  s=settings:arm  bind:m  (settings-of 0)
  =/  drop-or=?
    &(?=(^ old) =('openrouter' (gs:arm u.old 'kind')) !?=(%openrouter kind.p))
  ?:  &(drop-or =(id.p lease-provider.s))
    (refuse 'set-provider' 'kind: clear Lease provider under Payments and drop its leases before changing this provider\'s kind' '')
  ;<  leased=?  bind:m
    ?.  drop-or  (pure:(fiber:fiber:nexus ,?) |)
    (provider-has-leases 0 id.p lease-provider.s)
  ?:  leased
    (refuse 'set-provider' 'kind: drop existing leases on this provider before changing its kind' '')
  =/  incoming=json  (gj:arm jon 'provider')
  =/  api=@t   ?:(?=(%reins kind.p) '' (keep-secret incoming old 'api_key' api-key.p))
  =/  prov=@t
    ?:  |(?=(%reins kind.p) ?=(%decisions kind.p))  ''
    (keep-secret incoming old 'provisioning_key' provisioning-key.p)
  =/  row=provider:arm  p(api-key api, provisioning-key prov)
  =/  next=json  [%o (~(put by pm) id.p (en-provider-full:arm row))]
  ;<  ~  bind:m  (over:io (rf 0 / %'providers.json') [[/ %json] next])
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 0)
  ;<  ~  bind:m  (write-public-catalog cat)
  ;<  ~  bind:m  (note 'set-provider' & id.p '' --0)
  (pure:m &)
::  +write-public-catalog: write catalog-public.json without any rows
::  backed by a %reins provider, so remote customer ships never see or
::  receive the owner's personal Reins models
::
++  write-public-catalog
  |=  cat=(list model-row:arm)
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 0)
  =/  pub=(list model-row:arm)
    %+  skim  cat
    |=  r=model-row:arm
    =/  p=(unit provider:arm)  (~(get by pm) provider.r)
    ?~(p & !?=(%reins kind.u.p))
  (over:io (rf 0 / %'catalog-public.json') [[/ %json] (public-catalog:arm pub)])
::  +do-drop-provider: the connection goes. Catalog rows on it stay
::  where they are and stop answering, since a request checks that the
::  row's provider still exists.
::
++  do-drop-provider
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-drop:arm jon)
  ?:  ?=(%| -.got)  (refuse 'drop-provider' p.got '')
  ;<  provs=json  bind:m  (read-json (rf 0 / %'providers.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] provs) p.provs ~)
  ?.  (~(has by pm) p.got)  (refuse 'drop-provider' 'no such provider' '')
  =/  next=json  [%o (~(del by pm) p.got)]
  ;<  ~  bind:m  (over:io (rf 0 / %'providers.json') [[/ %json] next])
  ::  its catalog rows go with it: kept, they answered nothing, and every
  ::  later save of the catalog was refused for naming it
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 0)
  =/  kept=(list model-row:arm)  (skip cat |=(r=model-row:arm =(p.got provider.r)))
  ;<  ~  bind:m
    ?:  =((lent kept) (lent cat))  (pure:(fiber:fiber:nexus ,~) ~)
    ;<  ~  bind:(fiber:fiber:nexus ,~)
      (over:io (rf 0 / %'catalog.json') [[/ %json] (en-catalog:arm kept)])
    (write-public-catalog kept)
  ;<  ~  bind:m  (note 'drop-provider' & p.got '' --0)
  (pure:m &)
::  +do-set-catalog: the catalog replaced whole, and the public copy
::  rewritten from it in the same op, so the two never disagree
::
++  do-set-catalog
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-catalog:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-catalog' p.got '')
  =/  cat=(list model-row:arm)  p.got
  ;<  ~  bind:m  (over:io (rf 0 / %'catalog.json') [[/ %json] (en-catalog:arm cat)])
  ;<  ~  bind:m  (write-public-catalog cat)
  ;<  ~  bind:m  (note 'set-catalog' & '' '' --0)
  (pure:m &)
::  ==  plans
::
::  +plans-of: the rows of plans.json, by id. A document laid before
::  plans existed reads as no plans rather than crashing a request.
::
++  plans-of
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(list plan:arm))
  ^-  form:m
  ;<  jon=json  bind:m  (read-json (rf up / %'plans.json'))
  (pure:m (plans-sorted:arm jon))
::  +do-set-plan: one plan laid or replaced. The map is keyed by id, so
::  a repeat is an edit rather than a second row.
::
++  do-set-plan
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-plan:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-plan' p.got '')
  =/  p=plan:arm  p.got
  ;<  cur=json  bind:m  (read-json (rf 0 / %'plans.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  =/  next=json  [%o (~(put by pm) id.p (en-plan:arm p))]
  ?:  =(cur next)  (note-then-no 'set-plan' 'unchanged' '')
  ;<  ~  bind:m  (over:io (rf 0 / %'plans.json') [[/ %json] next])
  ;<  ~  bind:m  (note 'set-plan' & id.p '' --0)
  (pure:m &)
++  do-drop-plan
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-drop-plan:arm jon)
  ?:  ?=(%| -.got)  (refuse 'drop-plan' p.got '')
  ;<  cur=json  bind:m  (read-json (rf 0 / %'plans.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  ?.  (~(has by pm) p.got)  (refuse 'drop-plan' 'no such plan' '')
  ;<  ~  bind:m  (over:io (rf 0 / %'plans.json') [[/ %json] [%o (~(del by pm) p.got)]])
  ;<  ~  bind:m  (note 'drop-plan' & p.got '' --0)
  (pure:m &)
::  ==  a customer's subscription
::
::  +do-set-subscription: the Stripe ids and the plan a paid session or
::  a paid invoice reported. The ids live on the account row and are
::  never written into the customer's own view.
::
++  do-set-subscription
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-subscription:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-subscription' p.got '')
  =/  c  p.got
  =/  who=@t  (scot %p ship.c)
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir ship.c) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (refuse 'set-subscription' 'ship: no such account' who)
  ::  a blank customer or plan keeps what is there: an invoice says the
  ::  customer and the period, a session says the plan
  =/  cus=@t  ?:(=('' customer.c) stripe-customer.u.a customer.c)
  =/  plan=@t  ?:(=('' plan.c) plan.u.a plan.c)
  =/  renews=(unit @da)  ?~(renews.c renews.u.a renews.c)
  =/  row=account:arm
    u.a(plan plan, stripe-customer cus, stripe-subscription subscription.c, renews renews)
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir ship.c) %'account.json') [[/ %json] (en-account:arm row)])
  ;<  ~  bind:m  (do-write-view ship.c)
  ;<  ~  bind:m  (note 'set-subscription' & plan who --0)
  (pure:m &)
::  +do-set-stripe-customer: the Stripe Customer this ship gets once and
::  keeps. A row that already holds one is left alone, so a second
::  create can never split a ship across two buyers.
::
++  do-set-stripe-customer
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-stripe-customer:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-stripe-customer' p.got '')
  =/  c  p.got
  =/  who=@t  (scot %p ship.c)
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir ship.c) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (refuse 'set-stripe-customer' 'ship: no such account' who)
  ?.  =('' stripe-customer.u.a)
    (note-then-no 'set-stripe-customer' 'already set' who)
  =/  row=account:arm  u.a(stripe-customer customer.c)
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir ship.c) %'account.json') [[/ %json] (en-account:arm row)])
  ;<  ~  bind:m  (do-write-view ship.c)
  ;<  ~  bind:m  (note 'set-stripe-customer' & customer.c who --0)
  (pure:m &)
::  +do-clear-subscription: Stripe says the subscription is gone, or the
::  owner says so. The ledger and the balance are untouched.
::
++  do-clear-subscription
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-clear-subscription:arm jon)
  ?:  ?=(%| -.got)  (refuse 'clear-subscription' p.got '')
  =/  who=@p  p.got
  =/  txt=@t  (scot %p who)
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (refuse 'clear-subscription' 'ship: no such account' txt)
  ?:  =('' stripe-subscription.u.a)
    (note-then-no 'clear-subscription' 'no subscription' txt)
  =/  row=account:arm  u.a(plan '', stripe-subscription '', renews ~)
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir who) %'account.json') [[/ %json] (en-account:arm row)])
  ;<  ~  bind:m  (do-write-view who)
  ;<  ~  bind:m  (note 'clear-subscription' & '' txt --0)
  (pure:m &)
::  +do-open-account: a fresh account at zero, or a no-op when it is
::  already open
::
++  do-open-account
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-account:arm jon)
  ?:  ?=(%| -.got)  (refuse 'open-account' p.got '')
  =/  who=@p  p.got
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir who) %'account.json'))
  =/  held=(unit account:arm)  (de-account:arm aj)
  ::  a closed account is not reopened by a poke from the ship it
  ::  belongs to; the owner alone can undo a close
  ?:  ?&(?=(^ held) closed.u.held)
    (refuse 'open-account' 'account closed' (scot %p who))
  ;<  made=?  bind:m  (ensure-account who)
  ::  its group in groups.json before the view it lets the ship read
  ;<  ~  bind:m  lay-groups
  ;<  ~  bind:m  (do-write-view who)
  ;<  ~  bind:m
    (note 'open-account' & ?:(made '' 'already open') (scot %p who) --0)
  (pure:m &)
::  +ensure-account: the account directory, its row and its key table.
::  Answers whether it had to make them.
::
++  ensure-account
  |=  who=@p
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  ex=?  bind:m  (peek-exists:io (rf 0 (acct-dir who) %'account.json'))
  ?:  ex  (pure:m |)
  ;<  ~  bind:m  (ensure-dirs 0 / ~[%accounts (scot %p who) %ledger])
  ;<  now=@da  bind:m  get-time:io
  =/  row=account:arm  [who --0 now ~ | '' '' '' ~]
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir who) %'account.json') [[/ %json] (en-account:arm row)])
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'keys.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'pending.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'checkouts.json') [[/ %json] [%o ~]])
  (pure:m &)
::  +live-account: the account row when it is open and not closed
::
++  live-account
  |=  who=@p
  =/  m  (fiber:fiber:nexus ,(unit account:arm))
  ^-  form:m
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (pure:m ~)
  ?:  closed.u.a  (pure:m ~)
  (pure:m a)
::  +rows-in: the ledger grubs in a ball, each with its grub name
::
++  rows-in
  |=  b=ball:tarball
  ^-  (list [name=@ta =row:arm])
  ?~  fil.b  ~
  %+  murn  ~(tap by contents.u.fil.b)
  |=  [nam=@ta c=[=sang:tarball gain=? bang=(unit tang)]]
  ^-  (unit [@ta row:arm])
  =/  r=(unit row:arm)  (read-row:arm (sang-noun:tarball sang.c))
  ?~(r ~ `[nam u.r])
::  +ledger-of: every row on an account, in no order
::
++  ledger-of
  |=  [up=@ud who=@p]
  =/  m  (fiber:fiber:nexus ,(list [name=@ta =row:arm]))
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rv up (ledger-dir who)) ~)
  ?.  ?=([%ball *] vw)  (pure:m ~)
  (pure:m (rows-in ball.vw))
::  +has-ref: a credit or a refund with this ref is already recorded,
::  so a webhook delivered twice credits once
::
++  has-ref
  |=  [rows=(list [name=@ta =row:arm]) ref=@t]
  ^-  ?
  |-  ^-  ?
  ?~  rows  |
  ?:  =(ref ref.row.i.rows)  &
  $(rows t.rows)
::  +free-name: the grub name for a new row, n bumped while the name is
::  taken, so two rows in the same second never collide
::
++  free-name
  |=  [rows=(list [name=@ta =row:arm]) at=@da n=@ud]
  ^-  @ta
  (free-in (sy (turn rows |=([nam=@ta =row:arm] nam))) at n)
::  +free-in: the same against a set of names already spoken for, which
::  is what writing several rows in one op needs
::
++  free-in
  |=  [taken=(set @ta) at=@da n=@ud]
  ^-  @ta
  |-  ^-  @ta
  =/  nam=@ta  (row-name:arm at n)
  ?.  (~(has in taken) nam)  nam
  $(n +(n))
::  +write-row: one ledger grub and the account's cached balance, which
::  is always the fold over every row
::
++  write-row
  |=  [who=@p rows=(list [name=@ta =row:arm]) a=account:arm new=row:arm]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  nam=@ta  (free-name rows at.new 0)
  ;<  ~  bind:m
    (over:io (rf 0 (ledger-dir who) nam) [[/armillary %row] `stored-row:arm`[%1 new]])
  ::  the cached balance moves by the new row alone; compaction refolds
  ::  the whole ledger, which is the truth, so a drift cannot last
  =/  bal=@sd  (sum:si balance.a (fold-balance:arm ~[new]))
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir who) %'account.json') [[/ %json] (en-account:arm a(balance bal))])
  (pure:m ~)
::  +do-credit: money in. A repeated ref is refused, not written twice.
::
++  do-credit
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-credit:arm jon)
  ?:  ?=(%| -.got)  (refuse 'credit' p.got '')
  =/  c  p.got
  =/  who=@t  (scot %p ship.c)
  ;<  a=(unit account:arm)  bind:m  (live-account ship.c)
  ?~  a  (refuse 'credit' 'ship: no open account' who)
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 0 ship.c)
  ?:  (has-ref rows ref.c)  (refuse 'credit' 'ref: already recorded' who)
  ;<  now=@da  bind:m  get-time:io
  =/  new=row:arm  [%credit amount.c 0 '' 0 0 '' rail.c ref.c note.c now]
  ;<  ~  bind:m  (write-row ship.c rows u.a new)
  ;<  ~  bind:m  (do-write-view ship.c)
  ;<  ~  bind:m  (note 'credit' & '' who (sun:si amount.c))
  (pure:m &)
::  +do-refund: money back out. A repeated ref is refused the same way.
::
++  do-refund
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-refund:arm jon)
  ?:  ?=(%| -.got)  (refuse 'refund' p.got '')
  =/  c  p.got
  =/  who=@t  (scot %p ship.c)
  ;<  a=(unit account:arm)  bind:m  (live-account ship.c)
  ?~  a  (refuse 'refund' 'ship: no open account' who)
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 0 ship.c)
  ?:  (has-ref rows ref.c)  (refuse 'refund' 'ref: already recorded' who)
  ;<  now=@da  bind:m  get-time:io
  =/  new=row:arm  [%refund amount.c 0 '' 0 0 '' rail.c ref.c note.c now]
  ;<  ~  bind:m  (write-row ship.c rows u.a new)
  ;<  ~  bind:m  (do-write-view ship.c)
  ;<  ~  bind:m  (note 'refund' & '' who (new:si | amount.c))
  (pure:m &)
::  +do-take-back: what a payment's refund or dispute takes back off the
::  ledger. The credit comes back in proportion to what the rail took
::  back of what the payment charged, so a plan whose credit is not its
::  price, or a payment with tax, gives back what it credited. .source
::  is the ref prefix of this refund or dispute: what it took already
::  is not taken again, and every take-back of the payment together
::  stops at its credit. Weighed here, one at a time, so two webhooks
::  at once take the difference once.
::
++  do-take-back
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  who=(unit @p)  (slaw %p (gs:arm jon 'ship'))
  =/  pay=@t  (gs:arm jon 'payment')
  =/  source=@t  (gs:arm jon 'source')
  =/  ref=@t  (gs:arm jon 'ref')
  =/  legacy=@t  (gs:arm jon 'legacy')
  ?:  |(?=(~ who) =('' pay) =('' source) =('' ref))
    (refuse 'take-back' 'ship, payment, source and ref: required' '')
  =/  txt=@t  (scot %p u.who)
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 0 u.who)
  =/  credit=(unit @ud)  (credited-for rows pay)
  ?~  credit  (note-then-no 'take-back' 'that payment was never credited' txt)
  ?:  &(!=('' legacy) (has-ref rows legacy))
    (note-then-no 'take-back' 'already taken back' txt)
  =/  back=@ud  (gn:arm jon 'back')
  =/  paid=@ud  (gn:arm jon 'paid')
  =/  upto=@ud
    ?:  =(0 paid)  (min u.credit (mul back 10.000))
    (div (mul u.credit (min back paid)) paid)
  =/  taken
    |=  pre=@t
    ^-  @ud
    %+  roll  rows
    |=  [[* r=row:arm] n=@ud]
    ?.  &(?=(%refund kind.r) =(pre (end [3 (met 3 pre)] ref.r)))  n
    (add n amount.r)
  =/  done=@ud  (taken source)
  =/  all=@ud  (add (taken (rap 3 'refund-' pay '-' ~)) (taken (rap 3 'dispute-' pay '-' ~)))
  =/  owed=@ud  (min (sub-floor upto done) (sub-floor u.credit all))
  ?:  =(0 owed)  (note-then-no 'take-back' 'nothing new to take back' txt)
  %-  do-refund
  %-  pairs:enjs:format
  :~  ['ship' s+txt]
      ['amount' (en-num:arm owed)]
      ['rail' s+(gs:arm jon 'rail')]
      ['ref' s+ref]
      ['note' s+(gs:arm jon 'note')]
  ==
++  sub-floor  |=([a=@ud b=@ud] ^-(@ud ?:((gth a b) (sub a b) 0)))
::  +do-debit: what a request cost. Never deduplicated: two identical
::  requests are two charges.
::
++  do-debit
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-debit:arm jon)
  ?:  ?=(%| -.got)  (refuse 'debit' p.got '')
  =/  c  p.got
  =/  who=@t  (scot %p ship.c)
  ;<  a=(unit account:arm)  bind:m  (live-account ship.c)
  ?~  a  (refuse 'debit' 'ship: no open account' who)
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 0 ship.c)
  ;<  now=@da  bind:m  get-time:io
  =/  new=row:arm
    [%debit amount.c cost.c model.c in.c out.c mode.c '' ref.c '' now]
  ;<  ~  bind:m  (write-row ship.c rows u.a new)
  ;<  ~  bind:m  (write-view ship.c | ~)
  ;<  ~  bind:m  (note 'debit' & model.c who (new:si | amount.c))
  (pure:m &)
::  +do-add-key: one minted key. The row arrives hashed; the writer
::  never sees a secret. The index keeps the id to ship map a bearer
::  lookup needs.
::
++  do-add-key
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-key:arm jon)
  ?:  ?=(%| -.got)  (refuse 'add-key' p.got '')
  =/  who=@p  ship.p.got
  =/  k=key:arm  key.p.got
  ;<  a=(unit account:arm)  bind:m  (live-account who)
  ?~  a  (refuse 'add-key' 'ship: no open account' (scot %p who))
  ;<  keys=json  bind:m  (read-json (rf 0 (acct-dir who) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ?:  (~(has by km) id.k)  (refuse 'add-key' 'id: taken' (scot %p who))
  ?:  (gte ~(wyt by km) max-keys:arm)
    (refuse 'add-key' 'keys: over 20' (scot %p who))
  =/  next=json  [%o (~(put by km) id.k (en-key-row:arm k))]
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'keys.json') [[/ %json] next])
  ;<  ~  bind:m  (index-put id.k who)
  ;<  ~  bind:m  (write-view who !(gb:arm jon 'quiet') ~)
  ;<  ~  bind:m  (note 'add-key' & '' (scot %p who) --0)
  (pure:m &)
::  +index-put, +index-del: /key-index.json, a key id to the ship that
::  holds it, so a bearer token finds its account in one read instead
::  of a walk over every account
::
++  index-put
  |=  [id=@t who=@p]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ix=json  bind:m  (read-json (rf 0 / %'key-index.json'))
  =/  im=(map @t json)  ?:(?=([%o *] ix) p.ix ~)
  (over:io (rf 0 / %'key-index.json') [[/ %json] [%o (~(put by im) id s+(scot %p who))]])
++  index-del
  |=  id=@t
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ix=json  bind:m  (read-json (rf 0 / %'key-index.json'))
  =/  im=(map @t json)  ?:(?=([%o *] ix) p.ix ~)
  (over:io (rf 0 / %'key-index.json') [[/ %json] [%o (~(del by im) id)]])
::  +do-drop-key: a revoked key is gone from the table and the index
::
++  do-drop-key
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-drop-key:arm jon)
  ?:  ?=(%| -.got)  (refuse 'drop-key' p.got '')
  =/  who=@p  ship.p.got
  =/  id=@t  id.p.got
  ;<  keys=json  bind:m  (read-json (rf 0 (acct-dir who) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ?.  (~(has by km) id)  (refuse 'drop-key' 'no such key' (scot %p who))
  =/  next=json  [%o (~(del by km) id)]
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'keys.json') [[/ %json] next])
  ;<  ~  bind:m  (index-del id)
  ::  a key revoked before its ship fetched it leaves no secret behind
  ;<  pend=json  bind:m  (read-json (rf 0 (acct-dir who) %'pending.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] pend) p.pend ~)
  ;<  ~  bind:m
    ?.  (~(has by pm) id)  (pure:(fiber:fiber:nexus ,~) ~)
    %+  over:io  (rf 0 (acct-dir who) %'pending.json')
    [[/ %json] [%o (~(del by pm) id)]]
  ;<  ~  bind:m  (do-write-view who)
  ;<  ~  bind:m  (note 'drop-key' & '' (scot %p who) --0)
  (pure:m &)
::  +do-touch-key: last use, stamped by the writer's clock. No note:
::  one an hour per key would only fill the ring.
::
++  do-touch-key
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-touch-key:arm jon)
  ?:  ?=(%| -.got)  (pure:m |)
  =/  who=@p  ship.p.got
  ;<  keys=json  bind:m  (read-json (rf 0 (acct-dir who) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  =/  row=json  (fall (~(get by km) id.p.got) ~)
  ?.  ?=([%o *] row)  (pure:m |)
  ;<  now=@da  bind:m  get-time:io
  =/  next=json  [%o (~(put by p.row) 'used' (en-time:arm now))]
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir who) %'keys.json') [[/ %json] [%o (~(put by km) id.p.got next)]])
  (pure:m |)
::  +do-seen: the ship spoke to us over ames just now. The stamp is the
::  one fact every credit path checks: money is taken only for an @p
::  that has poked the inbox, since ames signs the source and nothing
::  else does. Not a change to the view, so the beacon stays still.
::
++  do-seen
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-account:arm jon)
  ?:  ?=(%| -.got)  (pure:m |)
  =/  who=@p  p.got
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (pure:m |)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir who) %'account.json') [[/ %json] (en-account:arm u.a(seen `now))])
  (pure:m |)
::  +seen-over-ames: money is taken only for an @p that has poked the
::  inbox. The stamp is set by the inbox fiber from the ames source and
::  by nothing else, so a Stripe or BTCPay object naming a ship that
::  never spoke to us credits nothing, whatever it says.
::
++  seen-over-ames
  |=  [up=@ud who=@p]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  aj=json  bind:m  (read-json (rf up (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  (pure:m ?&(?=(^ a) ?=(^ seen.u.a)))
::  +do-close-account: every key revoked, the ledger kept. The account
::  stays readable; nothing more can be spent on it.
::
++  do-close-account
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-account:arm jon)
  ?:  ?=(%| -.got)  (refuse 'close-account' p.got '')
  =/  who=@p  p.got
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (refuse 'close-account' 'ship: no such account' (scot %p who))
  ;<  keys=json  bind:m  (read-json (rf 0 (acct-dir who) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ;<  ~  bind:m  (index-drop-each ~(tap in ~(key by km)))
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'keys.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir who) %'account.json') [[/ %json] (en-account:arm u.a(closed &))])
  ::  a closed account keeps no unfetched secrets
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'pending.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m  (do-write-view who)
  ;<  ~  bind:m  (note 'close-account' & '' (scot %p who) --0)
  (pure:m &)
++  index-drop-each
  |=  ids=(list @t)
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  ids  (pure:m ~)
  ;<  ~  bind:m  (index-del i.ids)
  (index-drop-each t.ids)
::  +do-delete-account: the account and everything else that names the
::  ship: the directory, the key-index entries, its usergroup in
::  groups.json, and the rows in both rings. The tombstone the customer
::  peeks is written last, so a 200 over there never runs ahead of the
::  cull here. The ring row for the deletion itself names no ship, and
::  neither does /tr/last. The owner's delete comes here with no nonce.
::
++  do-delete-account
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-delete-account:arm jon)
  ?:  ?=(%| -.got)  (refuse 'delete-account' p.got '')
  =/  who=@p  ship.p.got
  =/  txt=@t  (scot %p who)
  ::  a customer's delete is weighed again here: the money settled just
  ::  before it, a lease's last spend, can leave the balance below zero,
  ::  and a debt is not deleted with the account it is owed on
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?:  &(!=('' nonce.p.got) ?=(^ a) !(syn:si balance.u.a))
    =/  why=@t  'balance: below zero; top up to settle it, then delete'
    ;<  ~  bind:m  (write-tombstone who nonce.p.got | why)
    (note-then-no 'delete-account' why txt)
  ;<  ex=?  bind:m  (peek-exists:io (rv 0 (acct-dir who)))
  ;<  ~  bind:m  ?.(ex (pure:(fiber:fiber:nexus ,~) ~) (drop-account-files who))
  ::  the account gone, groups.json no longer names its group
  ;<  ~  bind:m  lay-groups
  ;<  ~  bind:m  (scrub-ring %log txt)
  ;<  ~  bind:m  (scrub-ring %inbox txt)
  ;<  ~  bind:m
    ?:  =('' nonce.p.got)  (pure:(fiber:fiber:nexus ,~) ~)
    (write-tombstone who nonce.p.got & '')
  ;<  ~  bind:m  (note 'delete-account' & ?:(ex '' 'no account') '' --0)
  (pure:m &)
::  +drop-account-files: the directory and every key-index entry that
::  names the ship. Its usergroup goes with the next +lay-groups.
::
++  drop-account-files
  |=  who=@p
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  txt=@t  (scot %p who)
  ;<  ix=json  bind:m  (read-json (rf 0 / %'key-index.json'))
  =/  im=(map @t json)  ?:(?=([%o *] ix) p.ix ~)
  =/  kept=(list [@t json])
    (skim ~(tap by im) |=([k=@t v=json] !=(v `json`s+txt)))
  ;<  ~  bind:m
    ?:  =((lent kept) ~(wyt by im))  (pure:(fiber:fiber:nexus ,~) ~)
    (over:io (rf 0 / %'key-index.json') [[/ %json] [%o (malt kept)]])
  ;<  *  bind:m  (cull-soft:io (rv 0 (acct-dir who)))
  (pure:m ~)
::  +scrub-ring: every row naming the ship out of one of the two rings
::
++  scrub-ring
  |=  [name=@ta txt=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ring=json  bind:m  (read-json (rf 0 /tr name))
  =/  rows=(list json)  ?:(?=([%a *] ring) p.ring ~)
  =/  kept=(list json)  (skip rows |=(r=json =(txt (gs:arm r 'ship'))))
  ?:  =((lent kept) (lent rows))  (pure:m ~)
  (over:io (rf 0 /tr name) [[/ %json] a+kept])
::  +tombstone-name: the grub a delete op's answer is filed under. The
::  nonce is checked by the decoder to be a knot.
::
++  tombstone-name
  |=  nonce=@t
  ^-  @ta
  `@ta`(rap 3 nonce '.json' ~)
::  +write-tombstone: a delete op's answer, under the nonce the customer
::  chose, in the one directory any ship may peek. A refusal is
::  answered the same way, with deleted false and the reason.
::
++  write-tombstone
  |=  [who=@p nonce=@t deleted=? why=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  %+  over:io  (rf 0 /tombstones (tombstone-name nonce))
  [[/ %json] (en-tombstone:arm who nonce deleted why now)]
::  +do-tombstone: a refused delete, answered. The account is still
::  there, so the ring row may name the ship.
::
++  do-tombstone
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-tombstone:arm jon)
  ?:  ?=(%| -.got)  (refuse 'tombstone' p.got '')
  =/  c  p.got
  ;<  ~  bind:m  (write-tombstone ship.c nonce.c deleted.c why.c)
  ;<  ~  bind:m  (note 'delete-account' deleted.c why.c (scot %p ship.c) --0)
  (pure:m &)
::  +do-expire-tombstones: a tombstone older than a day goes. The
::  customer that asked has long since read it or given up.
::
++  do-expire-tombstones
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rv 0 /tombstones) ~)
  ?.  ?=([%ball *] vw)  (pure:m |)
  ?~  fil.ball.vw  (pure:m |)
  ;<  now=@da  bind:m  get-time:io
  ;<  n=@ud  bind:m
    (expire-tombs-each ~(tap in ~(key by contents.u.fil.ball.vw)) now 0)
  (pure:m !=(0 n))
++  expire-tombs-each
  |=  [names=(list @ta) now=@da n=@ud]
  =/  m  (fiber:fiber:nexus ,@ud)
  ^-  form:m
  ?~  names  (pure:m n)
  ;<  jon=json  bind:m  (read-json (rf 0 /tombstones i.names))
  =/  at=(unit @da)  (gt:arm jon 'at')
  ?:  &(?=(^ at) (lth now (add u.at ~d1)))  (expire-tombs-each t.names now n)
  ;<  *  bind:m  (cull-soft:io (rf 0 /tombstones i.names))
  (expire-tombs-each t.names now +(n))
::  +do-refund-due: a bitcoin payment that landed on an account being
::  deleted, kept for the owner to refund by hand: the invoice id and
::  the amount, and nothing about the ship. One document, keyed by
::  the id, since a BTCPay id is not a knot.
::
++  do-refund-due
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  id=@t  (gs:arm jon 'id')
  ?:  |(=('' id) (gth (met 3 id) max-id:arm))
    (refuse 'refund-due' 'id: 1 to 64 bytes' '')
  ;<  cur=json  bind:m  (read-json (rf 0 / %'refunds-due.json'))
  =/  rm=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  ?:  (~(has by rm) id)  (note-then-no 'refund-due' 'already recorded' '')
  ;<  now=@da  bind:m  get-time:io
  =/  amount=@ud  (gn:arm jon 'amount')
  =/  row=json
    %-  pairs:enjs:format
    :~  ['id' s+id]
        ['rail' s+(gs:arm jon 'rail')]
        ['amount' (en-num:arm amount)]
        ['at' (en-time:arm now)]
    ==
  ;<  ~  bind:m
    (over:io (rf 0 / %'refunds-due.json') [[/ %json] [%o (~(put by rm) id row)]])
  ;<  ~  bind:m  (note 'refund-due' & id '' (sun:si amount))
  (pure:m &)
::  +do-drop-refund-due: the owner says it is refunded
::
++  do-drop-refund-due
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  id=@t  (gs:arm jon 'id')
  ;<  cur=json  bind:m  (read-json (rf 0 / %'refunds-due.json'))
  =/  rm=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  ?.  (~(has by rm) id)  (note-then-no 'drop-refund-due' 'no such refund' '')
  ;<  ~  bind:m
    (over:io (rf 0 / %'refunds-due.json') [[/ %json] [%o (~(del by rm) id)]])
  ;<  ~  bind:m  (note 'drop-refund-due' & id '' --0)
  (pure:m &)
::  +do-rebuild: refold every account's cached balance from its ledger,
::  so a balance that drifted is repaired from the rows that are the
::  truth
::
++  do-rebuild
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rv 0 /accounts) ~)
  ?.  ?=([%ball *] vw)  (note-then-no 'rebuild' 'no accounts' '')
  =/  ships=(list @ta)  ~(tap in ~(key by dir.ball.vw))
  ;<  ~  bind:m  (rebuild-each ships)
  ::  and every account's group in groups.json, made whole again
  ;<  ~  bind:m  lay-groups
  ;<  ~  bind:m  (note 'rebuild' & '' '' --0)
  (pure:m &)
++  rebuild-each
  |=  ships=(list @ta)
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  ships  (pure:m ~)
  =/  who=(unit @p)  (slaw %p i.ships)
  ?~  who  (rebuild-each t.ships)
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir u.who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (rebuild-each t.ships)
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 0 u.who)
  =/  bal=@sd  (fold-balance:arm (turn rows |=([nam=@ta r=row:arm] r)))
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir u.who) %'account.json') [[/ %json] (en-account:arm u.a(balance bal))])
  (rebuild-each t.ships)
::  ==  the account view, on the vendor
::
::  +public-url-of: where a customer reaches this vendor over HTTP. An
::  unset public url means the dev ship, which is where the gate runs.
::
++  public-url-of
  |=  sj=json
  ^-  @t
  =/  u=@t  (gs:arm sj 'public_url')
  ?:(=('' u) 'http://localhost:8080' u)
::  +newest-first: ledger rows by time, newest first, the grub name
::  breaking a tie so two rows in one second keep a stable order
::
++  newest-first
  |=  rows=(list [name=@ta =row:arm])
  ^-  (list row:arm)
  %+  turn
    %+  sort  rows
    |=  [x=[name=@ta =row:arm] y=[name=@ta =row:arm]]
    ^-  ?
    ?:  =(at.row.x at.row.y)  (aor name.y name.x)
    (gth at.row.x at.row.y)
  |=([nam=@ta r=row:arm] r)
::  +do-op-write-view: the write-view op, which is a refresh and nothing
::  else
::
++  do-op-write-view
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-view:arm jon)
  ?:  ?=(%| -.got)  (refuse 'write-view' p.got '')
  ;<  ~  bind:m  (do-write-view p.got)
  (pure:m &)
::  +do-write-view: the account as its own ship reads it, written whole.
::  Every writer op that touches an account ends here, so the view is
::  never stale and the customer never has to ask twice.
::
::    The one secret that crosses the wire is in keys_pending, and it is
::    there because the ship it belongs to is the only ship that may
::    peek this file.
::
++  do-write-view  |=(who=@p (write-view who & ~))
::  +write-view: the view, .push says whether the customer is told of it
::  at once, and .extra carries a checkout row pushed directly with the
::  nudge so the customer does not wait on a second round trip.
::
++  write-view
  |=  [who=@p push=? extra=(unit json)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (pure:m ~)
  ;<  keys=json  bind:m  (read-json (rf 0 (acct-dir who) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  =/  key-rows=(list json)
    %+  murn  ~(tap by km)
    |=  [id=@t j=json]
    ^-  (unit json)
    =/  k=(unit key:arm)  (de-key:arm j)
    ?~(k ~ `(en-key-public:arm u.k))
  ;<  pend=json  bind:m  (read-json (rf 0 (acct-dir who) %'pending.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] pend) p.pend ~)
  =/  pend-rows=(list [nonce=@t id=@t name=@t secret=@t])
    %+  turn  ~(tap by pm)
    |=  [id=@t j=json]
    ^-  [@t @t @t @t]
    [(gs:arm j 'nonce') id (gs:arm j 'name') (gs:arm j 'secret')]
  ;<  cj=json  bind:m  (read-json (rf 0 (acct-dir who) %'checkouts.json'))
  ;<  lj=json  bind:m  (read-json (rf 0 (acct-dir who) %'lease.json'))
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 0 who)
  =/  newest=(list json)  (turn (scag 50 (newest-first rows)) en-row:arm)
  ;<  old=json  bind:m  (read-json (rf 0 (acct-dir who) %'view.json'))
  ;<  sj=json  bind:m  (read-json (rf 0 / %'settings.json'))
  ;<  now=@da  bind:m  get-time:io
  ;<  lease=json  bind:m  (lease-view (de-lease:arm lj))
  ::  the customer's own view says whether it has a subscription and
  ::  when it renews, and never the Stripe ids: those are the vendor's
  =/  subs=json
    (en-subscription:arm stripe-subscription.u.a renews.u.a |)
  =/  v=view:arm
    :*  who
        balance.u.a
        plan.u.a
        subs
        key-rows
        pend-rows
        lease
        (gs:arm lj 'error')
        (recent-checkouts cj now ~d30)
        newest
        (public-url-of sj)
        +((gn:arm old 'rev'))
        now
    ==
  ::  the vendor's suggested models ride in every view, so a customer
  ::  reads them on its next pass, and whether it may search through
  ::  this vendor: a search address with no Brave key behind it would
  ::  take an app's own search away for nothing
  ;<  sug0=json  bind:m  (read-json (rf 0 / %'suggested.json'))
  ;<  our=@p  bind:m  get-our:io
  ;<  sug=json  bind:m
    ?:  =(who our)  (pure:(fiber:fiber:nexus ,json) sug0)
    ;<  pm=(map @t provider:arm)  bind:(fiber:fiber:nexus ,json)  (providers-of 0)
    ;<  cat=(list model-row:arm)  bind:(fiber:fiber:nexus ,json)  (catalog-of 0)
    =/  reins-ms=(set @t)
      %-  silt
      %+  murn  cat
      |=  r=model-row:arm
      =/  p=(unit provider:arm)  (~(get by pm) provider.r)
      ?:(&(?=(^ p) ?=(%reins kind.u.p)) `id.r ~)
    (pure:(fiber:fiber:nexus ,json) (strip-reins-suggested:arm sug0 reins-ms))
  ;<  bj=json  bind:m  (read-json (rf 0 / %'brave.json'))
  ::  ninety days of the account's use, a row a day, for its Data view:
  ::  the ledger in the view is the newest fifty rows only
  =/  daily=json  (daily-usage:arm (turn rows |=([n=@ta r=row:arm] r)) now 90 |)
  =/  u30=json  (sum-daily-30:arm daily)
  =/  min-t0=@ud  (gn:arm sj 'min_topup')
  =/  min-t=@ud  ?:((gth min-t0 0) min-t0 5.000.000)
  =/  vj=json  (en-view:arm v)
  =?  vj  ?=([%o *] vj)
    :-  %o
    %-  ~(gas by p.vj)
    :~  ['suggested' sug]
        ['search_offered' b+!=('' (gs:arm bj 'key'))]
        ['daily' daily]
        ['usage_30d' u30]
        ['min_topup' (en-num:arm min-t)]
    ==
  ::  status.json is what a customer reads on every pass: the view less
  ::  the daily series, with the newest twenty ledger rows and the
  ::  checkouts open or of the last day. Under grubbery's 8 KB inline
  ::  limit a remote read is one round trip; the whole view took tens of
  ::  seconds. history.json is the rest, for the Data view. view.json
  ::  stays whole for customers from before the split.
  =/  sj0=json
    ?.  ?=([%o *] vj)  vj
    :-  %o
    %-  ~(gas by (~(del by p.vj) 'daily'))
    :~  ['ledger' a+(scag 20 newest)]
        ['checkouts' (trim-status-checkouts:arm (recent-checkouts cj now ~d1))]
    ==
  =/  sj=json  (fit-status-json:arm sj0)
  =/  hj=json
    (pairs:enjs:format ~[['ledger' a+newest] ['daily' daily] ['rev' (gj:arm vj 'rev')]])
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'view.json') [[/ %json] vj])
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'status.json') [[/ %json] sj])
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'history.json') [[/ %json] hj])
  ::  the customer is told at once, if it has spoken to us this week: a
  ::  ship long gone would only gather nudges in ames
  =/  recent=?  ?~(seen.u.a | (gth (add u.seen.u.a ~d7) now))
  ?.  &(push recent)  (pure:m ~)
  =/  pfields=(list [@t json])
    :-  ['ship' s+(scot %p who)]
    ?~  extra  ~
    ~[['checkout' u.extra] ['rev' (gj:arm vj 'rev')]]
  ;<  *  bind:m
    (poke-soft:io (rf 0 / %'push.sig') [[/ %json] (pairs:enjs:format pfields)])
  (pure:m ~)
::  +do-set-suggested: the vendor's suggested models, with a revision
::  that moves on every change, then every account's view written
::  again so each customer reads the new ones on its next pass. The
::  route checked every model against the catalog before this.
::
++  do-set-suggested
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-suggestion:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-suggested' p.got '')
  ;<  old=json  bind:m  (read-json (rf 0 / %'suggested.json'))
  =/  doc=json  (en-suggestion:arm +((gn:arm old 'rev')) p.got)
  ?:  ?&  =((gj:arm old 'tiers') (gj:arm doc 'tiers'))
          =((gj:arm old 'features') (gj:arm doc 'features'))
      ==
    (note-then-no 'set-suggested' 'unchanged' '')
  ::  every view carries the revision; the tick rewrites the ones behind,
  ::  one writer step each, so a change does not hold every call up
  ;<  ~  bind:m  (over:io (rf 0 / %'suggested.json') [[/ %json] doc])
  ;<  ~  bind:m  (note 'set-suggested' & (scot %ud (gn:arm doc 'rev')) '' --0)
  (pure:m &)
::  +do-set-brave: the vendor's Brave key and address. An absent key
::  keeps the stored one and a JSON null clears it; a blank address is
::  Brave's own.
::
++  do-set-brave
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  doc=json  (gj:arm jon 'doc')
  ?.  ?=([%o *] doc)  (refuse 'set-brave' 'doc: an object' '')
  ?.  (wholes:arm doc ~['cost'])  (refuse 'set-brave' 'cost: whole microdollars' '')
  ;<  old=json  bind:m  (read-json (rf 0 / %'brave.json'))
  =/  kj=json  (gj:arm doc 'key')
  =/  key=@t
    ?.  (has-key:arm doc 'key')  (gs:arm old 'key')
    ?:  ?=(~ kj)  ''
    ?.  ?=([%s *] kj)  (gs:arm old 'key')
    ?:(=('' p.kj) (gs:arm old 'key') p.kj)
  =/  url=@t  ?:((has-key:arm doc 'url') (gs:arm doc 'url') (gs:arm old 'url'))
  ::  what one search costs the vendor, in microdollars; kept unless set
  =/  cost=@ud  ?:((has-key:arm doc 'cost') (gn:arm doc 'cost') (brave-cost:arm old))
  ;<  ~  bind:m
    %+  over:io  (rf 0 / %'brave.json')
    [[/ %json] (pairs:enjs:format ~[['key' s+key] ['url' s+url] ['cost' (en-num:arm cost)]])]
  ::  a key set or removed changes what every customer may search with;
  ::  the tick rewrites the views whose search_offered is behind
  ::  the audit row says whether a key is set, never the key
  ;<  ~  bind:m  (note 'set-brave' & ?:(=('' key) 'no key' 'key set') '' --0)
  (pure:m &)
::  +do-count-search: one Brave search on an account, counted by month.
::  The beacon does not move: a count is not something the page redraws.
::
++  do-count-search
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  who=(unit @p)  (slaw %p (gs:arm jon 'ship'))
  ?~  who  (refuse 'count-search' 'ship: not an @p' '')
  ;<  now=@da  bind:m  get-time:io
  =/  month=@t  (end [3 7] (en-iso:arm now))
  ;<  sj=json  bind:m  (read-json (rf 0 / %'searches.json'))
  =/  all=(map @t json)  ?:(?=([%o *] sj) p.sj ~)
  =/  name=@t  (scot %p u.who)
  =/  mine=json  (~(gut by all) name [%o ~])
  =/  next=json
    [%o (~(put by ?:(?=([%o *] mine) p.mine ~)) month (en-num:arm +((gn:arm mine month))))]
  ;<  ~  bind:m  (over:io (rf 0 / %'searches.json') [[/ %json] [%o (~(put by all) name next)]])
  (pure:m |)
::  +lease-view: the lease as its own ship reads it, or null. The base
::  url and the model list come from the provider that minted the key,
::  so a client has everything it needs in one object.
::
++  lease-view
  |=  held=(unit lease:arm)
  =/  m  (fiber:fiber:nexus ,json)
  ^-  form:m
  ?~  held  (pure:m ~)
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 0)
  =/  p=(unit provider:arm)  (~(get by pm) provider.u.held)
  =/  base=@t  ?~(p '' base-url.u.p)
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 0)
  =/  mine=(list model-row:arm)
    %+  skim  cat
    |=(r=model-row:arm &(enabled.r =(provider.u.held provider.r) !(is-transcription:arm r)))
  (pure:m (en-lease-view:arm u.held base (turn mine |=(r=model-row:arm id.r))))
::  +do-set-pending: a minted key waiting for its ship to fetch it. The
::  secret lives in pending.json and in the view, and nowhere else.
::
++  do-set-pending
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-pending:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-pending' p.got '')
  =/  c  p.got
  =/  who=@t  (scot %p ship.c)
  ;<  keys=json  bind:m  (read-json (rf 0 (acct-dir ship.c) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ::  add-key lands first. If the writer refused it, over twenty or on a
  ::  closed account, the secret must not be left waiting for nobody.
  ?.  (~(has by km) id.c)  (refuse 'set-pending' 'id: no such key' who)
  ;<  pend=json  bind:m  (read-json (rf 0 (acct-dir ship.c) %'pending.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] pend) p.pend ~)
  ;<  now=@da  bind:m  get-time:io
  =/  row=json
    %-  pairs:enjs:format
    :~  ['nonce' s+nonce.c]
        ['name' s+name.c]
        ['secret' s+secret.c]
        ['made' (en-time:arm now)]
    ==
  ;<  ~  bind:m
    %+  over:io  (rf 0 (acct-dir ship.c) %'pending.json')
    [[/ %json] [%o (~(put by pm) id.c row)]]
  ;<  ~  bind:m  (do-write-view ship.c)
  ::  the audit row names the op and the ship, never the secret
  ;<  ~  bind:m  (note 'set-pending' & '' who --0)
  (pure:m &)
::  +do-drop-pending: the customer says it has the key, so the secret
::  leaves the vendor
::
++  do-drop-pending
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-drop-pending:arm jon)
  ?:  ?=(%| -.got)  (refuse 'drop-pending' p.got '')
  =/  who=@p  ship.p.got
  =/  txt=@t  (scot %p who)
  ;<  pend=json  bind:m  (read-json (rf 0 (acct-dir who) %'pending.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] pend) p.pend ~)
  ?.  (~(has by pm) id.p.got)  (note-then-no 'drop-pending' 'nothing pending' txt)
  ;<  ~  bind:m
    %+  over:io  (rf 0 (acct-dir who) %'pending.json')
    [[/ %json] [%o (~(del by pm) id.p.got)]]
  ;<  ~  bind:m  (do-write-view who)
  ;<  ~  bind:m  (note 'drop-pending' & '' txt --0)
  (pure:m &)
::  +do-set-checkout: one checkout row on an account, keyed by the nonce
::  the customer chose, so the same nonce answers the same row
::
++  do-set-checkout
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-checkout:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-checkout' p.got '')
  =/  c  p.got
  =/  who=@t  (scot %p ship.c)
  ;<  a=(unit account:arm)  bind:m  (live-account ship.c)
  ?~  a  (refuse 'set-checkout' 'ship: no open account' who)
  ;<  cj=json  bind:m  (read-json (rf 0 (acct-dir ship.c) %'checkouts.json'))
  =/  cm=(map @t json)  ?:(?=([%o *] cj) p.cj ~)
  =/  old=json  (fall (~(get by cm) nonce.c) ~)
  ::  "if_status": write only if the row still has it, so a cancel that
  ::  read the row before a payment landed never overwrites the payment
  =/  want=@t  (gs:arm jon 'if_status')
  ?:  &(!=('' want) !=(want (gs:arm old 'status')))
    (note-then-no 'set-checkout' 'status moved' who)
  =/  row=json
    %-  pairs:enjs:format
    :~  ['nonce' s+nonce.c]
        ['rail' s+rail.c]
        ['plan' s+plan.c]
        ['amount' (en-num:arm amount.c)]
        ['url' s+url.c]
        ['sid' s+sid.c]
        ['intent' s+intent.c]
        ['expires' (en-time:arm expires.c)]
        ['status' s+status.c]
        ['note' s+note.c]
    ==
  ?:  =(old row)  (note-then-no 'set-checkout' 'unchanged' who)
  ;<  ~  bind:m
    %+  over:io  (rf 0 (acct-dir ship.c) %'checkouts.json')
    [[/ %json] [%o (~(put by cm) nonce.c row)]]
  ;<  ~  bind:m  (write-view ship.c & `row)
  ;<  ~  bind:m  (note 'set-checkout' & status.c who --0)
  (pure:m &)
::  ==  the lease, on the vendor
::
::  +do-set-lease: the row a mint answered, written whole. The
::  plaintext key lands in lease.json and in that ship's own view, and
::  nowhere else.
::
++  do-set-lease
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-lease:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-lease' p.got '')
  =/  who=@p  ship.p.got
  =/  txt=@t  (scot %p who)
  ;<  a=(unit account:arm)  bind:m  (live-account who)
  ?~  a  (refuse 'set-lease' 'ship: no open account' txt)
  ::  two mints at once (the tick and the customer's ask) keep the first;
  ::  the second fiber finds its key not stored and deletes it upstream
  ;<  cur=json  bind:m  (read-json (rf 0 (acct-dir who) %'lease.json'))
  =/  had=(unit lease:arm)  (de-lease:arm cur)
  ?:  &(?=(^ had) !=(hash.u.had hash.lease.p.got))
    (refuse 'set-lease' 'a lease is already held' txt)
  ;<  ~  bind:m
    %+  over:io  (rf 0 (acct-dir who) %'lease.json')
    [[/ %json] (en-lease:arm lease.p.got)]
  ;<  ~  bind:m  (do-write-view who)
  ::  the audit row names the hash: the key is never here
  ;<  ~  bind:m  (note 'set-lease' & hash.lease.p.got txt --0)
  (pure:m &)
::  +do-drop-lease: the row goes. Deleting the key upstream is the
::  caller's half, since the writer cannot fetch.
::
++  do-drop-lease
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-drop-lease:arm jon)
  ?:  ?=(%| -.got)  (refuse 'drop-lease' p.got '')
  =/  who=@p  p.got
  =/  txt=@t  (scot %p who)
  ;<  cur=json  bind:m  (read-json (rf 0 (acct-dir who) %'lease.json'))
  ?:  =([%o ~] cur)  (note-then-no 'drop-lease' 'no lease' txt)
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir who) %'lease.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m  (do-write-view who)
  ;<  ~  bind:m  (note 'drop-lease' & '' txt --0)
  (pure:m &)
::  +do-touch-lease: what a reconcile learned. A limit or a disabled
::  the caller left out is kept as it was, which is what a patch that
::  failed needs: the row must not claim a cap upstream never took.
::
++  do-touch-lease
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-touch-lease:arm jon)
  ?:  ?=(%| -.got)  (refuse 'touch-lease' p.got '')
  =/  c  p.got
  =/  txt=@t  (scot %p ship.c)
  ;<  cur=json  bind:m  (read-json (rf 0 (acct-dir ship.c) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm cur)
  ?~  held  (note-then-no 'touch-lease' 'no lease' txt)
  ::  a reconcile of a key since dropped and replaced must not write its
  ::  usage into the new key's row, or the new key's spend up to it goes
  ::  uncharged
  ?:  &(!=('' hash.c) !=(hash.c hash.u.held))  (note-then-no 'touch-lease' 'another key' txt)
  =/  row=lease:arm
    %=  u.held
      usage-seen  (max usage-seen.u.held usage-seen.c)
      limit       ?~(limit.c limit.u.held u.limit.c)
      disabled    ?~(disabled.c disabled.u.held u.disabled.c)
      checked     checked.c
    ==
  =/  doc=json  (en-lease:arm row)
  ?:  =(cur doc)  (pure:m |)
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir ship.c) %'lease.json') [[/ %json] doc])
  ::  no audit row: a tick touches every leased account every ten
  ::  minutes and one row a pass would flush the ring
  ;<  ~  bind:m  (do-write-view ship.c)
  (pure:m &)
::  +do-hold: a paid call's worst case set aside while it runs, or let
::  go when it ends. The balance is weighed here, in the writer, so
::  calls that arrive together are weighed one after another: a hold
::  the balance cannot cover is written as a refusal, which the call
::  reads back and answers 402. No audit row: one a call would flush
::  the ring.
::
++  do-hold
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  who=(unit @p)  (slaw %p (gs:arm jon 'ship'))
  =/  n=@t  (gs:arm jon 'nonce')
  ?:  |(?=(~ who) =('' n))  (refuse 'hold' 'ship and nonce: required' '')
  ;<  hj=json  bind:m  (read-json (rf 0 (acct-dir u.who) %'holds.json'))
  =/  hm=(map @t json)  ?:(?=([%o *] hj) p.hj ~)
  ;<  now=@da  bind:m  get-time:io
  =/  release=?  (gb:arm jon 'release')
  ;<  why=@t  bind:m
    ?:  release  (pure:(fiber:fiber:nexus ,@t) '')
    (spend-why u.who hm)
  =/  next=(map @t json)
    ?:  release  (~(del by hm) n)
    %+  ~(put by hm)  n
    ?.  =('' why)  (pairs:enjs:format ~[['refused' s+why] ['at' (en-time:arm now)]])
    (pairs:enjs:format ~[['amount' (numb:enjs:format (gn:arm jon 'amount'))] ['at' (en-time:arm now)]])
  ?:  =(next hm)  (pure:m |)
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir u.who) %'holds.json') [[/ %json] [%o next]])
  (pure:m &)
::  +recent-checkouts: what a view carries of checkouts.json, the rows
::  of the last .window and any still open. Paid rows are kept on
::  file for good, and the view need not carry them all.
::
++  recent-checkouts
  |=  [cj=json now=@da window=@dr]
  ^-  json
  ?.  ?=([%o *] cj)  cj
  :-  %o
  %-  malt
  %+  skim  ~(tap by p.cj)
  |=  [k=@t row=json]
  =/  status=@t  (gs:arm row 'status')
  ?:  |(=('pending' status) =('processing' status))  &
  =/  when=(unit @da)  (gt:arm row 'expires')
  |(?=(~ when) (gth (add u.when window) now))
::  +drop-holds: every account's holds let go, at a clean start
::
++  drop-holds
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vw=(unit view:nexus)  bind:m  (peek-soft:io (rv 0 /accounts) ~)
  ?.  ?=([~ %ball *] vw)  (pure:m ~)
  (drop-holds-each ~(tap in ~(key by dir.ball.u.vw)))
++  drop-holds-each
  |=  ships=(list @ta)
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  ships  (pure:m ~)
  =/  who=(unit @p)  (slaw %p i.ships)
  ?~  who  (drop-holds-each t.ships)
  ;<  hj=json  bind:m  (read-json (rf 0 (acct-dir u.who) %'holds.json'))
  ;<  ~  bind:m
    ?.  &(?=([%o *] hj) ?=(^ p.hj))  (pure:(fiber:fiber:nexus ,~) ~)
    (over:io (rf 0 (acct-dir u.who) %'holds.json') [[/ %json] [%o ~]])
  (drop-holds-each t.ships)
::  +spend-why: why a ship may not start another paid call, or blank.
::  What it may spend is its balance less the holds already granted and
::  what its live lease may still spend at the markup, since both draw
::  on the one balance. A call starts while anything is left, and its
::  hold then weighs on the next.
::
++  spend-why
  |=  [who=@p hm=(map @t json)]
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ;<  a=(unit account:arm)  bind:m  (live-account who)
  ?~  a  (pure:m 'ship: no open account')
  ?:  |(!(syn:si balance.u.a) =(--0 balance.u.a))  (pure:m 'balance: empty')
  =/  held=@ud
    %+  roll  ~(val by hm)
    |=([j=json n=@ud] ?:((has-key:arm j 'refused') n (add n (gn:arm j 'amount'))))
  ;<  s=settings:arm  bind:m  (settings-of 0)
  ;<  lj=json  bind:m  (read-json (rf 0 (acct-dir who) %'lease.json'))
  =/  l=(unit lease:arm)  (de-lease:arm lj)
  =/  out=@ud
    ?~  l  0
    ?:  |(disabled.u.l (lte limit.u.l usage-seen.u.l))  0
    (debit-for:aopen limit.u.l usage-seen.u.l markup.s)
  =/  left=@sd  (dif:si balance.u.a (sun:si (add held out)))
  ?:  |(!(syn:si left) =(--0 left))
    (pure:m ?:(=(0 out) 'balance: in use by calls in flight' 'balance: held by your lease; call through it'))
  (pure:m '')
::  +do-expire-holds: a hold older than twelve minutes goes. The proxy
::  waits ten for an answer, so one this old belongs to a call whose
::  fiber died before it let go.
::
++  do-expire-holds
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  who=(unit @p)  (slaw %p (gs:arm jon 'ship'))
  ?~  who  (refuse 'expire-holds' 'ship: not an @p' '')
  ;<  hj=json  bind:m  (read-json (rf 0 (acct-dir u.who) %'holds.json'))
  ?.  ?=([%o *] hj)  (pure:m |)
  ;<  now=@da  bind:m  get-time:io
  =/  next=(map @t json)
    %-  malt
    %+  skim  ~(tap by p.hj)
    |=  [k=@t j=json]
    =/  at=(unit @da)  (gt:arm j 'at')
    &(?=(^ at) (gth (add u.at ~m12) now))
  ?:  =(next p.hj)  (pure:m |)
  ;<  ~  bind:m  (over:io (rf 0 (acct-dir u.who) %'holds.json') [[/ %json] [%o next]])
  (pure:m &)
::  +do-lease-spend: what a lease key has spent, as the provider read
::  it: the part past what this row last recorded is charged at the
::  markup and recorded, in one writer step, so reconciles that read
::  the same usage at once charge it once. Usage never goes backwards.
::
++  do-lease-spend
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  who=(unit @p)  (slaw %p (gs:arm jon 'ship'))
  ?~  who  (refuse 'lease-spend' 'ship: not an @p' '')
  =/  txt=@t  (scot %p u.who)
  =/  usage=@ud  (gn:arm jon 'usage')
  ;<  cur=json  bind:m  (read-json (rf 0 (acct-dir u.who) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm cur)
  ?~  held  (note-then-no 'lease-spend' 'no lease' txt)
  ?.  =(hash.u.held (gs:arm jon 'hash'))  (refuse 'lease-spend' 'another key' txt)
  ?.  (gth usage usage-seen.u.held)  (pure:m |)
  ;<  s=settings:arm  bind:m  (settings-of 0)
  =/  owed=@ud  (debit-for:aopen usage usage-seen.u.held markup.s)
  ;<  ~  bind:m
    %+  over:io  (rf 0 (acct-dir u.who) %'lease.json')
    [[/ %json] (en-lease:arm u.held(usage-seen usage))]
  ;<  now=@da  bind:m  get-time:io
  %-  do-debit
  %-  pairs:enjs:format
  :~  ['op' s+'debit']
      ['ship' s+txt]
      ['amount' (en-num:arm owed)]
      ['cost' (en-num:arm (sub usage usage-seen.u.held))]
      ['model' s+'openrouter']
      ['in' (en-num:arm 0)]
      ['out' (en-num:arm 0)]
      ['mode' s+'lease']
      ['ref' s+(crip (weld "lease-" (a-co:co (unix-secs:arm now))))]
  ==
::  +do-set-lease-error: why the last lease op did not work, kept
::  beside the lease so the customer reads it in its own view. A blank
::  why clears it, which every success does.
::
++  do-set-lease-error
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-lease-error:arm jon)
  ?:  ?=(%| -.got)  (refuse 'lease-error' p.got '')
  =/  who=@p  ship.p.got
  =/  txt=@t  (scot %p who)
  ;<  ex=?  bind:m  (peek-exists:io (rf 0 (acct-dir who) %'account.json'))
  ?.  ex  (refuse 'lease-error' 'ship: no such account' txt)
  ;<  cur=json  bind:m  (read-json (rf 0 (acct-dir who) %'lease.json'))
  =/  lm=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  =/  doc=json
    ?:  =('' why.p.got)  [%o (~(del by lm) 'error')]
    [%o (~(put by lm) 'error' s+why.p.got)]
  ::  an error repeated is still an answer to the op that just ran, so
  ::  the view is rewritten and its rev moves; the customer's route
  ::  waits on that rev and would otherwise wait for nothing
  ?:  &(=(cur doc) =('' why.p.got))  (pure:m |)
  ;<  ~  bind:m
    ?:  =(cur doc)  (pure:(fiber:fiber:nexus ,~) ~)
    (over:io (rf 0 (acct-dir who) %'lease.json') [[/ %json] doc])
  ;<  ~  bind:m  (do-write-view who)
  (pure:m &)
::  ==  housekeeping, on the vendor
::
::  +do-expire-checkouts: a checkout whose window has run out is
::  expired, so a customer's view never offers a url a rail has already
::  forgotten. A paid or refused row is left as it is.
::
++  do-expire-checkouts
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rv 0 /accounts) ~)
  ?.  ?=([%ball *] vw)  (pure:m |)
  ;<  now=@da  bind:m  get-time:io
  ;<  n=@ud  bind:m  (expire-each ~(tap in ~(key by dir.ball.vw)) now 0)
  ?:  =(0 n)  (pure:m |)
  =/  count=tape  (a-co:co n)
  ;<  ~  bind:m  (note 'expire-checkouts' & (crip count) '' --0)
  (pure:m &)
++  expire-each
  |=  [ships=(list @ta) now=@da n=@ud]
  =/  m  (fiber:fiber:nexus ,@ud)
  ^-  form:m
  ?~  ships  (pure:m n)
  =/  who=(unit @p)  (slaw %p i.ships)
  ?~  who  (expire-each t.ships now n)
  ;<  cj=json  bind:m  (read-json (rf 0 (acct-dir u.who) %'checkouts.json'))
  =/  cm=(map @t json)  ?:(?=([%o *] cj) p.cj ~)
  =/  next=(map @t json)
    %-  ~(urn by cm)
    |=  [k=@t row=json]
    ^-  json
    =/  status=@t  (gs:arm row 'status')
    ?.  |(=('pending' status) =('processing' status))  row
    =/  when=(unit @da)  (gt:arm row 'expires')
    ?~  when  row
    ?:  (gte u.when now)  row
    ?.  ?=([%o *] row)  row
    [%o (~(put by p.row) 'status' s+'expired')]
  ::  a finished row a month past its window goes, or the file grew
  ::  forever. A paid row stays: a dispute or a refund months on finds
  ::  its payment by the row's PaymentIntent and by nothing else.
  =.  next
    %-  malt
    %+  skip  ~(tap by next)
    |=  [k=@t row=json]
    =/  status=@t  (gs:arm row 'status')
    ?:  |(=('pending' status) =('processing' status) =('paid' status))  |
    =/  when=(unit @da)  (gt:arm row 'expires')
    &(?=(^ when) (lth (add u.when ~d30) now))
  ?:  =(cm next)  (expire-each t.ships now n)
  ;<  ~  bind:m
    (over:io (rf 0 (acct-dir u.who) %'checkouts.json') [[/ %json] [%o next]])
  ;<  ~  bind:m  (do-write-view u.who)
  (expire-each t.ships now +(n))
::  +do-compact: one account's ledger rows older than ninety days,
::  folded to one row per month per kind. A summary row is skipped by
::  its ref, so a year of them never collapses into one line.
::
++  do-compact
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-compact:arm jon)
  ?:  ?=(%| -.got)  (refuse 'compact' p.got '')
  =/  who=@p  p.got
  =/  txt=@t  (scot %p who)
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (pure:m |)
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 0 who)
  ;<  now=@da  bind:m  get-time:io
  =/  folded  (compact-fold:arm rows (sub now ~d90))
  ?~  stale.folded  (pure:m |)
  =/  taken=(set @ta)  (sy (turn rows |=([nam=@ta r=row:arm] nam)))
  ;<  ~  bind:m  (write-summaries who taken fresh.folded)
  ;<  ~  bind:m  (cull-each who stale.folded)
  ::  the fold moves no money, but the cached balance is refolded from
  ::  what is left, which is always the truth
  ;<  after=(list [name=@ta =row:arm])  bind:m  (ledger-of 0 who)
  =/  bal=@sd  (fold-balance:arm (turn after |=([nam=@ta r=row:arm] r)))
  ;<  ~  bind:m
    %+  over:io  (rf 0 (acct-dir who) %'account.json')
    [[/ %json] (en-account:arm u.a(balance bal))]
  ;<  ~  bind:m  (do-write-view who)
  =/  count=tape  (a-co:co (lent stale.folded))
  ;<  ~  bind:m  (note 'compact' & (crip count) txt --0)
  (pure:m &)
++  write-summaries
  |=  [who=@p taken=(set @ta) fresh=(list row:arm)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  fresh  (pure:m ~)
  =/  nam=@ta  (free-in taken at.i.fresh 0)
  ;<  ~  bind:m
    %+  over:io  (rf 0 (ledger-dir who) nam)
    [[/armillary %row] `stored-row:arm`[%1 i.fresh]]
  (write-summaries who (~(put in taken) nam) t.fresh)
++  cull-each
  |=  [who=@p names=(list @ta)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  names  (pure:m ~)
  ;<  *  bind:m  (cull-soft:io (rf 0 (ledger-dir who) i.names))
  (cull-each who t.names)
::  ==  the writer's ops on the customer side
::
::  +do-set-vendor: who this ship buys from. Empty means nobody, and
::  then the client fiber sleeps.
::
++  do-set-vendor
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-vendor:arm jon)
  ?:  ?=(%| -.got)  (refuse 'set-vendor' p.got '')
  =/  txt=@t  ?~(p.got '' (scot %p u.p.got))
  =/  overridden=?
    ?:  (gb:arm jon 'reset')  |
    ?~  p.got  &
    !=(default-vendor:arm u.p.got)
  =/  doc=json
    (pairs:enjs:format ~[['ship' s+txt] ['overridden' b+overridden]])
  ;<  cur=json  bind:m  (read-json (rf 0 / %'vendor.json'))
  ?:  =(cur doc)  (note-then-no 'set-vendor' 'unchanged' txt)
  ;<  ~  bind:m  (over:io (rf 0 / %'vendor.json') [[/ %json] doc])
  ::  the keys held so far are the old vendor's, and are stamped so; its
  ::  lease, and a drop's mark against it, go, since neither works here
  =/  old=@t  (resolve-vendor-cord:arm cur)
  ;<  keys=json  bind:m  (read-json (rf 0 / %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  =/  stamped=(map @t json)
    %-  ~(run by km)
    |=  j=json
    ?.  &(?=([%o *] j) =('' (gs:arm j 'vendor')))  j
    [%o (~(put by p.j) 'vendor' s+old)]
  ;<  ~  bind:m
    ?:  =(stamped km)  (pure:(fiber:fiber:nexus ,~) ~)
    (over:io (rf 0 / %'keys.json') [[/ %json] [%o stamped]])
  ::  drop pending customer ops queued for the old vendor (empty vendor
  ::  field), so an unanswered checkout or mint never replays to the new
  ::  vendor; keep delete-account ops, which carry their own vendor field
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  om=(map @t json)  =/(o=json (gj:arm cj 'ops') ?:(?=([%o *] o) p.o ~))
  =/  kept=(map @t json)
    %-  ~(gas by *(map @t json))
    (skim ~(tap by om) |=([n=@t j=json] !=('' (gs:arm j 'vendor'))))
  ;<  ~  bind:m
    ?:  =(kept om)  (pure:(fiber:fiber:nexus ,~) ~)
    (over:io (rf 0 / %'client.json') [[/ %json] (pairs:enjs:format ~[['ops' [%o kept]]])])
  ;<  ~  bind:m  (over:io (rf 0 / %'lease.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m  (over:io (rf 0 / %'view.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m
    ?:  =(old txt)  (pure:(fiber:fiber:nexus ,~) ~)
    (pause-auto-billing-if-active 'vendor changed; review and resume automated billing')
  ;<  ~  bind:m  write-app-inference
  ;<  ~  bind:m  (note 'set-vendor' & '' txt --0)
  (pure:m &)
::  +do-store-key: an inference key fetched from the vendor's view. This
::  ship is the customer, so it keeps the secret.
::
++  do-store-key
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-store-key:arm jon)
  ?:  ?=(%| -.got)  (refuse 'store-key' p.got '')
  =/  k=held-key:arm  p.got
  ;<  keys=json  bind:m  (read-json (rf 0 / %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ?:  (~(has by km) id.k)  (note-then-no 'store-key' 'already held' '')
  ::  a key belongs to the vendor that minted it; refuse a late write
  ::  whose source vendor no longer matches vendor.json
  =/  src-v=@t  (gs:arm jon 'vendor')
  ;<  vj=json  bind:m  (read-json (rf 0 / %'vendor.json'))
  =/  vcur=@t  (resolve-vendor-cord:arm vj)
  ?:  &(!=('' src-v) !=(src-v vcur))
    (pure:m |)
  =/  kj=json  (en-held:arm k)
  =?  kj  ?=([%o *] kj)  [%o (~(put by p.kj) 'vendor' s+vcur)]
  ;<  ~  bind:m
    (over:io (rf 0 / %'keys.json') [[/ %json] [%o (~(put by km) id.k kj)]])
  ::  the audit row names the key id, never the secret
  ;<  ~  bind:m  (note 'store-key' & id.k '' --0)
  ;<  ~  bind:m  write-app-inference
  (pure:m &)
++  do-forget-key
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-forget-key:arm jon)
  ?:  ?=(%| -.got)  (refuse 'forget-key' p.got '')
  ;<  keys=json  bind:m  (read-json (rf 0 / %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ?.  (~(has by km) p.got)  (note-then-no 'forget-key' 'no such key' '')
  ;<  ~  bind:m
    (over:io (rf 0 / %'keys.json') [[/ %json] [%o (~(del by km) p.got)]])
  ;<  ~  bind:m  (note 'forget-key' & p.got '' --0)
  ;<  ~  bind:m  write-app-inference
  (pure:m &)
::  +do-store-view: the vendor's view of our account, kept verbatim with
::  the time we read it. No audit row: this runs every five minutes and
::  one row a pass would flush the ring in a day.
::
++  do-store-view
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-store-view:arm jon)
  ?:  ?=(%| -.got)  (refuse 'store-view' p.got '')
  =/  src-v=@t  (gs:arm jon 'vendor')
  ;<  vj=json  bind:m  (read-json (rf 0 / %'vendor.json'))
  ?:  &(!=('' src-v) !=(src-v (resolve-vendor-cord:arm vj)))
    (pure:m |)
  ;<  old=json  bind:m  (read-json (rf 0 / %'view.json'))
  ;<  now=@da  bind:m  get-time:io
  =/  seq=@ud  +((gn:arm old 'fetched_seq'))
  =/  doc0=json
    ?.  ?=([%o *] p.got)  p.got
    =/  m=(map @t json)
      %-  ~(gas by p.p.got)
      ~[['fetched' (en-time:arm now)] ['fetched_seq' (en-num:arm seq)]]
    =?  m  !=('' src-v)  (~(put by m) 'vendor' s+src-v)
    (stamp-checkout-revs:arm [%o m])
  =/  doc=json  (preserve-newer-checkouts:arm old doc0)
  ;<  ~  bind:m  (over:io (rf 0 / %'view.json') [[/ %json] doc])
  ::  the vendor's suggested models get a file of their own, with nothing
  ::  secret in it, so another app on this ship (Orrery) may be granted
  ::  that one file; written only when it changes, so a watcher wakes
  ::  for a new suggestion and not for every five-minute read
  =/  sug=json  (gj:arm p.got 'suggested')
  ;<  was=json  bind:m  (read-json (rf 0 / %'vendor-suggested.json'))
  ;<  ~  bind:m
    ?:  |(!?=([%o *] sug) =(was sug))  (pure:(fiber:fiber:nexus ,~) ~)
    (over:io (rf 0 / %'vendor-suggested.json') [[/ %json] sug])
  ;<  ~  bind:m  write-app-inference
  (pure:m &)
::  +do-store-checkout: merge a checkout row pushed directly by our
::  vendor into view.json and drop its queued op from client.json so
::  the checkout URL is available immediately without an extra peek
::
++  do-store-checkout
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  src-v=@t  (gs:arm jon 'vendor')
  ;<  vj=json  bind:m  (read-json (rf 0 / %'vendor.json'))
  ?:  |(=('' src-v) !=(src-v (resolve-vendor-cord:arm vj)))
    (pure:m |)
  =/  got  (de-pushed-checkout:arm (gj:arm jon 'checkout'))
  ?~  got  (pure:m |)
  ;<  old=json  bind:m  (read-json (rf 0 / %'view.json'))
  ;<  now=@da  bind:m  get-time:io
  =/  next=json
    (merge-checkout-view:arm old src-v nonce.u.got row.u.got (gn:arm jon 'rev') now)
  ;<  ~  bind:m  (over:io (rf 0 / %'view.json') [[/ %json] next])
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  =/  held=(unit json)  (~(get by om) nonce.u.got)
  ;<  ~  bind:m
    ?.  &(?=(^ held) =('checkout' (gs:arm (gj:arm u.held 'payload') 'op')))
      (pure:(fiber:fiber:nexus ,~) ~)
    =/  cdoc=json  (pairs:enjs:format ~[['ops' [%o (~(del by om) nonce.u.got)]]])
    (over:io (rf 0 / %'client.json') [[/ %json] cdoc])
  (pure:m &)
::  +write-app-inference: what another app on this ship (Orrery) needs
::  to call the vendor's models, in a file of its own so the owner can
::  grant that one file and nothing else: the choice GET /api/inference
::  makes (a lease that can spend, else the newest key against the
::  vendor's proxy) and the vendor's suggested models. It holds a key,
::  which is its purpose; written only when it changes, so a watcher
::  wakes for a change and not for every read.
::
++  write-app-inference
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  lj=json  bind:m  (read-json (rf 0 / %'lease.json'))
  ;<  doc=json  bind:m  (read-json (rf 0 / %'view.json'))
  ;<  held=(list held-key:arm)  bind:m  (held-keys 0)
  ;<  free=?  bind:m  (free-here 0)
  =/  sug=json  (gj:arm doc 'suggested')
  =?  sug  !?=([%o *] (gj:arm sug 'tiers'))  (en-suggestion:arm (gn:arm sug 'rev') [~ ~])
  =/  search=json  (search-of doc held)
  =/  leased=@t  (gs:arm lj 'key')
  =/  out=json
    ?:  &(!=('' leased) !(gb:arm lj 'disabled'))
      (app-inference 'lease' (gs:arm lj 'base_url') leased sug search)
    ?~  held  (app-inference 'none' '' '' sug search)
    =/  newest=held-key:arm
      %+  roll  `(list held-key:arm)`t.held
      |=([k=held-key:arm best=_i.held] ?:((gth made.k made.best) k best))
    %:  app-inference
      'proxy'
      (rap 3 (public-url-of doc) '/apps/armillary/v1' ~)
      (rap 3 id.newest '.' secret.newest ~)
      sug
      search
    ==
  =?  out  ?=([%o *] out)  [%o (~(put by p.out) 'free' b+free)]
  ;<  was=json  bind:m  (read-json (rf 0 / %'app-inference.json'))
  ?:  =(was out)  (pure:m ~)
  (over:io (rf 0 / %'app-inference.json') [[/ %json] out])
++  app-inference
  |=  [mode=@t base=@t key=@t sug=json search=json]
  ^-  json
  %-  pairs:enjs:format
  :~  ['mode' s+mode]
      ['base_url' s+base]
      ['key' s+key]
      ['suggested' sug]
      ['search' search]
  ==
::  +do-store-lease: the lease object out of the vendor's view, kept as
::  it came. This is the one place on a customer ship that holds a
::  provider key, and GET /api/inference is the only route that reads
::  it out. No audit row: a peek every five minutes would flush the
::  ring, and there is nothing here to log but a secret.
::
++  do-store-lease
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-store-lease:arm jon)
  ?:  ?=(%| -.got)  (refuse 'store-lease' p.got '')
  =/  src-v=@t  (gs:arm jon 'vendor')
  ;<  vj=json  bind:m  (read-json (rf 0 / %'vendor.json'))
  ?:  &(!=('' src-v) !=(src-v (resolve-vendor-cord:arm vj)))
    (pure:m |)
  ;<  cur=json  bind:m  (read-json (rf 0 / %'lease.json'))
  ::  a drop leaves a mark here. The vendor's view still carries the
  ::  lease until the op lands over there, and a peek in between must
  ::  not hand a key back that this ship has already given up. The
  ::  first view that says null clears the mark with it.
  =/  empty=?  =('' (gs:arm p.got 'key'))
  ?:  &((gb:arm cur 'dropped') !empty)  (pure:m |)
  ?:  =(cur p.got)  (pure:m |)
  ;<  ~  bind:m  (over:io (rf 0 / %'lease.json') [[/ %json] p.got])
  ;<  ~  bind:m  write-app-inference
  (pure:m &)
::  +do-note-op: an op queued for the vendor, by nonce. The client fiber
::  sends what is here and drops a nonce once it shows in the view.
::
++  do-note-op
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-note-op:arm jon)
  ?:  ?=(%| -.got)  (refuse 'note-op' p.got '')
  =/  n  p.got
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  ::  a send marks an op still queued and never queues one: the view
  ::  can drop an op while its ack is awaited, and an op brought back
  ::  was sent again two minutes on, a second key minted for a nonce
  ::  the vendor had already forgotten
  ?:  &(sent.n !(~(has by om) nonce.n))  (pure:m &)
  ;<  now=@da  bind:m  get-time:io
  ::  at is when the op was queued, kept across a re-note, which is the
  ::  order ops go in; sent_at is when it last went
  =/  queued=@da  (fall (gt:arm (fall (~(get by om) nonce.n) ~) 'at') now)
  =/  row=json
    %-  pairs:enjs:format
    :~  ['nonce' s+nonce.n]
        ['payload' payload.n]
        ['sent' b+sent.n]
        ['vendor' ?~(vendor.n ~ s+(scot %p u.vendor.n))]
        ['at' (en-time:arm queued)]
        ['sent_at' ?.(sent.n ~ (en-time:arm now))]
    ==
  ::  when queuing a new lease or drop-lease op, drop any older queued
  ::  lease or drop-lease op so stale intent can never replay later
  =/  op-kind=@t  (gs:arm payload.n 'op')
  =?  om  &(!sent.n |(=('lease' op-kind) =('drop-lease' op-kind)))
    %-  ~(gas by *(map @t json))
    %+  skip  ~(tap by om)
    |=  [k=@t j=json]
    =/  ok=@t  (gs:arm (gj:arm j 'payload') 'op')
    &(!=(k nonce.n) =('' (gs:arm j 'vendor')) |(=('lease' ok) =('drop-lease' ok)))
  =/  doc=json  (pairs:enjs:format ~[['ops' [%o (~(put by om) nonce.n row)]]])
  ;<  ~  bind:m  (over:io (rf 0 / %'client.json') [[/ %json] doc])
  ::  prod client.sig right after client.json is written so the client
  ::  never wakes early to an empty queue and wastes a remote peek
  ;<  ~  bind:m
    ?:  sent.n  (pure:(fiber:fiber:nexus ,~) ~)
    ?^  vendor.n
      (prod-client-at 0 (pairs:enjs:format ~[['peek' b+&] ['op' b+&]]))
    ;<  vj=json  bind:(fiber:fiber:nexus ,~)  (read-json (rf 0 / %'vendor.json'))
    =/  vtxt=@t  (resolve-vendor-cord:arm vj)
    ?:  =('' vtxt)  (pure:(fiber:fiber:nexus ,~) ~)
    %-  prod-client-at
    [0 (pairs:enjs:format ~[['peek' b+&] ['op' b+&] ['abort' b+&] ['vendor' s+vtxt]])]
  (pure:m &)
::  +do-answer-op: what the vendor's tombstone said, onto the row of the
::  delete op it answers, for the route waiting on it
::
++  do-answer-op
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-answer-op:arm jon)
  ?:  ?=(%| -.got)  (refuse 'answer-op' p.got '')
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  =/  row=(unit json)  (~(get by om) nonce.p.got)
  ?~  row  (pure:m |)
  ?.  ?=([%o *] u.row)  (pure:m |)
  ;<  now=@da  bind:m  get-time:io
  =/  next=json
    :-  %o
    %-  ~(gas by p.u.row)
    :~  ['done' b+&]
        ['deleted' b+deleted.p.got]
        ['why' s+why.p.got]
        ['at' (en-time:arm now)]
    ==
  =/  doc=json  (pairs:enjs:format ~[['ops' [%o (~(put by om) nonce.p.got next)]]])
  ;<  ~  bind:m  (over:io (rf 0 / %'client.json') [[/ %json] doc])
  (pure:m &)
::  +do-forget-vendor: the account is gone over there, so everything
::  about the vendor goes here: the setting, the keys, the lease, the
::  view, and every op still queued for it. A delete op stays, since it
::  names its vendor itself and the client keeps sending it until the
::  vendor answers.
::
++  do-forget-vendor
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  vj=json  bind:m  (read-json (rf 0 / %'vendor.json'))
  =/  txt=@t  (resolve-vendor-cord:arm vj)
  ;<  ~  bind:m  (over:io (rf 0 / %'vendor.json') [[/ %json] vendor-cleared])
  ;<  ~  bind:m  (over:io (rf 0 / %'keys.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m  (over:io (rf 0 / %'lease.json') [[/ %json] [%o ~]])
  ;<  ~  bind:m  (over:io (rf 0 / %'view.json') [[/ %json] [%o ~]])
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  =/  kept=(list [@t json])
    (skim ~(tap by om) |=([n=@t j=json] !=('' (gs:arm j 'vendor'))))
  =/  doc=json  (pairs:enjs:format ~[['ops' [%o (malt kept)]]])
  ;<  ~  bind:m  (over:io (rf 0 / %'client.json') [[/ %json] doc])
  ;<  ~  bind:m  (pause-auto-billing-if-active 'account deleted; automated billing paused')
  ;<  ~  bind:m  (note 'forget-vendor' & '' txt --0)
  ;<  ~  bind:m  write-app-inference
  (pure:m &)
++  do-drop-op
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-drop-op:arm jon)
  ?:  ?=(%| -.got)  (refuse 'drop-op' p.got '')
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  ?.  (~(has by om) p.got)  (pure:m |)
  =/  doc=json  (pairs:enjs:format ~[['ops' [%o (~(del by om) p.got)]]])
  ;<  ~  bind:m  (over:io (rf 0 / %'client.json') [[/ %json] doc])
  (pure:m &)
::  ==  reads: walking the tree
::
::  +read-json: a JSON grub in the instance, [%o ~] when absent
::
++  read-json
  |=  road=road:tarball
  =/  m  (fiber:fiber:nexus ,json)
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io road ~)
  ?.  ?=([%file *] vw)  (pure:m [%o ~])
  (pure:m (fall (mole |.(!<(json (need-vase:tarball sang.vw)))) [%o ~]))
::  +catalog-of: the catalog as rows. A document that will not decode
::  reads as empty rather than crashing a request.
::
++  catalog-of
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(list model-row:arm))
  ^-  form:m
  ;<  jon=json  bind:m  (read-json (rf up / %'catalog.json'))
  =/  got  (de-catalog:arm jon)
  ?:(?=(%| -.got) (pure:m ~) (pure:m p.got))
::  +providers-of: every provider row, by id
::
++  providers-of
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(map @t provider:arm))
  ^-  form:m
  ;<  jon=json  bind:m  (read-json (rf up / %'providers.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] jon) p.jon ~)
  %-  pure:m
  %-  ~(gas by *(map @t provider:arm))
  %+  murn  ~(tap by pm)
  |=  [k=@t j=json]
  ^-  (unit [@t provider:arm])
  =/  p=(unit provider:arm)  (de-provider-stored:arm j)
  ?~(p ~ `[k u.p])
::  +accounts-in: every account under a ball, with its key count
::
++  accounts-in
  |=  b=ball:tarball
  ^-  (list [=account:arm keys=@ud])
  %+  murn  ~(tap by dir.b)
  |=  [nam=@ta ab=ball:tarball]
  ^-  (unit [account:arm @ud])
  ?~  fil.ab  ~
  =/  ga=(unit [=sang:tarball gain=? bang=(unit tang)])
    (~(get by contents.u.fil.ab) %'account.json')
  ?~  ga  ~
  =/  aj=json  (fall (mole |.(!<(json (need-vase:tarball sang.u.ga)))) [%o ~])
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  ~
  =/  gk=(unit [=sang:tarball gain=? bang=(unit tang)])
    (~(get by contents.u.fil.ab) %'keys.json')
  =/  kj=json
    ?~  gk  [%o ~]
    (fall (mole |.(!<(json (need-vase:tarball sang.u.gk)))) [%o ~])
  =/  n=@ud  ?:(?=([%o *] kj) ~(wyt by p.kj) 0)
  `[u.a n]
::  +all-accounts: every account on the vendor
::
++  all-accounts
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(list [=account:arm keys=@ud]))
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rv up /accounts) ~)
  ?.  ?=([%ball *] vw)  (pure:m ~)
  (pure:m (accounts-in ball.vw))
::  ==  leases: a real provider key, capped at the balance
::
::    The vendor mints an OpenRouter runtime key for one customer, caps
::    it at what that customer's balance buys at our markup, and
::    reconciles what was spent against OpenRouter's own usage figure.
::    No tokens cross either ship on this path.
::
::  +answered: what an upstream said, as a line a customer may read.
::  OpenRouter never echoes a key back and nothing here adds one.
::
++  answered
  |=  status=@ud
  ^-  @t
  =/  code=tape  (a-co:co status)
  (rap 3 'openrouter answered ' (crip code) ~)
::  +lease-road: where a provider's key management API lives, and the
::  provisioning key to reach it with. ~ when the provider is gone or
::  carries no provisioning key, since then no lease can be minted.
::
++  lease-road
  |=  [up=@ud id=@t]
  =/  m  (fiber:fiber:nexus ,(unit [base=@t key=@t]))
  ^-  form:m
  ?:  =('' id)  (pure:m ~)
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of up)
  =/  p=(unit provider:arm)  (~(get by pm) id)
  ?~  p  (pure:m ~)
  ?:  =('' provisioning-key.u.p)  (pure:m ~)
  (pure:m `[(keys-base:aopen base-url.u.p) provisioning-key.u.p])
::  +provider-has-leases: does any account hold a lease minted by .pid
::
++  provider-has-leases
  |=  [up=@ud pid=@t lp=@t]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts up)
  |-
  ?~  all  (pure:m |)
  ;<  lj=json  bind:m  (read-json (rf up (acct-dir ship.account.i.all) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm lj)
  ?:  ?&  ?=(^ held)
          ?|  =(pid provider.u.held)
              &(=('' provider.u.held) |(=(pid lp) =('' lp)))
          ==
      ==
    (pure:m &)
  $(all t.all)
::  +lease-of: the row on an account, and the road its provider sits
::  on. The lease names the provider that minted it; a row written
::  before that field existed falls back to the settings.
::
++  lease-of
  |=  [up=@ud who=@p]
  =/  m  (fiber:fiber:nexus ,(unit [=lease:arm base=@t key=@t]))
  ^-  form:m
  ;<  lj=json  bind:m  (read-json (rf up (acct-dir who) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm lj)
  ?~  held  (pure:m ~)
  ;<  s=settings:arm  bind:m  (settings-of up)
  =/  pid=@t  ?:(=('' provider.u.held) lease-provider.s provider.u.held)
  ;<  road=(unit [base=@t key=@t])  bind:m  (lease-road up pid)
  ?~  road  (pure:m ~)
  (pure:m `[u.held base.u.road key.u.road])
::  +lease-error: why the last lease op did not work, into that ship's
::  own view. A blank why clears it.
::
++  lease-error
  |=  [up=@ud who=@p why=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  %-  pairs:enjs:format
  :~  ['op' s+'lease-error']
      ['ship' s+(scot %p who)]
      ['why' s+why]
  ==
::  +touch-lease: the figures a reconcile learned, all four of them
::
++  touch-lease
  |=  [up=@ud who=@p hash=@t usage=@ud limit=@ud off=? now=@da]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  %-  pairs:enjs:format
  :~  ['op' s+'touch-lease']
      ['ship' s+(scot %p who)]
      ['hash' s+hash]
      ['usage_seen' (en-num:arm usage)]
      ['limit' (en-num:arm limit)]
      ['disabled' b+off]
      ['checked' (en-time:arm now)]
  ==
::  +touch-seen: the same, with only what we know: a patch that failed
::  leaves the cap as it is upstream, so the row must not move it
::
++  touch-seen
  |=  [up=@ud who=@p hash=@t usage=@ud now=@da]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  %-  pairs:enjs:format
  :~  ['op' s+'touch-lease']
      ['ship' s+(scot %p who)]
      ['hash' s+hash]
      ['usage_seen' (en-num:arm usage)]
      ['checked' (en-time:arm now)]
  ==
::  +reconcile: the one arm every lease path uses. Read what the key
::  spent, charge the difference at our markup, then move the cap to
::  whatever the balance still buys.
::
::    The balance after the debit is worked out here rather than read
::    back: the writer applies a poke after this fiber has moved on, so
::    reading it again would see the balance as it was.
::
++  reconcile
  |=  [up=@ud who=@p]
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  =/  txt=@t  (scot %p who)
  ;<  got=(unit [=lease:arm base=@t key=@t])  bind:m  (lease-of up who)
  ?~  got
    ;<  lj=json  bind:m  (read-json (rf up (acct-dir who) %'lease.json'))
    ?~  (de-lease:arm lj)  (pure:m [& 'no lease'])
    (pure:m [| 'lease_provider: no provisioning key'])
  =/  l=lease:arm  lease.u.got
  =/  base=@t  base.u.got
  =/  pkey=@t  key.u.got
  ;<  aj=json  bind:m  (read-json (rf up (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (pure:m [| 'ship: no such account'])
  ::  a closed account keeps its ledger and loses its key: nothing more
  ::  can be spent on it here or anywhere
  ?:  closed.u.a
    ;<  *  bind:m  (fetch (delete-request:aopen base pkey hash.l))
    ;<  ~  bind:m  (poke-writer up (ship-op 'drop-lease' who))
    (pure:m [& 'account closed'])
  ;<  s=settings:arm  bind:m  (settings-of up)
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (get-request:aopen base pkey hash.l))
  ?.  (two-xx status.res)  (pure:m [| (answered status.res)])
  =/  read  (read-key:aopen body.res)
  ?~  read  (pure:m [| 'openrouter answered no key'])
  ::  an answer is matched to its request by nothing but order, so one
  ::  that names another key is a late answer to an earlier ask, and
  ::  charges nothing here
  ?.  =(hash.u.read hash.l)  (pure:m [| 'openrouter answered for another key'])
  =/  usage=@ud  usage.u.read
  =/  owed=@ud  (debit-for:aopen usage usage-seen.l markup.s)
  ;<  now=@da  bind:m  get-time:io
  ::  the writer charges what the key spent past what it last recorded,
  ::  so two reconciles at once charge one difference once
  ;<  ~  bind:m
    ?:  =(0 owed)  (pure:(fiber:fiber:nexus ,~) ~)
    %+  poke-writer  up
    %-  pairs:enjs:format
    :~  ['op' s+'lease-spend']
        ['ship' s+txt]
        ['hash' s+hash.l]
        ['usage' (en-num:arm usage)]
    ==
  =/  bal=@sd  (dif:si balance.u.a (sun:si owed))
  =/  spent=?  ?|(!(syn:si bal) =(--0 bal))
  =/  cap=@ud  (limit-for:aopen usage bal markup.s)
  ?.  |(!=(cap limit.l) !=(spent disabled.l))
    ;<  ~  bind:m  (touch-lease up who hash.l usage cap spent now)
    (pure:m [& ''])
  ;<  pres=[status=@ud body=@t]  bind:m
    (fetch (patch-request:aopen base pkey hash.l `cap `spent))
  ?.  (two-xx status.pres)
    ;<  ~  bind:m  (touch-seen up who hash.l usage now)
    (pure:m [| (answered status.pres)])
  ;<  ~  bind:m  (touch-lease up who hash.l usage cap spent now)
  (pure:m [& ''])
::  +kill-upstream: the provider forgets the key. A 404 counts as gone:
::  a key nobody can find is a key nobody can spend.
::
++  kill-upstream
  |=  [road=(unit [base=@t key=@t]) hash=@t]
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ?~  road  (pure:m 'lease_provider: no provisioning key')
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (delete-request:aopen base.u.road key.u.road hash))
  ?:  |((two-xx status.res) =(404 status.res))  (pure:m '')
  (pure:m (answered status.res))
::  +kill-lease: the key goes upstream and the row goes here. The row
::  goes whatever the provider said, since the customer asked for it
::  to; the reason comes back for the ring.
::
++  kill-lease
  |=  [up=@ud who=@p]
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ;<  lj=json  bind:m  (read-json (rf up (acct-dir who) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm lj)
  ?~  held  (pure:m [& 'no lease'])
  ::  what the key spent since the last tick is charged before it goes,
  ::  or the delete would forget it; a reconcile that fails does not
  ::  stop the delete
  ;<  *  bind:m  (reconcile up who)
  ;<  s=settings:arm  bind:m  (settings-of up)
  =/  pid=@t  ?:(=('' provider.u.held) lease-provider.s provider.u.held)
  ;<  road=(unit [base=@t key=@t])  bind:m  (lease-road up pid)
  ;<  why=@t  bind:m  (kill-upstream road hash.u.held)
  ;<  ~  bind:m  (poke-writer up (ship-op 'drop-lease' who))
  (pure:m [=('' why) why])
::  +inbox-lease: the customer asks for a lease. A first ask mints the
::  key; a later one reconciles what is there and answers the same key.
::
++  inbox-lease
  |=  [up=@ud src=@p]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  s=settings:arm  bind:m  (settings-of up)
  ?:  =('' lease-provider.s)
    ;<  ~  bind:m  (lease-error up src 'not offered')
    (note-inbox-at up 'lease' | 'not offered' who)
  ;<  lj=json  bind:m  (read-json (rf up (acct-dir src) %'lease.json'))
  ?^  (de-lease:arm lj)
    ;<  got=[ok=? why=@t]  bind:m  (reconcile up src)
    ;<  ~  bind:m  (lease-error up src ?:(ok.got '' why.got))
    (note-inbox-at up 'lease' ok.got why.got who)
  ;<  road=(unit [base=@t key=@t])  bind:m  (lease-road up lease-provider.s)
  ?~  road
    =/  why=@t  'lease_provider: no provisioning key'
    ;<  ~  bind:m  (lease-error up src why)
    (note-inbox-at up 'lease' | why who)
  ;<  a=(unit account:arm)  bind:m  (live-account-at up src)
  ?~  a  (note-inbox-at up 'lease' | 'no open account' who)
  ::  a fresh key has spent nothing, so the cap is the whole of what
  ::  the balance buys at our markup
  =/  cap=@ud  (limit-for:aopen 0 balance.u.a markup.s)
  =/  name=@t  (rap 3 'armillary/' who ~)
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (create-request:aopen base.u.road key.u.road name cap))
  ?.  (two-xx status.res)
    ;<  ~  bind:m  (lease-error up src (answered status.res))
    (note-inbox-at up 'lease' | (answered status.res) who)
  =/  made  (read-created:aopen body.res)
  ?~  made
    ;<  ~  bind:m  (lease-error up src 'openrouter answered no key')
    (note-inbox-at up 'lease' | 'openrouter answered no key' who)
  ::  verify the key returned by OpenRouter belongs to this ship before
  ::  recording it; otherwise delete it upstream rather than keeping it
  ?.  =(name name.u.made)
    ;<  *  bind:m  (kill-upstream road hash.u.made)
    ;<  ~  bind:m  (lease-error up src 'openrouter answered for another key; ask again')
    (note-inbox-at up 'lease' | 'openrouter answered for another key' who)
  ;<  now=@da  bind:m  get-time:io
  =/  l=lease:arm
    :*  lease-provider.s
        hash.u.made
        key.u.made
        usage.u.made
        limit.u.made
        disabled.u.made
        now
        now
    ==
  ;<  ~  bind:m
    %+  poke-writer  up
    %-  pairs:enjs:format
    :~  ['op' s+'set-lease']
        ['ship' s+who]
        ['lease' (en-lease:arm l)]
    ==
  ::  a mint racing another or an account deletion loses at the writer;
  ::  delete the key upstream rather than leaving a live key at full cap
  ;<  ~  bind:m  (nap ~s1)
  ;<  still=(unit account:arm)  bind:m  (live-account-at up src)
  ?~  still
    ;<  *  bind:m  (kill-upstream road hash.l)
    (note-inbox-at up 'lease' & 'account closed during lease mint; this key deleted' who)
  ;<  now-lj=json  bind:m  (read-json (rf up (acct-dir src) %'lease.json'))
  =/  kept=(unit lease:arm)  (de-lease:arm now-lj)
  ?:  &(?=(^ kept) !=(hash.u.kept hash.l))
    ;<  *  bind:m  (kill-upstream road hash.l)
    (note-inbox-at up 'lease' & 'another mint won; this key deleted' who)
  ::  the note names the op and the ship: the ring never sees a key
  (note-inbox-at up 'lease' & '' who)
::  +inbox-drop-lease: the customer gives the key back
::
++  inbox-drop-lease
  |=  [up=@ud src=@p]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  got=[ok=? why=@t]  bind:m  (kill-lease up src)
  ::  the tick gives no lease over this; the customer's own ask does
  ;<  ~  bind:m  (lease-error up src 'given back')
  (note-inbox-at up 'drop-lease' ok.got why.got who)
::  ==  the inbox: what other ships ask of this vendor
::
::  +ship-op, +ship-id-op: a writer op naming one ship, and one naming a
::  ship and a key. The ship is always the transport's, never the
::  payload's: that is what makes the poke an identity.
::
++  ship-op
  |=  [op=@t who=@p]
  ^-  json
  (pairs:enjs:format ~[['op' s+op] ['ship' s+(scot %p who)]])
++  ship-id-op
  |=  [op=@t who=@p id=@t]
  ^-  json
  (pairs:enjs:format ~[['op' s+op] ['ship' s+(scot %p who)] ['id' s+id]])
::  +has-nonce: is one of these pending rows already this nonce. A
::  mint-key resent after a timeout must not mint twice.
::
++  has-nonce
  |=  [pm=(map @t json) nonce=@t]
  ^-  ?
  %+  lien  ~(tap by pm)
  |=([id=@t j=json] =(nonce (gs:arm j 'nonce')))
::  +take-poke-quiet: the next poke, as +take-poke-from:io takes it,
::  dropping what no wait will ever take: the answer to a poke this
::  fiber sent without waiting, and a read's answer that came after the
::  read gave up. A skipped input is offered again at every step the
::  fiber takes, for as long as it lives and across reloads, so a
::  long-lived fiber that left those queued grew slower with age:
::  ricsul's client took 22 s over a read a request fiber made in 3 s.
::
++  take-poke-quiet
  =/  m  (fiber:fiber:nexus ,[from:fiber:nexus sage:tarball])
  ^-  form:m
  |=  input:fiber:nexus
  :+  ~  q.state
  ?+  in  [%skip ~]
      ~  [%wait ~]
      [~ %pack *]  [%wait ~]
      [~ %peek *]  [%wait ~]
      [~ %veto *]  [%fail (veto-error:io dart.u.in)]
      [~ %poke * *]  [%done [from sage]:u.in]
  ==
::  +push-loop: one nudge for each view the writer names, sent without
::  waiting; whatever answers come back are dropped
::
+$  push-in  $%([%push jon=json] [%drop ~])
++  push-loop
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  |-
  ;<  in=push-in  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?+  in  [%done %drop ~]
        ~  [%wait ~]
        [~ %poke * *]
      ?.  &(=(0 p.from.u.in) =([/ %json] p.sage.u.in))  [%done %drop ~]
      [%done %push (fall (mole |.(!<(json q.sage.u.in))) ~)]
    ==
  ?:  ?=(%drop -.in)  $
  =/  who=(unit @p)  (slaw %p (gs:arm jon.in 'ship'))
  ?~  who  $
  =/  cj=json  (gj:arm jon.in 'checkout')
  =/  chk=(unit json)  ?:(?=([%o *] cj) `cj ~)
  =/  rev=@ud  (gn:arm jon.in 'rev')
  ;<  our=@p  bind:m  get-our:io
  ;<  ~  bind:m
    ?:  =(u.who our)
      =/  valid=?  &(?=(^ chk) ?=(^ (de-pushed-checkout:arm u.chk)))
      ;<  ~  bind:(fiber:fiber:nexus ,~)
        ?.  valid  (pure:(fiber:fiber:nexus ,~) ~)
        ;<  wir=wire  bind:(fiber:fiber:nexus ,~)  (nonce:io /self-chk)
        =/  sop=json
          %-  pairs:enjs:format
          :~  ['op' s+'store-checkout']
              ['vendor' s+(scot %p our)]
              ['checkout' (fall chk ~)]
              ['rev' (en-num:arm rev)]
          ==
        (send-dart:io %node wir (rf 0 / %'main.sig') %poke [[/ %json] sop])
      ?:  &(valid !=('paid' (gs:arm (fall chk ~) 'status')))
        (prod-client-at 0 (pairs:enjs:format ~[['nudge' b+&] ['checkout_done' b+&] ['abort' b+&] ['vendor' s+(scot %p our)]]))
      (prod-client-at 0 (pairs:enjs:format ~[['peek' b+&] ['nudge' b+&] ['abort' b+&] ['vendor' s+(scot %p our)]]))
    (push-nudge u.who chk rev)
  $
::  +push-nudge: a nudge into a customer's inbox, through the road every
::  install lays for any ship. When a checkout row just landed, it rides
::  along so updated customers get the URL in one round trip while older
::  customers ignore the extra fields and treat it as a normal nudge.
::
++  push-nudge
  |=  [target=@p chk=(unit json) rev=@ud]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  =lane:tarball  [%& armillary-instance:arm %'inbox.sig']
  =/  fields=(list [@t json])
    :-  ['op' s+'nudge']
    ?~  chk  ~
    ~[['checkout' u.chk] ['rev' (en-num:arm rev)]]
  =/  req=load:remo:nexus
    [[/inbox-poke lane] %poke [[/ %json] (pairs:enjs:format fields)]]
  ;<  w=wire  bind:m  (nonce:io /push)
  %-  send-dart:io
  [%node w &+&+[/sys/gall %'main.sig'] %poke [[/ %gall-poke] [[target %grubbery] grubbery-load+req]]]
::  +take-inbox: one poke from a ship. Everything is refused cleanly and
::  noted in /tr/inbox; nothing a stranger sends reaches /tr/log.
::
++  take-inbox
  |=  [src=@p =sage:tarball]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ::  a timer's wake or a late HTTP answer reaches this fiber too, and is
  ::  nobody's op: dropped without a ring row
  ?.  =([/ %json] p.sage)  (pure:m ~)
  =/  jon=json  (fall (mole |.(!<(json q.sage))) ~)
  ::  a nudge from our own vendor: store any pushed checkout row at once
  ::  and wake the client. Anyone else's nudge is ignored with no row.
  ?:  =('nudge' (gs:arm jon 'op'))
    ;<  vj=json  bind:m  (read-json (rf 0 / %'vendor.json'))
    ?.  =(`src (resolve-vendor:arm vj))  (pure:m ~)
    =/  chk=json  (gj:arm jon 'checkout')
    =/  valid=?  ?=(^ (de-pushed-checkout:arm chk))
    ;<  ~  bind:m
      ?.  valid  (pure:(fiber:fiber:nexus ,~) ~)
      %+  poke-writer  0
      %-  pairs:enjs:format
      :~  ['op' s+'store-checkout']
          ['vendor' s+who]
          ['checkout' chk]
          ['rev' (gj:arm jon 'rev')]
      ==
    ?:  &(valid !=('paid' (gs:arm chk 'status')))
      (prod-client-at 0 (pairs:enjs:format ~[['nudge' b+&] ['checkout_done' b+&] ['abort' b+&] ['vendor' s+who]]))
    (prod-client-at 0 (pairs:enjs:format ~[['peek' b+&] ['nudge' b+&] ['abort' b+&] ['vendor' s+who]]))
  =/  got  (de-inbox:arm jon)
  ?:  ?=(%| -.got)  (note-inbox 'inbox' | p.got who)
  =/  o=inbox-op:arm  p.got
  ;<  sj=json  bind:m  (read-json (rf 0 / %'settings.json'))
  =/  comet=?  &((gb:arm sj 'refuse_comets') (is-comet:arm src))
  ;<  ex=?  bind:m  (peek-exists:io (rf 0 (acct-dir src) %'account.json'))
  ::  a delete op is answered whoever sent it, opens nothing and stamps
  ::  nothing: deleting a ship that has no account is a success. A
  ::  refused comet still deletes the account it holds, but leaves no
  ::  tombstones without one.
  ?:  ?=(%delete-account -.o)
    ?:  &(comet !ex)  (note-inbox 'delete-account' | 'comet refused' who)
    (spawn-job who 'delete-account' (rap 3 'del:' who ':' nonce.o ~) (job-json src o))
  ?:  comet  (note-inbox 'inbox' | 'comet refused' who)
  ::  a ship with no account gets one on its first op, whatever the op
  ::  was; hello opens it itself
  ;<  ~  bind:m
    ?:  |(ex ?=(%hello -.o))  (pure:(fiber:fiber:nexus ,~) ~)
    (poke-writer 0 (ship-op 'open-account' src))
  ::  every op is a signed word from the ship, so it is seen now; the
  ::  writer applies open-account first, then this stamp
  ;<  ~  bind:m  (poke-writer 0 (ship-op 'seen' src))
  (do-inbox-op src o)
::  +job-json: serialize a ship and inbox op for an ephemeral /jobs fiber
::
++  job-json
  |=  [src=@p o=inbox-op:arm]
  ^-  json
  (pairs:enjs:format ~[['ship' s+(scot %p src)] ['op' (en-inbox:arm o)]])
++  job-ship-tag
  |=  who=@t
  ^-  @t
  (scot %uv (end [3 4] (shax who)))
++  has-prefix
  |=  [t=@t pre=@t]
  ^-  ?
  =/  n=@ud  (met 3 pre)
  &((gte (met 3 t) n) =(pre (end [3 n] t)))
++  jobs-in-dir
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(list @ta))
  ^-  form:m
  ;<  vw=(unit view:nexus)  bind:m  (peek-soft:io (rv up /jobs) ~)
  ?.  ?=([~ %ball *] vw)  (pure:m ~)
  ?~  fil.ball.u.vw  (pure:m ~)
  (pure:m ~(tap in ~(key by contents.u.fil.ball.u.vw)))
++  await-ship-jobs
  |=  [up=@ud who=@t self=@ta left=@ud]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  names=(list @ta)  bind:m  (jobs-in-dir up)
  =/  pre=@t  (cat 3 (job-ship-tag who) '-')
  =/  busy=?
    %+  lien  names
    |=(n=@ta &(!=(n self) (has-prefix n pre)))
  ?.  busy  (pure:m &)
  ?:  =(0 left)  (pure:m |)
  ;<  ~  bind:m  (nap ~s1)
  (await-ship-jobs up who self (dec left))
::  +spawn-job: run one HTTP-bound vendor inbox op in its own ephemeral
::  fiber under /jobs/<ship-tag>-<hash> so slow rail calls never block
::  inbox.sig. Deterministic naming deduplicates concurrent retries, and
::  an in-flight delete-account blocks new ops for that ship.
::
++  spawn-job
  |=  [who=@t what=@t key=@t job=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  stag=@t  (job-ship-tag who)
  =/  mid=@t  ?:(=('delete-account' what) '-del-' '-')
  =/  nam=@ta  (rap 3 stag mid (scot %uv (end [3 6] (shax key))) ~)
  ;<  ex=?  bind:m  (peek-exists:io (rf 0 /jobs nam))
  ?:  ex  (note-inbox what & 'already running' who)
  ;<  del-busy=?  bind:m
    ?:  =('delete-account' what)  (pure:(fiber:fiber:nexus ,?) |)
    ;<  names=(list @ta)  bind:(fiber:fiber:nexus ,?)  (jobs-in-dir 0)
    =/  dpre=@t  (cat 3 stag '-del-')
    (pure:(fiber:fiber:nexus ,?) (lien names |=(n=@ta (has-prefix n dpre))))
  ?:  del-busy  (note-inbox what | 'account deletion in flight' who)
  ;<  *  bind:m  (make-soft:io (rf 0 /jobs nam) |+[[[/ %json] job] ~])
  (pure:m ~)
::  +handle-job: execute one spawned inbox job at up=1; grubbery deletes
::  the ephemeral /jobs/<id> file automatically when the fiber completes.
::
++  handle-job
  |=  id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  job=json  bind:m  (get-state-as:io json)
  ?:  =('auto-billing' (gs:arm job 'job'))
    ;<  *  bind:m  (execute-auto-billing 1 |)
    (pure:m ~)
  =/  src=(unit @p)  (slaw %p (gs:arm job 'ship'))
  ?~  src  (pure:m ~)
  =/  got  (de-inbox:arm (gj:arm job 'op'))
  ?:  ?=(%| -.got)  (pure:m ~)
  =/  o=inbox-op:arm  p.got
  ?+  -.o  (pure:m ~)
    %refresh              (inbox-refresh 1 u.src)
    %checkout             (inbox-checkout 1 u.src rail.o plan.o amount.o nonce.o)
    %cancel-checkout      (inbox-cancel-checkout 1 u.src checkout.o)
    %cancel-subscription  (inbox-cancel 1 u.src)
    %lease                (inbox-lease 1 u.src)
    %drop-lease           (inbox-drop-lease 1 u.src)
    %delete-account       (inbox-delete 1 id u.src nonce.o)
  ==
::  +inbox-refresh: reconcile any active lease (throttled to once every
::  five seconds per ship) so live customer balance refreshes see recent
::  provider spend, then ensure the account view is rewritten and pushed.
::
++  inbox-refresh
  |=  [up=@ud src=@p]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  lj=json  bind:m  (read-json (rf up (acct-dir src) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm lj)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m
    ?~  held  (pure:(fiber:fiber:nexus ,~) ~)
    ?:  (lth now (add checked.u.held ~s5))
      (pure:(fiber:fiber:nexus ,~) ~)
    ;<  got=[ok=? why=@t]  bind:(fiber:fiber:nexus ,~)  (reconcile up src)
    ::  stamp checked even on upstream failure so a failing provider cannot
    ::  be hammered past the 5s per-ship throttle
    ?:  ok.got  (pure:(fiber:fiber:nexus ,~) ~)
    (touch-seen up src hash.u.held usage-seen.u.held now)
  ::  always write-view (FIFO-ordered after any lease-spend/touch-lease) so
  ::  rev advances and the customer receives a push nudge even when idle
  ;<  ~  bind:m  (poke-writer up (ship-op 'write-view' src))
  (note-inbox-at up 'refresh' & '' who)
::  +do-inbox-op: the op, decoded, turned into writer pokes or spawned
::  into /jobs when it talks to an external payment or provider rail.
::
++  do-inbox-op
  |=  [src=@p o=inbox-op:arm]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ?-    -.o
      %hello
    ;<  ~  bind:m  (poke-writer 0 (ship-op 'open-account' src))
    ;<  ~  bind:m  (poke-writer 0 (ship-op 'seen' src))
    (note-inbox 'hello' & '' who)
      %refresh
    (spawn-job who 'refresh' (rap 3 'ref:' who ~) (job-json src o))
      %got-key
    ;<  ~  bind:m  (poke-writer 0 (ship-id-op 'drop-pending' src id.o))
    (note-inbox 'got-key' & '' who)
      %drop-key
    ;<  ~  bind:m  (poke-writer 0 (ship-id-op 'drop-key' src id.o))
    (note-inbox 'drop-key' & '' who)
      %mint-key             (inbox-mint src name.o nonce.o)
      %checkout             (spawn-job who 'checkout' (rap 3 'chk:' who ':' nonce.o ~) (job-json src o))
      %cancel-subscription  (spawn-job who 'cancel-subscription' (rap 3 'csub:' who ~) (job-json src o))
      %lease                (spawn-job who 'lease' (rap 3 'lse:' who ~) (job-json src o))
      %drop-lease           (spawn-job who 'drop-lease' (rap 3 'dlse:' who ~) (job-json src o))
      ::  delete-account is dispatched in +take-inbox before opening an account
      %delete-account       (pure:m ~)
      %cancel-checkout      (spawn-job who 'cancel-checkout' (rap 3 'cxl:' who ':' checkout.o ~) (job-json src o))
  ==
::  +inbox-delete: the customer asks for its account to go. Money
::  first: wait for any other in-flight job for this ship, close every
::  open session and invoice, settle a payment already made and not yet
::  credited, revoke the lease key and delete the Stripe Customer, and
::  any of those failing refuses the whole op and deletes nothing. Then
::  the writer removes everything and answers the tombstone last.
::
++  inbox-delete
  |=  [up=@ud id=@ta src=@p nonce=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ::  a delete already answered is answered: the customer resends until
  ::  it reads the tombstone, and an account opened again since must not
  ::  go with a resend, nor with another ship's guess at the nonce
  ;<  tomb=json  bind:m  (read-json (rf up /tombstones (tombstone-name nonce)))
  ?:  =(nonce (gs:arm tomb 'nonce'))  (note-inbox-at up 'delete-account' & 'already answered' '')
  ::  wait for any other in-flight job for this ship so a concurrent
  ::  checkout or lease cannot leave an orphan Stripe session or key
  ;<  clear=?  bind:m  (await-ship-jobs up who id 10)
  ?.  clear
    =/  why=@t  'another operation is in flight for this account; try again'
    ;<  ~  bind:m
      %+  poke-writer  up
      %-  pairs:enjs:format
      :~  ['op' s+'tombstone']
          ['ship' s+who]
          ['nonce' s+nonce]
          ['deleted' b+|]
          ['why' s+why]
      ==
    (note-inbox-at up 'delete-account' | why who)
  ::  and a debt is not deleted with the account it is owed on
  ;<  aj=json  bind:m  (read-json (rf up (acct-dir src) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?:  &(?=(^ a) !(syn:si balance.u.a))
    =/  why=@t  'balance: below zero; top up to settle it, then delete'
    ;<  ~  bind:m
      %+  poke-writer  up
      %-  pairs:enjs:format
      :~  ['op' s+'tombstone']
          ['ship' s+who]
          ['nonce' s+nonce]
          ['deleted' b+|]
          ['why' s+why]
      ==
    (note-inbox-at up 'delete-account' | why who)
  ;<  got=[ok=? why=@t]  bind:m  (settle-money up src)
  ?.  ok.got
    ;<  ~  bind:m
      %+  poke-writer  up
      %-  pairs:enjs:format
      :~  ['op' s+'tombstone']
          ['ship' s+who]
          ['nonce' s+nonce]
          ['deleted' b+|]
          ['why' s+why.got]
      ==
    (note-inbox-at up 'delete-account' | why.got who)
  ;<  ~  bind:m
    %+  poke-writer  up
    %-  pairs:enjs:format
    :~  ['op' s+'delete-account']
        ['ship' s+who]
        ['nonce' s+nonce]
    ==
  ::  the ring row names no ship: the deletion is the last thing about
  ::  the ship this vendor keeps, and the writer scrubs the rest
  (note-inbox-at up 'delete-account' & '' '')
::  +settle-money: the money side of a deletion, in the order that
::  leaves the least undone when a step fails: sessions, invoices, the
::  lease key, then the Stripe Customer, which is the one step Stripe
::  cannot undo. Every call takes gone (404) as done, so a retry after
::  a partial failure converges. Answers why when a step refused.
::
++  settle-money
  |=  [up=@ud who=@p]
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ;<  aj=json  bind:m  (read-json (rf up (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (pure:m [& ''])
  ;<  s=settings:arm  bind:m  (settings-of up)
  ;<  cj=json  bind:m  (read-json (rf up (acct-dir who) %'checkouts.json'))
  =/  rows=(list json)
    ?.  ?=([%o *] cj)  ~
    (turn ~(tap by p.cj) |=([k=@t j=json] j))
  ;<  ledger=(list [name=@ta =row:arm])  bind:m  (ledger-of up who)
  ;<  why=@t  bind:m  (close-checkouts up s rows ledger)
  ?.  =('' why)  (pure:m [| why])
  ;<  lj=json  bind:m  (read-json (rf up (acct-dir who) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm lj)
  ;<  why=@t  bind:m
    ?~  held  (pure:(fiber:fiber:nexus ,@t) '')
    ::  what the key spent since the last tick is charged before it goes
    ;<  *  bind:(fiber:fiber:nexus ,@t)  (reconcile up who)
    =/  pid=@t  ?:(=('' provider.u.held) lease-provider.s provider.u.held)
    ;<  road=(unit [base=@t key=@t])  bind:(fiber:fiber:nexus ,@t)  (lease-road up pid)
    (kill-upstream road hash.u.held)
  ?.  =('' why)  (pure:m [| why])
  ?:  =('' stripe-customer.u.a)  (pure:m [& ''])
  ?:  =('' stripe-key.s)  (pure:m [| 'stripe_key: not set'])
  ;<  res=[status=@ud body=@t]  bind:m
    %-  fetch
    (customer-delete-request:astripe stripe-url.s stripe-key.s stripe-customer.u.a)
  ?:  |((two-xx status.res) =(404 status.res))  (pure:m [& ''])
  (pure:m [| (stripe-why status.res body.res)])
::  +close-checkouts: every open checkout row closed on its rail, and a
::  payment that already landed on one settled. A stub row has no sid
::  and nothing to close. Answers the first refusal, or blank.
::
++  close-checkouts
  |=  [up=@ud s=settings:arm rows=(list json) ledger=(list [name=@ta =row:arm])]
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ?~  rows  (pure:m '')
  =/  r=json  i.rows
  =/  rail=@t  (gs:arm r 'rail')
  =/  sid=@t  (gs:arm r 'sid')
  =/  status=@t  (gs:arm r 'status')
  =/  open=?  |(=('pending' status) =('processing' status))
  ;<  why=@t  bind:m
    ?:  |(=('' sid) !open)  (pure:(fiber:fiber:nexus ,@t) '')
    ?:  =('stripe' rail)  (close-session up s sid ledger)
    ?:  =('btcpay' rail)  (close-invoice up s sid ledger)
    (pure:(fiber:fiber:nexus ,@t) '')
  ?.  =('' why)  (pure:m why)
  (close-checkouts up s t.rows ledger)
::  +close-session: a Stripe session expired. One that already
::  completed cannot be, so it is read back: paid and not on the
::  ledger, the money goes back to the card now, since the account it
::  was for is going. An intent already refunded is done.
::
++  close-session
  |=  [up=@ud s=settings:arm sid=@t ledger=(list [name=@ta =row:arm])]
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ?:  =('' stripe-key.s)  (pure:m 'stripe_key: not set')
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (session-expire-request:astripe stripe-url.s stripe-key.s sid))
  ?:  |((two-xx status.res) =(404 status.res))  (pure:m '')
  ?.  =(400 status.res)  (pure:m (stripe-why status.res body.res))
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (session-request:astripe stripe-url.s stripe-key.s sid))
  ?.  (two-xx status.res)  (pure:m (stripe-why status.res body.res))
  =/  got  (read-session:astripe body.res)
  ?~  got  (pure:m 'stripe answered no session')
  ?.  paid.u.got  (pure:m '')
  ?:  (has-ref ledger id.u.got)  (pure:m '')
  ?:  =('' intent.u.got)  (pure:m 'stripe: a paid session with no payment intent')
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (refund-request:astripe stripe-url.s stripe-key.s intent.u.got))
  =/  code=@t
    (gs:arm (gj:arm (fall (de:json:html body.res) ~) 'error') 'code')
  ?:  |((two-xx status.res) =('charge_already_refunded' code))
    ;<  ~  bind:m  (poke-note up 'stripe.refund' & (rap 3 sid ' refunded' ~))
    (pure:m '')
  (pure:m (stripe-why status.res body.res))
::  +close-invoice: a BTCPay invoice read back. Money already on it,
::  settled or still confirming, is recorded for the owner to refund;
::  one nobody paid is marked invalid so nobody can.
::
++  close-invoice
  |=  [up=@ud s=settings:arm id=@t ledger=(list [name=@ta =row:arm])]
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  =/  unset=?
    ?|  =('' btcpay-url.s)
        =('' btcpay-store.s)
        =('' btcpay-key.s)
    ==
  ?:  unset  (pure:m 'btcpay: not set')
  ;<  res=[status=@ud body=@t]  bind:m
    %-  fetch
    (invoice-get-request:abtc btcpay-url.s btcpay-store.s btcpay-key.s id)
  ?:  =(404 status.res)  (pure:m '')
  ?.  (two-xx status.res)  (pure:m (btcpay-why status.res body.res))
  =/  got  (read-invoice:abtc body.res)
  ?~  got  (pure:m 'btcpay answered no invoice')
  =/  st=@t  status.u.got
  ?:  |(=('Settled' st) =('Processing' st))
    ?:  (has-ref ledger id)  (pure:m '')
    =/  micro=@ud  (fall (micro-of:abtc amount.u.got) 0)
    ;<  ~  bind:m
      %+  poke-writer  up
      %-  pairs:enjs:format
      :~  ['op' s+'refund-due']
          ['id' s+id]
          ['rail' s+'btcpay']
          ['amount' (en-num:arm micro)]
      ==
    (pure:m '')
  ?:  |(=('Expired' st) =('Invalid' st))  (pure:m '')
  ;<  res=[status=@ud body=@t]  bind:m
    %-  fetch
    %-  invoice-status-request:abtc
    [btcpay-url.s btcpay-store.s btcpay-key.s id 'Invalid']
  ?:  |((two-xx status.res) =(404 status.res))  (pure:m '')
  (pure:m (btcpay-why status.res body.res))
::  +inbox-cancel-checkout: the customer stops a checkout it has not
::  paid. Only a pending one: its Stripe session expires or its BTCPay
::  invoice goes Invalid, and the row turns cancelled with no url, so
::  the customer's Open link goes. A payment that landed first wins: the
::  row keeps its status with a note, and the rail's own event credits
::  it. Nothing here refunds; that is +close-session's, for an account
::  that is going.
::
++  inbox-cancel-checkout
  |=  [up=@ud src=@p nonce=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  cj=json  bind:m  (read-json (rf up (acct-dir src) %'checkouts.json'))
  =/  row=json  (gj:arm cj nonce)
  ?.  ?=([%o *] row)  (note-inbox-at up 'cancel-checkout' | 'no such checkout' who)
  =/  status=@t  (gs:arm row 'status')
  =/  url=@t  (gs:arm row 'url')
  ?:  =('processing' status)
    =/  why=@t  'a payment is already on its way'
    ;<  ~  bind:m
      (recheck-checkout up src nonce row url status (rap 3 'not cancelled: ' why ~) status)
    (note-inbox-at up 'cancel-checkout' | why who)
  ?.  =('pending' status)
    (note-inbox-at up 'cancel-checkout' | (rap 3 'not open: ' status ~) who)
  ;<  s=settings:arm  bind:m  (settings-of up)
  =/  rail=@t  (gs:arm row 'rail')
  =/  sid=@t  (gs:arm row 'sid')
  ;<  why=@t  bind:m
    ?:  =('' sid)  (pure:(fiber:fiber:nexus ,@t) '')
    ?:  =('stripe' rail)  (cancel-session s sid)
    ?:  =('btcpay' rail)  (cancel-invoice up src nonce row s sid)
    (pure:(fiber:fiber:nexus ,@t) '')
  ?.  =('' why)
    ;<  ~  bind:m
      (recheck-checkout up src nonce row url status (rap 3 'not cancelled: ' why ~) status)
    (note-inbox-at up 'cancel-checkout' | why who)
  ::  a BTCPay row was written by +cancel-invoice itself, before BTCPay
  ;<  ~  bind:m
    ?:  &(=('btcpay' rail) !=('' sid))  (pure:(fiber:fiber:nexus ,~) ~)
    (recheck-checkout up src nonce row '' 'cancelled' 'cancelled by the customer' 'pending')
  (note-inbox-at up 'cancel-checkout' & '' who)
::  +cancel-session: a Stripe session expired so nobody can pay it.
::  Blank when it is gone or was already; one that completed first is
::  read back, and paid is the refusal.
::
++  cancel-session
  |=  [s=settings:arm sid=@t]
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ?:  =('' stripe-key.s)  (pure:m 'stripe_key: not set')
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (session-expire-request:astripe stripe-url.s stripe-key.s sid))
  ?:  |((two-xx status.res) =(404 status.res))  (pure:m '')
  ?.  =(400 status.res)  (pure:m (stripe-why status.res body.res))
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (session-request:astripe stripe-url.s stripe-key.s sid))
  ?.  (two-xx status.res)  (pure:m (stripe-why status.res body.res))
  =/  got  (read-session:astripe body.res)
  ?~  got  (pure:m 'stripe answered no session')
  ?:  paid.u.got  (pure:m 'paid before the cancel arrived')
  (pure:m '')
::  +cancel-invoice: a BTCPay invoice marked Invalid so nobody can pay
::  it. Money already on it, settled or confirming, is the refusal.
::  Every other way out writes the row here, cancelled, and BEFORE
::  BTCPay is told, since BTCPay's own InvoiceInvalid event can land
::  before this fiber writes again; if BTCPay refuses, the row goes
::  back to pending and the caller writes why.
::
++  cancel-invoice
  |=  [up=@ud src=@p nonce=@t row=json s=settings:arm id=@t]
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ?:  |(=('' btcpay-url.s) =('' btcpay-store.s) =('' btcpay-key.s))
    (pure:m 'btcpay: not set')
  ;<  res=[status=@ud body=@t]  bind:m
    %-  fetch
    (invoice-get-request:abtc btcpay-url.s btcpay-store.s btcpay-key.s id)
  =/  gone=?  =(404 status.res)
  ?.  |(gone (two-xx status.res))  (pure:m (btcpay-why status.res body.res))
  =/  got  ?:(gone ~ (read-invoice:abtc body.res))
  ?:  &(!gone ?=(~ got))  (pure:m 'btcpay answered no invoice')
  =/  st=@t  ?~(got '' status.u.got)
  ?:  |(=('Settled' st) =('Processing' st))  (pure:m 'paid before the cancel arrived')
  ;<  ~  bind:m
    (recheck-checkout up src nonce row '' 'cancelled' 'cancelled by the customer' 'pending')
  ?:  |(gone =('Expired' st) =('Invalid' st))  (pure:m '')
  ;<  res=[status=@ud body=@t]  bind:m
    %-  fetch
    (invoice-status-request:abtc btcpay-url.s btcpay-store.s btcpay-key.s id 'Invalid')
  ?:  |((two-xx status.res) =(404 status.res))  (pure:m '')
  ;<  ~  bind:m
    (recheck-checkout up src nonce row (gs:arm row 'url') 'pending' '' 'cancelled')
  (pure:m (btcpay-why status.res body.res))
::  +recheck-checkout: one row's url, status and note rewritten by the
::  writer only while its status is still .was, so a payment that lands
::  between the read and this write is never overwritten
::
++  recheck-checkout
  |=  [up=@ud src=@p nonce=@t row=json url=@t status=@t note=@t was=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  %-  pairs:enjs:format
  :~  ['op' s+'set-checkout']
      ['ship' s+(scot %p src)]
      ['nonce' s+nonce]
      ['rail' s+(gs:arm row 'rail')]
      ['plan' s+(gs:arm row 'plan')]
      ['amount' (en-num:arm (gn:arm row 'amount'))]
      ['url' s+url]
      ['sid' s+(gs:arm row 'sid')]
      ['intent' s+(gs:arm row 'intent')]
      ['expires' s+(gs:arm row 'expires')]
      ['status' s+status]
      ['note' s+note]
      ['if_status' s+was]
  ==
::  +inbox-cancel: the customer asks Stripe to stop renewing. The row on
::  the account stays until customer.subscription.deleted arrives, so
::  what it already paid for is still its own until the period ends.
::
++  inbox-cancel
  |=  [up=@ud src=@p]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  aj=json  bind:m  (read-json (rf up (acct-dir src) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (note-inbox-at up 'cancel-subscription' | 'no account' who)
  ?:  =('' stripe-subscription.u.a)
    (note-inbox-at up 'cancel-subscription' | 'no subscription' who)
  ;<  s=settings:arm  bind:m  (settings-of up)
  ?:  =('' stripe-key.s)
    (note-inbox-at up 'cancel-subscription' | 'stripe_key: not set' who)
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (cancel-request:astripe stripe-url.s stripe-key.s stripe-subscription.u.a))
  ?.  (two-xx status.res)
    (note-inbox-at up 'cancel-subscription' | (stripe-why status.res body.res) who)
  (note-inbox-at up 'cancel-subscription' & 'cancels at period end' who)
::  +inbox-mint: a key minted for a customer ship, the same way the
::  owner's route mints one. The row goes to keys.json hashed; the
::  secret goes to pending.json and to the view, and nowhere else.
::
++  inbox-mint
  |=  [src=@p name=@t nonce=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  pend=json  bind:m  (read-json (rf 0 (acct-dir src) %'pending.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] pend) p.pend ~)
  ::  the nonce is the customer's idempotency key: a resend after a
  ::  timeout is a no-op, not a second key
  ?:  (has-nonce pm nonce)  (note-inbox 'mint-key' & 'already minted' who)
  ;<  eny=@uvJ  bind:m  get-entropy:io
  ;<  now=@da  bind:m  get-time:io
  =/  id=@t  (id-of:arm eny)
  =/  salt=@t  (scot %uv (end [3 10] (rsh [3 5] eny)))
  =/  secret=@t  (secret-of:arm (rsh [3 15] eny))
  =/  k=key:arm  [id name salt (hash-token:arm salt secret) now ~]
  ;<  ~  bind:m
    %+  poke-writer  0
    %-  pairs:enjs:format
    :~  ['op' s+'add-key']
        ['ship' s+who]
        ['key' (en-key-row:arm k)]
        ['quiet' b+&]
    ==
  ;<  ~  bind:m
    %+  poke-writer  0
    %-  pairs:enjs:format
    :~  ['op' s+'set-pending']
        ['ship' s+who]
        ['id' s+id]
        ['secret' s+secret]
        ['nonce' s+nonce]
        ['name' s+name]
    ==
  ::  the note carries the op and the ship: the ring never sees a secret
  (note-inbox 'mint-key' & '' who)
::  +put-checkout: one checkout row on an account, whatever came of it.
::  Every branch below ends here, so the customer sees an answer in the
::  view even when the answer is a refusal.
::
++  put-checkout
  |=  $:  up=@ud
          src=@p
          nonce=@t
          rail=@t
          plan=@t
          amount=@ud
          url=@t
          sid=@t
          expires=@da
          status=@t
          note=@t
      ==
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  %-  pairs:enjs:format
  :~  ['op' s+'set-checkout']
      ['ship' s+(scot %p src)]
      ['nonce' s+nonce]
      ['rail' s+rail]
      ['plan' s+plan]
      ['amount' (en-num:arm amount)]
      ['url' s+url]
      ['sid' s+sid]
      ['expires' (en-time:arm expires)]
      ['status' s+status]
      ['note' s+note]
  ==
::  +refuse-checkout: a refused row and a line in /tr/inbox, one arm, so
::  every refusal below reads the same
::
++  refuse-checkout
  |=  [up=@ud src=@p nonce=@t rail=@t plan=@t amount=@ud expires=@da status=@t why=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ~  bind:m  (put-checkout up src nonce rail plan amount '' '' expires status why)
  (note-inbox-at up 'checkout' | why (scot %p src))
::  +public-of: where a customer reaches this vendor over HTTP
::
++  public-of
  |=  s=settings:arm
  ^-  @t
  ?:(=('' public-url.s) 'http://localhost:8080' public-url.s)
::  +inbox-checkout: stub mode answers a local page that credits the
::  account; live mode makes a real Stripe Checkout Session on the card
::  rail and a real BTCPay invoice on the bitcoin one.
::
++  inbox-checkout
  |=  [up=@ud src=@p rail=@t plan=@t amount=@ud nonce=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  cj=json  bind:m  (read-json (rf up (acct-dir src) %'checkouts.json'))
  =/  cm=(map @t json)  ?:(?=([%o *] cj) p.cj ~)
  ::  a nonce already here answers the row that is already here
  ?:  (~(has by cm) nonce)  (note-inbox-at up 'checkout' & 'already open' who)
  ;<  s=settings:arm  bind:m  (settings-of up)
  ;<  now=@da  bind:m  get-time:io
  ::  how long a checkout stays open is the rail's own setting, since a
  ::  card session and a bitcoin invoice do not live alike
  =/  card=@da  (add now (mul ~m1 stripe-minutes.s))
  =/  coin=@da  (add now (mul ~m1 btcpay-minutes.s))
  =/  expires=@da  ?:(=('btcpay' rail) coin card)
  ;<  our=@p  bind:m  get-our:io
  ::  stub mode moves no money, so another ship's checkout there would
  ::  be credit for nothing, spent on the owner's provider keys
  ?:  &(?=(%stub mode.s) !=(src our) !stub-open.s)
    %-  refuse-checkout
    [up src nonce rail plan amount expires 'refused' 'this vendor takes no payments yet']
  ?:  ?=(%stub mode.s)
    =/  url=@t
      %^  rap  3  (public-of s)
      :~  '/apps/armillary/pay/stub?ship='
          who
          '&nonce='
          nonce
      ==
    ;<  ~  bind:m
      (put-checkout up src nonce rail plan amount url '' expires 'pending' '')
    (note-inbox-at up 'checkout' & '' who)
  ?:  =('stripe' rail)  (stripe-checkout up src s plan amount nonce card)
  ?:  =('btcpay' rail)  (btcpay-checkout up src s plan amount nonce coin)
  %-  refuse-checkout
  [up src nonce rail plan amount expires 'refused' 'rail: stripe or btcpay']
::  +stripe-checkout: the live card rail. Every 400-class refusal is a
::  row with status refused and a note naming the field, since the
::  customer reads the view and nothing else.
::
++  stripe-checkout
  |=  [up=@ud src=@p s=settings:arm plan=@t amount=@ud nonce=@t expires=@da]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  plans=(list plan:arm)  bind:m  (plans-of up)
  =/  row=(unit plan:arm)  ?:(=('' plan) ~ (find-plan:arm plans plan))
  =/  named=?  !=('' plan)
  =/  found=?  ?=(^ row)
  =/  bad=@t
    ?:  =('' stripe-key.s)  'stripe_key: not set'
    ?:  &(named !=(0 amount))  'plan and amount: choose one'
    ?:  &(named !found)  'plan: unknown'
    ?:  &(!named (lth amount min-topup.s))  'amount: below the minimum'
    ''
  ?.  =('' bad)
    (refuse-checkout up src nonce 'stripe' plan amount expires 'refused' bad)
  ::  one Customer per ship, made on the first live checkout and kept
  ::  on the account row from then on
  ;<  cus=[ok=? id=@t why=@t]  bind:m  (stripe-customer-of up src s)
  ?.  ok.cus
    (refuse-checkout up src nonce 'stripe' plan amount expires 'refused' why.cus)
  =/  base=@t  (public-of s)
  =/  success=@t
    (rap 3 base '/apps/armillary/pay/return?ship=' (url-encode:ahttp who) ~)
  =/  cancel=@t  (rap 3 success '&cancelled=1' ~)
  =/  secs=@ud  (unix-secs:arm expires)
  ?~  row
    =/  req=request:http
      %-  topup-request:astripe
      :*  stripe-url.s
          stripe-key.s
          who
          id.cus
          (div amount 10.000)
          'Talon inference credit'
          success
          cancel
          secs
      ==
    (finish-checkout up src nonce plan amount expires req)
  ?:  ?=(%topup kind.u.row)
    =/  req=request:http
      %-  topup-request:astripe
      :*  stripe-url.s
          stripe-key.s
          who
          id.cus
          (div price.u.row 10.000)
          'Talon inference credit'
          success
          cancel
          secs
      ==
    (finish-checkout up src nonce plan price.u.row expires req)
  ?:  =('' stripe-price.u.row)
    %-  refuse-checkout
    [up src nonce 'stripe' plan amount expires 'refused' 'plan: not on Stripe yet']
  =/  req=request:http
    %-  subscription-request:astripe
    :*  stripe-url.s
        stripe-key.s
        who
        id.cus
        stripe-price.u.row
        plan
        success
        cancel
    ==
  (finish-checkout up src nonce plan price.u.row expires req)
::  +stripe-customer-of: the account's Stripe Customer, made on Stripe
::  when the row has none yet. A create that fails refuses the checkout
::  the way any other Stripe failure does: a session opened without the
::  Customer would strand the ship on a second buyer.
::
++  stripe-customer-of
  |=  [up=@ud src=@p s=settings:arm]
  =/  m  (fiber:fiber:nexus ,[ok=? id=@t why=@t])
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  aj=json  bind:m  (read-json (rf up (acct-dir src) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?:  ?&(?=(^ a) !=('' stripe-customer.u.a))
    (pure:m [& stripe-customer.u.a ''])
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch-for (customer-request:astripe stripe-url.s stripe-key.s who) ~s30)
  ?.  (two-xx status.res)
    (pure:m [| '' (stripe-why status.res body.res)])
  =/  got=(unit @t)  (read-id:astripe body.res)
  ?~  got  (pure:m [| '' 'stripe answered no customer'])
  ?.  =(who (gs:arm (gj:arm (fall (de:json:html body.res) ~) 'metadata') 'ship'))
    (pure:m [| '' 'stripe answered for another customer'])
  ;<  ~  bind:m
    %+  poke-writer  up
    %-  pairs:enjs:format
    :~  ['op' s+'set-stripe-customer']
        ['ship' s+who]
        ['customer' s+u.got]
    ==
  (pure:m [& u.got ''])
::  +btcpay-checkout: the live bitcoin rail. One BTCPay invoice offers
::  both on chain and Lightning, so there is one call here and not two.
::  Every 400-class refusal is a row with status refused and a note
::  naming the field, since the customer reads the view and nothing
::  else.
::
++  btcpay-checkout
  |=  [up=@ud src=@p s=settings:arm plan=@t amount=@ud nonce=@t expires=@da]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  plans=(list plan:arm)  bind:m  (plans-of up)
  =/  row=(unit plan:arm)  ?:(=('' plan) ~ (find-plan:arm plans plan))
  =/  named=?  !=('' plan)
  =/  found=?  ?=(^ row)
  =/  subbed=?  ?:(?=(^ row) ?=(%subscription kind.u.row) |)
  =/  unset=?
    ?|  =('' btcpay-url.s)
        =('' btcpay-store.s)
        =('' btcpay-key.s)
    ==
  =/  bad=@t
    ?:  unset  'btcpay: not set'
    ?:  &(named !=(0 amount))  'plan and amount: choose one'
    ?:  &(named !found)  'plan: unknown'
    ?:  subbed  'plan: subscriptions are card only'
    ?:  &(!named (lth amount min-topup.s))  'amount: below the minimum'
    ''
  ?.  =('' bad)
    (refuse-checkout up src nonce 'btcpay' plan amount expires 'refused' bad)
  ::  a top-up plan's price is the amount; a bare amount is its own
  =/  micro=@ud  ?~(row amount price.u.row)
  =/  base=@t  (public-of s)
  =/  back=@t
    %^  rap  3  base
    :~  '/apps/armillary/pay/return?ship='
        (url-encode:ahttp who)
        '&nonce='
        (url-encode:ahttp nonce)
        '&rail=btcpay'
    ==
  =/  req=request:http
    %-  invoice-request:abtc
    :*  btcpay-url.s
        btcpay-store.s
        btcpay-key.s
        who
        nonce
        micro
        back
        btcpay-minutes.s
    ==
  (finish-btc-checkout up src nonce plan micro expires req)
::  +finish-btc-checkout: the call to BTCPay and the row it leaves
::  behind. The checkout link is the page that offers both rails.
::
++  finish-btc-checkout
  |=  [up=@ud src=@p nonce=@t plan=@t amount=@ud expires=@da req=request:http]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  res=[status=@ud body=@t]  bind:m  (fetch-for req ~s30)
  ?.  (two-xx status.res)
    =/  why=@t  (btcpay-why status.res body.res)
    (refuse-checkout up src nonce 'btcpay' plan amount expires 'refused' why)
  =/  got  (read-invoice:abtc body.res)
  ?~  got
    %-  refuse-checkout
    [up src nonce 'btcpay' plan amount expires 'refused' 'btcpay answered no invoice']
  ?.  &(=(who ship.u.got) =(nonce nonce.u.got))
    %-  refuse-checkout
    [up src nonce 'btcpay' plan amount expires 'refused' 'btcpay answered for another checkout; try again']
  ;<  ~  bind:m
    %-  put-checkout
    [up src nonce 'btcpay' plan amount link.u.got id.u.got expires 'pending' '']
  (note-inbox-at up 'checkout' & '' who)
::  +finish-checkout: the call to Stripe and the row it leaves behind.
::  Runs inside an ephemeral /jobs fiber so other customers never wait.
::
++  finish-checkout
  |=  [up=@ud src=@p nonce=@t plan=@t amount=@ud expires=@da req=request:http]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=@t  (scot %p src)
  ;<  res=[status=@ud body=@t]  bind:m  (fetch-for req ~s30)
  ?.  (two-xx status.res)
    =/  why=@t  (stripe-why status.res body.res)
    (refuse-checkout up src nonce 'stripe' plan amount expires 'refused' why)
  =/  got  (read-session:astripe body.res)
  ?~  got
    %-  refuse-checkout
    [up src nonce 'stripe' plan amount expires 'refused' 'stripe answered no session']
  ::  an answer is matched to its request by order alone, so a session
  ::  made for another ship is a late answer to another call
  ?.  =(who ship.u.got)
    %-  refuse-checkout
    [up src nonce 'stripe' plan amount expires 'refused' 'stripe answered for another checkout; try again']
  ;<  ~  bind:m
    %-  put-checkout
    [up src nonce 'stripe' plan amount url.u.got id.u.got expires 'pending' '']
  (note-inbox-at up 'checkout' & '' who)
::  ==  the tick: the vendor's housekeeping
::
::  +tick-round: a pass, then ten minutes or a prod, then again. A
::  vendor with no accounts does nothing and costs nothing.
::
::    The owner's prod forces the pass: a timer wake takes the nine
::    minute rule below, a prod means do it now. The loop recurses by
::    arm name, since a $ with arguments inside a ;< continuation
::    cannot find the trap.
::
++  tick-round
  |=  force=?
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ~  bind:m  (tick-pass force)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m  (set-timer:io /tick (add now ~m10))
  tick-wait
::  +tick-wait: the next pass is the timer's or the owner's. A prod that
::  asks for views writes the views that are behind and waits on; a late
::  HTTP answer or another fiber's wake is nothing to this one.
::
++  tick-wait
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  [=from:fiber:nexus =sage:tarball]  bind:m  take-poke-quiet
  ?:  =([/ %timer-wake] p.sage)
    =/  wir=path  (fall (mole |.(!<(path q.sage))) /)
    ?.  =(/tick wir)  tick-wait
    (tick-round |)
  ?.  =([/ %json] p.sage)  tick-wait
  =/  jon=json  (fall (mole |.(!<(json q.sage))) ~)
  =/  one=(unit @p)  (slaw %p (gs:arm jon 'lease'))
  ?^  one
    ;<  ~  bind:m  (tick-one-lease u.one)
    tick-wait
  ?:  (gb:arm jon 'views')
    ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts 0)
    ;<  now=@da  bind:m  get-time:io
    ;<  ~  bind:m  (tick-views (turn all |=([a=account:arm n=@ud] ship.a)) now)
    tick-wait
  ?:  (gb:arm jon 'autobill')
    ;<  ~  bind:m  spawn-autobill-job
    tick-wait
  ;<  ~  bind:m  (cancel-timer:io /tick)
  (tick-round &)
::  +spawn-autobill-job: run automated billing in a deduplicated
::  ephemeral /jobs/autobill fiber so host-billing HTTP requests never
::  block tick.sig's lease reconciliation or compaction passes.
::
++  spawn-autobill-job
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ex=?  bind:m  (peek-exists:io (rf 0 /jobs %autobill))
  ?:  ex  (pure:m ~)
  =/  job=json  (pairs:enjs:format ~[['job' s+'auto-billing']])
  ;<  *  bind:m  (make-soft:io (rf 0 /jobs %autobill) |+[[[/ %json] job] ~])
  (pure:m ~)
::  +tick-one-lease: one account's lease once money moved: a lease read
::  disabled, or capped at the old balance, is read again and moved, and
::  a paying account with none is given one, rather than waiting up to
::  ten minutes for the tick. A second first, for the credit's writer
::  step to land.
::
++  tick-one-lease
  |=  who=@p
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ~  bind:m  (nap ~s1)
  ;<  a=(unit account:arm)  bind:m  (live-account-at 0 who)
  ?~  a  (pure:m ~)
  ;<  s=settings:arm  bind:m  (settings-of 0)
  ;<  now=@da  bind:m  get-time:io
  =/  paying=(set @p)
    ?:  |(=('' lease-provider.s) !(syn:si balance.u.a) =(--0 balance.u.a))  ~
    (sy who ~)
  (tick-leases ~[who] now & paying)
::  +tick-pass: give every paying account a lease when this vendor
::  offers them, reconcile every lease that has not been read lately,
::  expire the checkouts whose window has run out, and fold the ledger
::  rows that are too old to read one at a time.
::
++  tick-pass
  |=  force=?
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts 0)
  =/  ships=(list @p)  (turn all |=([a=account:arm n=@ud] ship.a))
  ;<  now=@da  bind:m  get-time:io
  ;<  s=settings:arm  bind:m  (settings-of 0)
  ::  the open accounts with money, when this vendor offers leases
  =/  paying=(set @p)
    ?:  =('' lease-provider.s)  ~
    %-  silt
    %+  murn  all
    |=  [a=account:arm n=@ud]
    ?.  &(!closed.a (syn:si balance.a) !=(--0 balance.a))  ~
    `ship.a
  ;<  ~  bind:m  (tick-leases ships now force paying)
  ;<  ~  bind:m  (tick-views ships now)
  ;<  ~  bind:m
    (poke-writer 0 (pairs:enjs:format ~[['op' s+'expire-checkouts']]))
  ;<  ~  bind:m
    (poke-writer 0 (pairs:enjs:format ~[['op' s+'expire-tombstones']]))
  ;<  ~  bind:m  (tick-reins now)
  ;<  ~  bind:m  (tick-compact ships)
  ;<  ~  bind:m  spawn-autobill-job
  (pure:m ~)
::  +tick-leases: on the timer, a lease read under nine minutes ago is
::  left alone, so a pass right after a lease op does not call the
::  provider again for nothing. A forced pass reads every one.
::
++  tick-leases
  |=  [ships=(list @p) now=@da force=? paying=(set @p)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  ships  (pure:m ~)
  ;<  lj=json  bind:m  (read-json (rf 0 (acct-dir i.ships) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm lj)
  ?~  held
    ::  a paying account with no lease is given one, so its apps call
    ::  the provider on their own capped key and the proxy carries
    ::  nothing. One whose last mint failed shows the error on its page
    ::  and waits for the owner's tick; one given back or dropped by the
    ::  owner waits for the customer to ask. "not offered" is from before
    ::  this vendor named a lease provider, and no longer true.
    =/  err=@t  (gs:arm lj 'error')
    ?.  ?&  (~(has in paying) i.ships)
        ?|  =('' err)
            =('not offered' err)
            &(force !=('given back' err) !=('dropped by the owner' err))
        ==  ==
      (tick-leases t.ships now force paying)
    ;<  ~  bind:m  (inbox-lease 0 i.ships)
    (tick-leases t.ships now force paying)
  ?:  &(!force (lth now (add checked.u.held ~m9)))
    (tick-leases t.ships now force paying)
  ;<  *  bind:m  (reconcile 0 i.ships)
  (tick-leases t.ships now force paying)
::  +tick-views: a view whose ninety days do not end today is written
::  again, so a quiet account's Data view still runs to today: every
::  view once a day, and on the first tick after an update that added
::  the days
::
++  tick-views
  |=  [ships=(list @p) now=@da]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  sug=json  bind:m  (read-json (rf 0 / %'suggested.json'))
  ;<  bj=json  bind:m  (read-json (rf 0 / %'brave.json'))
  =/  want=@t  (end [3 10] (en-iso:arm (sub (sub now (mod now ~d1)) (mul ~d1 89))))
  (views-each ships want (gn:arm sug 'rev') !=('' (gs:arm bj 'key')))
::  +views-each: a view is written again when its days do not end today,
::  its suggested models or search are behind the vendor's, or a charge
::  left its balance behind the account's (+do-debit writes at most a
::  view a minute)
::
++  views-each
  |=  [ships=(list @p) want=@t rev=@ud offered=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  ships  (pure:m ~)
  ;<  vj=json  bind:m  (read-json (rf 0 (acct-dir i.ships) %'view.json'))
  ;<  aj=json  bind:m  (read-json (rf 0 (acct-dir i.ships) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  =/  behind=?
    ?|  !=(want (gs:arm (gj:arm vj 'daily') 'from'))
        !=(rev (gn:arm (gj:arm vj 'suggested') 'rev'))
        !=(offered =(b+& (gj:arm vj 'search_offered')))
        &(?=(^ a) !=((gj:arm vj 'balance') (en-sd:arm balance.u.a)))
    ==
  ;<  ~  bind:m
    ?.  behind  (pure:(fiber:fiber:nexus ,~) ~)
    (poke-writer 0 (ship-op 'write-view' i.ships))
  (views-each t.ships want rev offered)
++  tick-compact
  |=  ships=(list @p)
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  ships  (pure:m ~)
  ;<  ~  bind:m  (poke-writer 0 (ship-op 'expire-holds' i.ships))
  ;<  ~  bind:m  (poke-writer 0 (ship-op 'compact' i.ships))
  (tick-compact t.ships)
::  ==  the client: what this ship asks of its vendor
::
::  +client-loop: send what is queued, read the view, sleep five
::  minutes or until prodded. A ship with no vendor waits and costs
::  nothing. The poke that prods it is a prod and nothing else: what to
::  send is in client.json, written by the writer before the prod.
::
++  client-loop
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  skip-del=?  |
  |-
  ;<  began=@da  bind:m  get-time:io
  ;<  vj=json  bind:m  (read-json (rf 0 / %'vendor.json'))
  =/  vendor=(unit @p)  (resolve-vendor:arm vj)
  ?~  vendor
    ::  a delete op names its vendor itself: it is sent, and its answer
    ::  read, whether or not this ship still has a vendor
    ;<  del=[queued=? aborted=?]  bind:m  (client-deletes began)
    ;<  after=(unit @p)  bind:m  (vendor-of 0)
    ?.  =(vendor after)  $(skip-del |)
    ::  a ship with no vendor waits, but not forever: the prod that
    ::  named a vendor can land before the writer has written it down,
    ::  and then only a second look finds it. A delete op still queued
    ::  is looked after every minute.
    ;<  now=@da  bind:m  get-time:io
    ;<  ~  bind:m  (set-timer:io /idle (add now ?:(queued.del ~m1 ~m5)))
    ;<  *  bind:m  (take-wake /idle)
    ;<  ~  bind:m  (cancel-timer:io /idle)
    $(skip-del |)
  ::  service the active vendor BEFORE pending deletes so a dead vendor
  ::  with a queued delete-account never stalls the current vendor
  ;<  ~  bind:m  (client-pass u.vendor)
  ;<  after=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(vendor after)  $(skip-del |)
  ::  after an abort wakes us out of a dead-vendor delete wait, skip
  ::  re-entering client-deletes on that single immediate follow-up pass
  ::  so we finish servicing the active vendor and wait on /tick instead
  ::  of immediately refiring the dead delete; any fresh wake runs it
  ;<  del=[queued=? aborted=?]  bind:m
    ?.  skip-del  (client-deletes began)
    ;<  q=?  bind:(fiber:fiber:nexus ,[? ?])  has-delete-ops
    (pure:(fiber:fiber:nexus ,[? ?]) [q |])
  ;<  after2=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(vendor after2)  $(skip-del |)
  ;<  fresh-op=?  bind:m  (has-unsent-ops began)
  ?:  fresh-op  $(skip-del |)
  ?:  aborted.del  $(skip-del &)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m  (set-timer:io /tick (add now ?:(queued.del ~m1 ~m5)))
  ;<  ~  bind:m  (take-fresh-prod began)
  ;<  ~  bind:m  (cancel-timer:io /tick)
  $(skip-del |)
++  has-delete-ops
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  %-  pure:m
  (lien ~(tap by om) |=([n=@t j=json] !=('' (gs:arm j 'vendor'))))
++  has-unsent-ops
  |=  began=@da
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ::  op timestamps are whole seconds (ISO-8601), so round began down
  =/  floor=@da  (sub began (mod began ~s1))
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  %-  pure:m
  %+  lien  ~(tap by om)
  |=  [n=@t j=json]
  =/  at=(unit @da)  (gt:arm j 'at')
  ?&  =('' (gs:arm j 'vendor'))
      !(gb:arm j 'sent')
      ?=(^ at)
      (gte u.at floor)
  ==
::  +take-wake: next non-ack poke or matching timer wake on .twire
::
++  take-wake
  |=  twire=path
  =/  m  (fiber:fiber:nexus ,[=from:fiber:nexus =sage:tarball])
  ^-  form:m
  ;<  [=from:fiber:nexus =sage:tarball]  bind:m  take-poke-quiet
  ?:  =([/ %poke-ack] p.sage)  (take-wake twire)
  ?:  =([/ %timer-wake] p.sage)
    ?.  =(twire !<(path q.sage))  (take-wake twire)
    (pure:m [from sage])
  (pure:m [from sage])
::  +take-fresh-prod: the next poke that asks for more than the pass
::  that began at .began did. A prod sent before that pass began is
::  answered by it, since the pass sent every op queued by then and
::  read the view after. Without this, a waiting route's nudge every
::  third second queued pass after pass behind a slow vendor, and a new
::  op waited for the one in flight. Stray poke-acks and timer wakes
::  other than /tick are skipped.
::
++  take-fresh-prod
  |=  began=@da
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ::  the client waits here between passes, so this is where what no
  ::  wait will take is dropped (+take-poke-quiet via +take-wake)
  ;<  [* =sage:tarball]  bind:m  (take-wake /tick)
  ?:  =([/ %timer-wake] p.sage)  (pure:m ~)
  =/  jon=(unit json)
    ?.  =([/ %json] p.sage)  ~
    (mole |.(!<(json q.sage)))
  ?:  ?&  ?=(^ jon)
          (gb:arm u.jon 'checkout_done')
          !(gb:arm u.jon 'peek')
          !(gb:arm u.jon 'op')
      ==
    (take-fresh-prod began)
  =/  at=(unit @da)
    ?~  jon  ~
    (slaw %da (gs:arm u.jon 'at'))
  ?:  &(?=(^ at) (lth u.at began))  (take-fresh-prod began)
  (pure:m ~)
::  +wait-after-send: wait up to .span after firing ops so the vendor
::  can write its view, waking at once if a vendor push, checkout push,
::  new op or vendor abort arrives instead of sleeping the full window
::
+$  wait-send-out  ?(%time %nudge %done %abort)
++  wait-after-send
  |=  [target=@p span=@dr since=@da]
  =/  m  (fiber:fiber:nexus ,wait-send-out)
  ^-  form:m
  ;<  wir=wire  bind:m  (nonce:io /nap)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m  (set-timer:io wir (add now span))
  ;<  out=wait-send-out  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?+  in  [%skip ~]
        ~  [%wait ~]
        [~ %poke * *]
      ?:  (is-abort-for target sage.u.in)  [%done %abort]
      ?:  =([/ %timer-wake] p.sage.u.in)
        ?.(=(wir !<(path q.sage.u.in)) [%skip ~] [%done %time])
      ?.  =([/ %json] p.sage.u.in)  [%skip ~]
      =/  jon=(unit json)  (mole |.(!<(json q.sage.u.in)))
      ?~  jon  [%skip ~]
      =/  at=(unit @da)  (slaw %da (gs:arm u.jon 'at'))
      ?:  &(?=(^ at) (lth u.at since))  [%skip ~]
      ?:  (gb:arm u.jon 'checkout_done')  [%done %done]
      ?:  (gb:arm u.jon 'nudge')  [%done %nudge]
      [%skip ~]
    ==
  ;<  ~  bind:m  (cancel-timer:io wir)
  (pure:m out)
::  +all-nonces-gone: true when every op in .todo had a nonce of its own
::  and every one of them has already been dropped from client.json
::
++  all-nonces-gone
  |=  todo=(list [nonce=@t row=json])
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ?~  todo  (pure:m |)
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  %-  pure:m
  %+  levy  `(list [nonce=@t row=json])`todo
  |=  [n=@t j=json]
  &(!=('' (gs:arm (gj:arm j 'payload') 'nonce')) !(~(has by om) n))
::  +client-pass: one round with the vendor. Send every op not yet sent,
::  wait briefly (waking at once on a vendor push), read the view if not
::  already satisfied by a direct checkout push, then settle any sends
::  still in client.json with a short ack deadline.
::
++  client-pass
  |=  vendor=@p
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  ;<  now=@da  bind:m  get-time:io
  ::  an op goes when it was never sent, or when it was sent two minutes
  ::  ago and the view has still not shown it (the vendor is idempotent
  ::  on its nonce); one queued a day ago without an answer is dropped
  =/  mine=(list [nonce=@t row=json])
    (skim ~(tap by om) |=([n=@t j=json] =('' (gs:arm j 'vendor'))))
  =/  stale=(list @t)
    %+  murn  mine
    |=  [n=@t j=json]
    =/  at=(unit @da)  (gt:arm j 'at')
    ?.  &(?=(^ at) (gth now (add u.at ~d1)))  ~
    `n
  ;<  ~  bind:m  (drop-ops stale)
  =/  todo=(list [nonce=@t row=json])
    %+  sort
      %+  skim  mine
      |=  [n=@t j=json]
      ?:  (~(has in (silt stale)) n)  |
      ?.  (gb:arm j 'sent')  &
      =/  sat=(unit @da)  (gt:arm j 'sent_at')
      &(?=(^ sat) (gth now (add u.sat ~m2)))
    |=  [a=[n=@t j=json] b=[n=@t j=json]]
    (lth (fall (gt:arm j.a 'at') *@da) (fall (gt:arm j.b 'at') *@da))
  ;<  sent-at=@da  bind:m  get-time:io
  ;<  sent=(list sending)  bind:m  (fire-queued vendor todo)
  ;<  woke=wait-send-out  bind:m
    ?~  todo  (pure:(fiber:fiber:nexus ,wait-send-out) %time)
    (wait-after-send vendor ~s2 sent-at)
  ;<  cur=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(`vendor cur)  (cancel-sent sent)
  ::  if a direct checkout push already answered and dropped every op we
  ::  just sent, skip the redundant remote view peek
  ;<  pushed=?  bind:m
    ?.  =(%done woke)  (pure:(fiber:fiber:nexus ,?) |)
    (all-nonces-gone todo)
  ?:  pushed  (cancel-sent sent)
  ;<  t0=@da  bind:m  get-time:io
  ;<  got=(unit json)  bind:m  (peek-view vendor)
  ;<  t1=@da  bind:m  get-time:io
  ;<  cur2=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(`vendor cur2)  (cancel-sent sent)
  ;<  ~  bind:m
    ?~  got  (pure:(fiber:fiber:nexus ,~) ~)
    ::  how long the read itself took travels with the view, so a slow
    ::  balance says whether the vendor or this ship is the slow half
    =/  ms=@ud  (div (sub t1 t0) (div ~s1 1.000))
    =/  doc=json
      ?.  ?=([%o *] u.got)  u.got
      [%o (~(put by p.u.got) 'fetch_ms' (en-num:arm ms))]
    (absorb-view vendor doc)
  (settle-sent vendor sent)
::  +sending: an op fired this pass, and the wires its ack comes back
::  on; ~ when our own inbox took it directly
::
+$  sending  [nonce=@t pay=json row=json wires=(unit [w=wire tw=wire])]
::  +fire-queued: every op waiting, sent without waiting for its ack
::
++  fire-queued
  |=  [vendor=@p todo=(list [nonce=@t row=json])]
  =/  m  (fiber:fiber:nexus ,(list sending))
  ^-  form:m
  ?~  todo  (pure:m ~)
  =/  pay=json  (gj:arm row.i.todo 'payload')
  ;<  our=@p  bind:m  get-our:io
  ;<  wires=(unit [w=wire tw=wire])  bind:m
    =/  n  (fiber:fiber:nexus ,(unit [w=wire tw=wire]))
    ::  our own ship is poked directly, since a ship cannot ames itself
    ?:  =(vendor our)
      ;<  *  bind:n  (poke-soft:io (rf 0 / %'inbox.sig') [[/ %json] pay])
      (pure:n ~)
    ::  nonced ops (checkout, mint-key) get a short 4s ack deadline and
    ::  early wake; nonceless ops wait up to 10s so late nacks are seen
    =/  span=@dr  ?:(!=('' (gs:arm pay 'nonce')) ~s4 ~s10)
    ;<  ws=[w=wire tw=wire]  bind:n
      (remote-poke-fire-for vendor [%& armillary-instance:arm %'inbox.sig'] pay span)
    (pure:n `ws)
  ;<  rest=(list sending)  bind:m  (fire-queued vendor t.todo)
  (pure:m [[nonce.i.todo pay row.i.todo wires] rest])
::  +settle-sent: each op fired this pass, once its ack or its short
::  deadline is in. An op already answered and dropped from client.json
::  cancels its timer at once without waiting. A refused op stays unsent,
::  so the next pass sends it again.
::
++  cancel-sent
  |=  sent=(list sending)
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  sent  (pure:m ~)
  ;<  ~  bind:m
    ?~  wires.i.sent  (pure:(fiber:fiber:nexus ,~) ~)
    (cancel-timer:io tw.u.wires.i.sent)
  (cancel-sent t.sent)
++  settle-sent
  |=  [vendor=@p sent=(list sending)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  sent  (pure:m ~)
  ;<  cur=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(`vendor cur)  (cancel-sent sent)
  =/  f=sending  i.sent
  ::  if absorb-view or a direct checkout push already dropped this
  ::  nonced op, cancel its timer and skip awaiting its ack
  ;<  cj0=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  has-nonce=?  !=('' (gs:arm pay.f 'nonce'))
  =/  still=?  ?=([%o *] (gj:arm (gj:arm cj0 'ops') nonce.f))
  ?:  &(has-nonce !still)
    ;<  ~  bind:m
      ?~  wires.f  (pure:(fiber:fiber:nexus ,~) ~)
      (cancel-timer:io tw.u.wires.f)
    (settle-sent vendor t.sent)
  ;<  res=poke-out  bind:m
    ?~  wires.f  (pure:(fiber:fiber:nexus ,poke-out) %ack)
    (remote-poke-await vendor w.u.wires.f tw.u.wires.f has-nonce)
  ;<  cur2=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(`vendor cur2)  (cancel-sent t.sent)
  ;<  ~  bind:m
    =/  n  (fiber:fiber:nexus ,~)
    ?:  =(%nack res)  (pure:n ~)
    ::  nonceless ops have no view entry to drop them later; after a
    ::  full 10s ack wait without a nack, drop them (same as main) so a
    ::  stale lease or drop-lease can never resend 2m later and flip state
    ?.  has-nonce
      (poke-writer 0 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+nonce.f]]))
    ;<  cj=json  bind:n  (read-json (rf 0 / %'client.json'))
    =/  held=json  (gj:arm (gj:arm cj 'ops') nonce.f)
    ?.  ?=([%o *] held)  (pure:n ~)
    %+  poke-writer  0
    %-  pairs:enjs:format
    :~  ['op' s+'note-op']
        ['nonce' s+nonce.f]
        ['payload' pay.f]
        ['sent' b+&]
        ['vendor' (gj:arm row.f 'vendor')]
    ==
  (settle-sent vendor t.sent)
::  +client-deletes: the delete ops queued, each to the vendor it names.
::  One not yet answered is sent again and its tombstone peeked, on
::  every wake: a poke's ack is unobservable, the vendor deletes an
::  account that is already gone as a no-op, and only the tombstone
::  says it is done. One answered a minute ago that no route collected
::  is dropped, with a ring row when the vendor refused.
::
++  client-deletes
  |=  began=@da
  =/  m  (fiber:fiber:nexus ,[queued=? aborted=?])
  ^-  form:m
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  =/  rows=(list [nonce=@t row=json])
    (skim ~(tap by om) |=([n=@t j=json] !=('' (gs:arm j 'vendor'))))
  ;<  aborted=?  bind:m  (delete-each began rows)
  (pure:m [?=(^ rows) aborted])
++  delete-each
  |=  [began=@da rows=(list [nonce=@t row=json])]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ?~  rows  (pure:m |)
  =/  n=@t  nonce.i.rows
  =/  row=json  row.i.rows
  =/  vendor=(unit @p)  (slaw %p (gs:arm row 'vendor'))
  ?~  vendor  (delete-each began t.rows)
  ;<  now=@da  bind:m  get-time:io
  =/  at=(unit @da)  (gt:arm row 'at')
  ::  the vendor keeps a tombstone a day, so a delete unanswered for a
  ::  day is given up, with a ring row, rather than sent forever
  ?:  &(?=(^ at) (gth now (add u.at ~d1)) !(gb:arm row 'done'))
    ;<  ~  bind:m
      (poke-writer 0 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+n]]))
    ;<  ~  bind:m
      %+  poke-writer  0
      %-  pairs:enjs:format
      :~  ['op' s+'note']
          ['what' s+'delete-account']
          ['ok' b+|]
          ['why' s+'the vendor did not answer within a day; delete again']
          ['ship' s+(scot %p u.vendor)]
      ==
    (delete-each began t.rows)
  ;<  aborted=?  bind:m
    ?:  (gb:arm row 'done')
      ;<  ~  bind:(fiber:fiber:nexus ,?)  (drop-answered n row)
      (pure:(fiber:fiber:nexus ,?) |)
    ::  fire the resend without blocking 30s on its poke ack; cancel the
    ::  unused timer immediately since nothing awaits that ack, and let
    ::  the tombstone peek (interruptible by a vendor-scoped abort prod)
    ::  collect the answer
    ;<  our=@p  bind:(fiber:fiber:nexus ,?)  get-our:io
    ;<  ~  bind:(fiber:fiber:nexus ,?)
      ?:  =(u.vendor our)
        ;<  *  bind:(fiber:fiber:nexus ,~)  (poke-soft:io (rf 0 / %'inbox.sig') [[/ %json] (gj:arm row 'payload')])
        (pure:(fiber:fiber:nexus ,~) ~)
      ;<  ws=[w=wire tw=wire]  bind:(fiber:fiber:nexus ,~)
        (remote-poke-fire u.vendor [%& armillary-instance:arm %'inbox.sig'] (gj:arm row 'payload'))
      (cancel-timer:io tw.ws)
    ;<  res=[got=(unit json) aborted=?]  bind:(fiber:fiber:nexus ,?)  (peek-tombstone u.vendor n)
    ;<  ~  bind:(fiber:fiber:nexus ,?)
      ?~  got.res  (pure:(fiber:fiber:nexus ,~) ~)
      %+  poke-writer  0
      %-  pairs:enjs:format
      :~  ['op' s+'answer-op']
          ['nonce' s+n]
          ['deleted' b+(gb:arm u.got.res 'deleted')]
          ['why' s+(gs:arm u.got.res 'why')]
      ==
    (pure:(fiber:fiber:nexus ,?) aborted.res)
  ?:  aborted  (pure:m &)
  ;<  fresh-op=?  bind:m  (has-unsent-ops began)
  ?:  fresh-op  (pure:m &)
  (delete-each began t.rows)
::  +peek-tombstone: a delete op's answer on the vendor, or ~ while
::  there is none. Our own ship is read locally.
::
++  peek-tombstone
  |=  [vendor=@p nonce=@t]
  =/  m  (fiber:fiber:nexus ,[got=(unit json) aborted=?])
  ^-  form:m
  =/  name=@ta  (tombstone-name nonce)
  ;<  our=@p  bind:m  get-our:io
  ?:  =(vendor our)
    ;<  jon=json  bind:m  (read-json (rf 0 /tombstones name))
    (pure:m [?:(=('' (gs:arm jon 'nonce')) ~ `jon) |])
  =/  road=road:tarball  [%& %& (weld armillary-instance:arm /tombstones) name]
  ;<  res=[got=(unit view:nexus) timed-out=? aborted=?]  bind:m
    (peek-remote-for vendor road ~s20)
  ?.  ?=([~ %file *] got.res)  (pure:m [~ aborted.res])
  (pure:m [(sang-json sang.u.got.res) aborted.res])
::  +drop-answered: an answered delete op nobody collected within a
::  minute, which is what a 202 leaves behind. A refusal is noted here,
::  since the route that would have said so has long since answered.
::
++  drop-answered
  |=  [n=@t row=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  =/  at=(unit @da)  (gt:arm row 'at')
  ?:  &(?=(^ at) (lth now (add u.at ~m1)))  (pure:m ~)
  ;<  ~  bind:m
    ?:  (gb:arm row 'deleted')  (pure:(fiber:fiber:nexus ,~) ~)
    %+  poke-writer  0
    %-  pairs:enjs:format
    :~  ['op' s+'note']
        ['what' s+'delete-account']
        ['ok' b+|]
        ['why' s+(gs:arm row 'why')]
        ['ship' s+(gs:arm row 'vendor')]
    ==
  ::  the route forgot the vendor when it answered 202; a refusal means
  ::  the account is still there, so the vendor comes back, unless the
  ::  owner has named another since
  ;<  vj=json  bind:m  (read-json (rf 0 / %'vendor.json'))
  ;<  ~  bind:m
    ?:  |((gb:arm row 'deleted') !=('' (resolve-vendor-cord:arm vj)))  (pure:(fiber:fiber:nexus ,~) ~)
    (poke-writer 0 (pairs:enjs:format ~[['op' s+'set-vendor'] ['ship' s+(gs:arm row 'vendor')]]))
  (poke-writer 0 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+n]]))
::  +send-op: one op into the vendor's inbox. Our own ship is poked
::  directly, since a ship cannot ames itself.
::
++  send-op
  |=  [vendor=@p jon=json]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  our=@p  bind:m  get-our:io
  ?:  =(vendor our)
    ;<  *  bind:m  (poke-soft:io (rf 0 / %'inbox.sig') [[/ %json] jon])
    (pure:m &)
  (remote-poke-wait vendor [%& armillary-instance:arm %'inbox.sig'] jon)
::  +sang-json: a peeked grub as JSON, however it travelled
::
++  sang-json
  |=  s=sang:tarball
  ^-  (unit json)
  =/  a  (mole |.(!<(json (need-vase:tarball s))))
  ?^  a  a
  (mole |.(;;(json (sang-noun:tarball s))))
::  +peek-view: our account on the vendor, read from the one file the
::  vendor's usergroup lets this ship peek
::
++  peek-view
  |=  vendor=@p
  =/  m  (fiber:fiber:nexus ,(unit json))
  ^-  form:m
  ;<  our=@p  bind:m  get-our:io
  ?:  =(vendor our)
    ;<  jon=json  bind:m  (read-json (rf 0 (acct-dir our) %'view.json'))
    (pure:m (view-doc jon))
  ::  status.json is one round trip; an older vendor without status.json
  ::  returns a miss or veto at once. Do not fall back to view.json on a
  ::  timeout: trying a larger file after a timeout only doubles the stall.
  =/  dir=path  (weld armillary-instance:arm (acct-dir our))
  ;<  r1=[got=(unit view:nexus) timed-out=? aborted=?]  bind:m
    (peek-remote-for vendor [%& %& dir %'status.json'] ~s15)
  ;<  cur=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(`vendor cur)  (pure:m ~)
  ;<  vw=(unit view:nexus)  bind:m
    ?:  ?=([~ %file *] got.r1)  (pure:(fiber:fiber:nexus ,(unit view:nexus)) got.r1)
    ?:  |(timed-out.r1 aborted.r1)  (pure:(fiber:fiber:nexus ,(unit view:nexus)) ~)
    ;<  r2=[got=(unit view:nexus) timed-out=? aborted=?]  bind:(fiber:fiber:nexus ,(unit view:nexus))
      (peek-remote-for vendor [%& %& dir %'view.json'] ~s15)
    (pure:(fiber:fiber:nexus ,(unit view:nexus)) got.r2)
  ?.  ?=([~ %file *] vw)  (pure:m ~)
  =/  jon=(unit json)  (sang-json sang.u.vw)
  ?~  jon  (pure:m ~)
  (pure:m (view-doc u.jon))
::  +view-doc: a document that is really a view. An account the vendor
::  has not opened yet reads as an empty object, and storing that would
::  wipe what we already knew.
::
++  view-doc
  |=  jon=json
  ^-  (unit json)
  ?.  ?=([%o *] jon)  ~
  ?~  (de-view:arm jon)  ~
  `jon
::  +absorb-view: store the view, take any key waiting in it, and drop
::  the ops the view now accounts for
::
++  absorb-view
  |=  [vendor=@p jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  vtxt=@t  (scot %p vendor)
  ;<  ~  bind:m
    (poke-writer 0 (pairs:enjs:format ~[['op' s+'store-view'] ['vendor' s+vtxt] ['view' jon]]))
  =/  v=(unit view:arm)  (de-view:arm jon)
  ?~  v  (pure:m ~)
  ::  the lease travels in the view and is kept on its own, so the one
  ::  route a client reads does not have to dig through a whole account
  ;<  ~  bind:m
    (poke-writer 0 (pairs:enjs:format ~[['op' s+'store-lease'] ['vendor' s+vtxt] ['lease' lease.u.v]]))
  ;<  cj=json  bind:m  (read-json (rf 0 / %'client.json'))
  =/  ops=json  (gj:arm cj 'ops')
  =/  om=(map @t json)  ?:(?=([%o *] ops) p.ops ~)
  ;<  kj=json  bind:m  (read-json (rf 0 / %'keys.json'))
  =/  have=(set @t)  ?.(?=([%o *] kj) ~ ~(key by p.kj))
  ;<  ~  bind:m  (take-pending vendor keys-pending.u.v om have)
  ::  a checkout nonce the vendor now holds is an op that landed
  =/  done=(list @t)
    ?.  ?=([%o *] checkouts.u.v)  ~
    (skim ~(tap in ~(key by p.checkouts.u.v)) |=(n=@t (~(has by om) n)))
  ;<  ~  bind:m  (drop-ops done)
  ::  prod tick.sig for automated billing only when at least one rule is
  ::  enabled and unpaused, keeping idle ships completely quiet
  ;<  abj=json  bind:m  (read-json (rf 0 / %'auto-billing.json'))
  =/  abcfg=auto-billing-config:arm  (de-auto-billing-config-stored:arm abj)
  ?.  |(enabled.topup.abcfg enabled.replenish.abcfg)  (pure:m ~)
  ;<  absj=json  bind:m  (read-json (rf 0 / %'auto-billing-state.json'))
  =/  abst=auto-billing-state:arm  (de-auto-billing-state:arm absj)
  ?:  |(paused.abst !=('' pending-idem.abst))  (pure:m ~)
  (prod-tick-autobill 0)
::  +take-pending: a key the vendor minted for us. We store the secret,
::  tell the vendor we have it so it clears the view, and drop the op.
::
++  take-pending
  |=  [vendor=@p rows=(list [nonce=@t id=@t name=@t secret=@t]) om=(map @t json) have=(set @t)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  rows  (pure:m ~)
  ;<  cur=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(`vendor cur)  (pure:m ~)
  =/  r  i.rows
  ::  a key we already hold that the vendor still shows: our got-key
  ::  was lost, so it goes again, or the secret stays in the view
  ?:  (~(has in have) id.r)
    ;<  *  bind:m  (send-op vendor (en-inbox:arm [%got-key id.r]))
    ;<  cur2=(unit @p)  bind:m  (vendor-of 0)
    ?.  =(`vendor cur2)  (pure:m ~)
    ::  and its mint is done: an op left queued goes again two minutes
    ::  on, and mints a second key once the vendor has let this one go
    ;<  ~  bind:m
      ?.  (~(has by om) nonce.r)  (pure:(fiber:fiber:nexus ,~) ~)
      (poke-writer 0 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+nonce.r]]))
    (take-pending vendor t.rows om have)
  ?.  (~(has by om) nonce.r)  (take-pending vendor t.rows om have)
  ;<  now=@da  bind:m  get-time:io
  =/  k=held-key:arm  [id.r name.r secret.r now]
  ;<  ~  bind:m
    (poke-writer 0 (pairs:enjs:format ~[['op' s+'store-key'] ['vendor' s+(scot %p vendor)] ['key' (en-held:arm k)]]))
  ;<  *  bind:m  (send-op vendor (en-inbox:arm [%got-key id.r]))
  ;<  cur3=(unit @p)  bind:m  (vendor-of 0)
  ?.  =(`vendor cur3)  (pure:m ~)
  ;<  ~  bind:m
    (poke-writer 0 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+nonce.r]]))
  (take-pending vendor t.rows om have)
++  drop-ops
  |=  ns=(list @t)
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?~  ns  (pure:m ~)
  ;<  ~  bind:m
    (poke-writer 0 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+i.ns]]))
  (drop-ops t.ns)
::  ==  HTTP
::
::  +send-json, +send-err: every error is OpenAI's shape, so one client
::  error path covers the whole API
::
++  send-json
  |=  [eyre-id=@ta code=@ud jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  bod=octs  (as-octs:mimes:html (en:json:html jon))
  (send-simple:srv eyre-id [[code ['content-type' 'application/json'] ~] `bod])
++  send-err
  |=  [eyre-id=@ta code=@ud msg=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %^  send-json  eyre-id  code
  (pairs:enjs:format ~[['error' (pairs:enjs:format ~[['message' s+msg]])]])
::  +send-raw: an upstream body answered exactly as it came, with its
::  own status. The customer sees what the provider said.
::
++  send-raw
  |=  [eyre-id=@ta code=@ud body=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  bod=octs  (as-octs:mimes:html body)
  (send-simple:srv eyre-id [[code ['content-type' 'application/json'] ~] `bod])
::  +poke-writer: one op to our writer, soft (a refusal is noted there)
::
++  poke-writer
  |=  [up=@ud op=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  *  bind:m  (poke-soft:io (rf up / %'main.sig') [[/ %json] op])
  (pure:m ~)
::  +fetch-in: what ends a wait on a provider
::
+$  fetch-in
  $%  [%veto ~]
      [%none ~]
      [%resp resp=client-response:iris]
  ==
::  +take-fetch: the provider's answer, the deadline, or a vetoed road
::
++  take-fetch
  |=  wir=wire
  =/  m  (fiber:fiber:nexus ,fetch-in)
  ^-  form:m
  |=  input:fiber:nexus
  :+  ~  q.state
  ?+  in  [%skip ~]
      ~  [%wait ~]
      [~ %veto *]  [%done [%veto ~]]
      [~ %poke * *]
    ?:  =([/ %timer-wake] p.sage.u.in)
      ?.(=(wir !<(path q.sage.u.in)) [%skip ~] [%done [%none ~]])
    ?.  =([/ %http-response] p.sage.u.in)  [%skip ~]
    =/  resp=client-response:iris  !<(client-response:iris q.sage.u.in)
    ?:(?=(%cancel -.resp) [%done [%none ~]] [%done [%resp resp]])
  ==
::  +fetch: one HTTP request with a two minute deadline. A request that
::  never answers, a cancelled one and a vetoed iris road are all
::  status 0, so the caller has one branch for "no answer".
::
::    The timer wire carries a nonce, so two request fibers in flight
::    never take each other's wake.
::
++  fetch  |=(=request:http (fetch-for request ~m2))
::  +fetch-for: +fetch with its own deadline
::
++  fetch-for
  |=  [=request:http span=@dr]
  =/  m  (fiber:fiber:nexus ,[status=@ud body=@t])
  ^-  form:m
  ;<  wir=wire  bind:m  (nonce:io /fetch)
  ;<  ~  bind:m  (send-request:io request)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m  (set-timer:io wir (add now span))
  ;<  got=fetch-in  bind:m  (take-fetch wir)
  ;<  ~  bind:m  (cancel-timer:io wir)
  ?:  ?=(%veto -.got)  (pure:m [0 'the iris road is refused'])
  ?:  ?=(%none -.got)  (pure:m [0 ''])
  =/  r=client-response:iris  resp.got
  ?.  ?=(%finished -.r)  (pure:m [0 ''])
  =/  body=@t  ?~(full-file.r '' q.data.u.full-file.r)
  (pure:m [status-code.response-header.r body])
::  +post-json: a JSON POST to a provider with its bearer key, waiting
::  .span for the answer
::
++  post-json
  |=  [url=@t api-key=@t body=json span=@dr]
  =/  m  (fiber:fiber:nexus ,[status=@ud body=@t])
  ^-  form:m
  =/  heads=(list [@t @t])
    :~  ['content-type' 'application/json']
        ['authorization' (rap 3 'Bearer ' api-key ~)]
    ==
  (fetch-for [%'POST' url heads `(as-octs:mimes:html (en:json:html body))] span)
::  +post-form: a multipart POST to a provider with its bearer key
::
++  post-form
  |=  [url=@t api-key=@t type=@t body=octs span=@dr]
  =/  m  (fiber:fiber:nexus ,[status=@ud body=@t])
  ^-  form:m
  =/  heads=(list [@t @t])
    :~  ['content-type' type]
        ['authorization' (rap 3 'Bearer ' api-key ~)]
    ==
  (fetch-for [%'POST' url heads `body] span)
::  +get-json: a JSON GET from a provider with its bearer key
::
++  get-json
  |=  [url=@t api-key=@t]
  =/  m  (fiber:fiber:nexus ,[status=@ud body=@t])
  ^-  form:m
  =/  heads=(list [@t @t])  ~[['authorization' (rap 3 'Bearer ' api-key ~)]]
  (fetch [%'GET' url heads ~])
::  +join-url: a provider base url and a route, with exactly one slash
::
++  join-url
  |=  [base=@t leaf=@t]
  ^-  @t
  =/  b=tape  (trip base)
  =/  trimmed=tape  ?:(&(?=(^ b) =('/' (rear `tape`b))) (snip `tape`b) b)
  =/  out=tape  (weld trimmed (trip leaf))
  (crip out)
::  ==  who is asking
::
::  an actor: the owner through the cookie, or a customer's key with
::  the ship that holds it
::
+$  actor  [owner=? ship=@p key=(unit @t)]
::  +identify: the owner cookie, else a valid bearer token, else ~. A
::  key's last use is stamped through the writer at most hourly.
::
++  identify
  |=  [req=inbound-request:eyre src=@p our=@p]
  =/  m  (fiber:fiber:nexus ,(unit actor))
  ^-  form:m
  ?:  &(authenticated.req =(src our))  (pure:m `[& our ~])
  =/  au=(unit @t)  (get-header:http 'authorization' header-list.request.req)
  ::  Brave's own header carries the same key, so an app pointed at the
  ::  search proxy sends its armillary key where it sent Brave's
  =?  au  ?=(~ au)
    %+  bind  (get-header:http 'x-subscription-token' header-list.request.req)
    |=(t=@t (rap 3 'Bearer ' t ~))
  ?~  au  (pure:m ~)
  =/  tok=(unit [id=@t secret=@t])  (parse-bearer:arm u.au)
  ?~  tok  (pure:m ~)
  ;<  ix=json  bind:m  (read-json (rf 1 / %'key-index.json'))
  =/  who=(unit @p)  (slaw %p (gs:arm ix id.u.tok))
  ?~  who  (pure:m ~)
  ;<  keys=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'keys.json'))
  =/  k=(unit key:arm)  (de-key:arm (gj:arm keys id.u.tok))
  ?~  k  (pure:m ~)
  ?.  (key-ok:arm u.k secret.u.tok)  (pure:m ~)
  ;<  aj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (pure:m ~)
  ?:  closed.u.a  (pure:m ~)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m
    ?:  &(?=(^ used.u.k) (lth now (add u.used.u.k ~h1)))
      (pure:(fiber:fiber:nexus ,~) ~)
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'touch-key']
        ['ship' s+(scot %p u.who)]
        ['id' s+id.u.k]
    ==
  (pure:m `[| u.who `id.u.k])
::  ==  the request fiber
::
++  handle-request
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  [src=@p req=inbound-request:eyre]  bind:m
    (get-state-as:io ,[src=@p inbound-request:eyre])
  ;<  our=@p  bind:m  get-our:io
  =/  parsed  (parse-url:http-utils url.request.req)
  ::  drop /apps/armillary; a trailing slash parses as a trailing empty knot
  =/  suffix0=path  (slag 2 site.parsed)
  =/  suffix=path
    ?:  &(?=(^ suffix0) =('' (rear `path`suffix0)))  (snip `path`suffix0)
    suffix0
  =/  meth=@t  method.request.req
  =/  size=@ud  ?~(body.request.req 0 p.u.body.request.req)
  ::  a transcription carries its audio in base64, so its cap is higher
  =/  audio=?  &(=('POST' meth) ?=([%v1 %audio %transcriptions ~] suffix))
  ?:  (gth size ?:(audio max-audio:arm max-body:arm))
    (send-err eyre-id 413 ?:(audio 'body: over 16 MB' 'body: over 4 MB'))
  ::  a body is read as JSON, so a request carrying one says it is JSON
  =/  ctype=@t
    =/  raw=tape
      (cass (trip (fall (get-header:http 'content-type' header-list.request.req) '')))
    (crip raw)
  ?:  ?&  |(=('POST' meth) =('PUT' meth))
          ?=(^ body.request.req)
          !=(0 p.u.body.request.req)
          !=('application/json' (end [3 16] ctype))
      ==
    (send-err eyre-id 415 'content-type: application/json required')
  =/  jon=json
    (fall (de:json:html ?~(body.request.req '' q.u.body.request.req)) ~)
  =/  s2=@ta  ?:(?=([@ @ @ *] suffix) i.t.t.suffix %$)
  =/  s4=@ta  ?:(?=([@ @ @ @ @ *] suffix) i.t.t.t.t.suffix %$)
  =/  args=quay:eyre  args.parsed
  ::  the two public routes, ahead of the cookie: a customer who is
  ::  paying is a browser with no login on this ship
  ?:  &(=('GET' meth) ?=([%pay %stub ~] suffix))   (serve-pay-page eyre-id args)
  ?:  &(=('POST' meth) ?=([%pay %stub ~] suffix))  (serve-pay-stub eyre-id args jon)
  ?:  &(=('GET' meth) ?=([%pay %return ~] suffix))  (serve-pay-return eyre-id args)
  ::  the webhook reads the raw bytes, not the parsed body: the
  ::  signature is over exactly what Stripe sent
  ?:  &(=('POST' meth) ?=([%hooks %stripe ~] suffix))
    %^  serve-stripe-hook  eyre-id  header-list.request.req
    ?~(body.request.req '' q.u.body.request.req)
  ?:  &(=('POST' meth) ?=([%hooks %btcpay ~] suffix))
    %^  serve-btcpay-hook  eyre-id  header-list.request.req
    ?~(body.request.req '' q.u.body.request.req)
  ;<  who=(unit actor)  bind:m  (identify req src our)
  ?~  who  (send-err eyre-id 403 'forbidden')
  =/  act=actor  u.who
  ::  +own: a route the owner alone may take
  =/  own  |=(f=form:m ^-(form:m ?:(owner.act f (send-err eyre-id 403 'owner only'))))
  ?:  &(=('GET' meth) ?=(~ suffix))                      (own (serve-file eyre-id %'armillary.html'))
  ?:  &(=('GET' meth) ?=([%'armillary.css' ~] suffix))   (own (serve-file eyre-id %'armillary.css'))
  ?:  &(=('GET' meth) ?=([%'armillary.js' ~] suffix))    (own (serve-file eyre-id %'armillary.js'))
  ?:  &(=('GET' meth) ?=([%'widget.js' ~] suffix))       (own (serve-file eyre-id %'widget.js'))
  ?:  &(=('GET' meth) ?=([%'icon.svg' ~] suffix))        (own (serve-file eyre-id %'icon.svg'))
  ::  the inference API
  ?:  &(=('GET' meth) ?=([%v1 %models ~] suffix))        (serve-models eyre-id act)
  ?:  &(=('POST' meth) ?=([%v1 %chat %completions ~] suffix))
    (serve-proxy eyre-id act jon size %chat)
  ?:  &(=('POST' meth) ?=([%v1 %embeddings ~] suffix))
    (serve-proxy eyre-id act jon size %embeddings)
  ?:  audio  (serve-proxy eyre-id act jon size %transcription)
  ?:  &(=('POST' meth) ?=([%alpha %decisions ~] suffix))
    (serve-decisions eyre-id act jon)
  ::  Brave search on the vendor's key
  ?:  &(=('GET' meth) ?=([%brave *] suffix))
    (serve-brave eyre-id act (turn t.suffix |=(a=@ta `@t`a)) args)
  ::  the owner's routes
  ?:  &(=('GET' meth) ?=([%api %settings ~] suffix))     (own (serve-settings eyre-id))
  ?:  &(=('PUT' meth) ?=([%api %settings ~] suffix))     (own (serve-set-settings eyre-id jon))
  ?:  &(=('GET' meth) ?=([%api %providers ~] suffix))    (own (serve-providers eyre-id))
  ?:  &(=('GET' meth) ?=([%api %reins ~] suffix))        (own (serve-reins eyre-id))
  ?:  &(=('POST' meth) ?=([%api %providers ~] suffix))   (own (serve-add-provider eyre-id jon))
  ?:  &(=('PUT' meth) ?=([%api %providers @ ~] suffix))  (own (serve-put-provider eyre-id s2 jon))
  ?:  &(=('DELETE' meth) ?=([%api %providers @ ~] suffix))
    (own (serve-drop-provider eyre-id s2))
  ?:  &(=('POST' meth) ?=([%api %providers @ %test ~] suffix))
    (own (serve-test-provider eyre-id s2 jon))
  ?:  &(=('POST' meth) ?=([%api %providers @ %import ~] suffix))
    (own (serve-import eyre-id s2))
  ?:  &(=('GET' meth) ?=([%api %catalog ~] suffix))      (own (serve-catalog eyre-id args))
  ?:  &(=('PUT' meth) ?=([%api %catalog ~] suffix))      (own (serve-set-catalog eyre-id jon))
  ?:  &(=('GET' meth) ?=([%api %suggested ~] suffix))    (own (serve-suggested eyre-id))
  ?:  &(=('GET' meth) ?=([%api %brave ~] suffix))        (own (serve-brave-settings eyre-id))
  ?:  &(=('PUT' meth) ?=([%api %brave ~] suffix))
    %-  own
    ?.  (wholes:arm jon ~['cost'])  (send-err eyre-id 400 'cost: whole microdollars')
    ;<  ~  bind:m  (poke-writer 1 (pairs:enjs:format ~[['op' s+'set-brave'] ['doc' jon]]))
    ;<  ~  bind:m  prod-tick-views
    (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&]]))
  ?:  &(=('PUT' meth) ?=([%api %suggested ~] suffix))    (own (serve-set-suggested eyre-id jon))
  ::  the plans. GET serves both halves: our own list on a vendor, the
  ::  vendor's list on a customer ship, since nothing on a plan is secret
  ?:  &(=('GET' meth) ?=([%api %plans ~] suffix))        (own (serve-plans eyre-id args))
  ?:  &(=('POST' meth) ?=([%api %plans ~] suffix))       (own (serve-add-plan eyre-id jon))
  ?:  &(=('PUT' meth) ?=([%api %plans @ ~] suffix))      (own (serve-put-plan eyre-id s2 jon))
  ?:  &(=('DELETE' meth) ?=([%api %plans @ ~] suffix))   (own (serve-drop-plan eyre-id s2))
  ?:  &(=('POST' meth) ?=([%api %plans @ %stripe ~] suffix))
    (own (serve-plan-stripe eyre-id s2))
  ?:  &(=('GET' meth) ?=([%api %accounts ~] suffix))     (own (serve-accounts eyre-id args))
  ?:  &(=('GET' meth) ?=([%api %accounts @ ~] suffix))   (own (serve-account eyre-id s2))
  ?:  &(=('DELETE' meth) ?=([%api %accounts @ ~] suffix))
    (own (serve-drop-account eyre-id s2))
  ?:  &(=('GET' meth) ?=([%api %'refunds-due' ~] suffix))
    (own (serve-refunds-due eyre-id))
  ?:  &(=('POST' meth) ?=([%api %'refunds-due' %done ~] suffix))
    (own (serve-refund-done eyre-id jon))
  ?:  &(=('POST' meth) ?=([%api %accounts @ %keys ~] suffix))
    (own (serve-mint eyre-id s2 jon))
  ?:  &(=('DELETE' meth) ?=([%api %accounts @ %keys @ ~] suffix))
    (own (serve-revoke eyre-id s2 s4))
  ?:  &(=('POST' meth) ?=([%api %accounts @ %credit ~] suffix))
    (own (serve-credit eyre-id s2 jon))
  ?:  &(=('POST' meth) ?=([%api %accounts @ %refund ~] suffix))
    (own (serve-refund eyre-id s2 jon))
  ?:  &(=('POST' meth) ?=([%api %accounts @ %close ~] suffix))
    (own (serve-close eyre-id s2))
  ?:  &(=('GET' meth) ?=([%api %accounts @ %lease %live ~] suffix))
    (own (serve-lease-live eyre-id s2))
  ?:  &(=('POST' meth) ?=([%api %accounts @ %reconcile ~] suffix))
    (own (serve-reconcile eyre-id s2))
  ?:  &(=('DELETE' meth) ?=([%api %accounts @ %lease ~] suffix))
    (own (serve-owner-drop-lease eyre-id s2))
  ?:  &(=('POST' meth) ?=([%api %accounts @ %'clear-subscription' ~] suffix))
    (own (serve-clear-subscription eyre-id s2))
  ?:  &(=('POST' meth) ?=([%api %accounts @ %'set-subscription' ~] suffix))
    (own (serve-set-subscription eyre-id s2 jon))
  ?:  &(=('GET' meth) ?=([%api %log ~] suffix))          (own (serve-log eyre-id))
  ?:  &(=('POST' meth) ?=([%api %tick ~] suffix))        (own (serve-tick eyre-id))
  ?:  &(=('GET' meth) ?=([%api %report ~] suffix))       (own (serve-report eyre-id args))
  ?:  &(=('GET' meth) ?=([%api %data ~] suffix))         (own (serve-data eyre-id args))
  ::  the customer's routes, what Talon calls on its own ship
  ?:  &(=('GET' meth) ?=([%api %account ~] suffix))      (own (serve-my-account eyre-id args))
  ?:  &(=('GET' meth) ?=([%api %balance ~] suffix))      (own (serve-balance eyre-id args |))
  ?:  &(=('POST' meth) ?=([%api %balance %refresh ~] suffix))
    (own (serve-balance eyre-id args &))
  ?:  &(=('GET' meth) ?=([%api %usage ~] suffix))        (own (serve-usage eyre-id args))
  ?:  &(=('POST' meth) ?=([%api %topup ~] suffix))       (own (serve-topup eyre-id jon))
  ?:  &(=('GET' meth) ?=([%api %'host-billing' ~] suffix))
    (own (serve-host-billing eyre-id))
  ?:  &(=('PUT' meth) ?=([%api %'host-billing' ~] suffix))
    (own (serve-set-host-billing eyre-id jon))
  ?:  &(=('DELETE' meth) ?=([%api %'host-billing' ~] suffix))
    (own (serve-drop-host-billing eyre-id))
  ?:  &(=('GET' meth) ?=([%api %'auto-billing' ~] suffix))
    (own (serve-auto-billing eyre-id))
  ?:  &(=('PUT' meth) ?=([%api %'auto-billing' ~] suffix))
    (own (serve-set-auto-billing eyre-id jon))
  ?:  &(=('POST' meth) ?=([%api %'auto-billing' %pause ~] suffix))
    (own (serve-pause-auto-billing eyre-id jon))
  ?:  &(=('POST' meth) ?=([%api %'auto-billing' %resume ~] suffix))
    (own (serve-resume-auto-billing eyre-id))
  ?:  &(=('POST' meth) ?=([%api %'auto-billing' %run ~] suffix))
    (own (serve-run-auto-billing eyre-id jon))
  ?:  &(=('PUT' meth) ?=([%api %vendor ~] suffix))       (own (serve-set-vendor eyre-id jon))
  ?:  &(=('GET' meth) ?=([%api %keys ~] suffix))         (own (serve-my-keys eyre-id))
  ?:  &(=('POST' meth) ?=([%api %keys ~] suffix))        (own (serve-my-mint eyre-id jon))
  ?:  &(=('DELETE' meth) ?=([%api %keys @ ~] suffix))    (own (serve-my-revoke eyre-id s2))
  ?:  &(=('POST' meth) ?=([%api %checkout ~] suffix))    (own (serve-my-checkout eyre-id jon))
  ?:  &(=('GET' meth) ?=([%api %checkout @ ~] suffix))   (own (serve-checkout-phase eyre-id s2 args))
  ?:  &(=('POST' meth) ?=([%api %checkout @ %cancel ~] suffix))
    (own (serve-my-cancel-checkout eyre-id s2 jon))
  ?:  &(=('GET' meth) ?=([%api %inference ~] suffix))    (own (serve-inference eyre-id))
  ?:  &(=('POST' meth) ?=([%api %lease ~] suffix))       (own (serve-take-lease eyre-id))
  ?:  &(=('DELETE' meth) ?=([%api %lease ~] suffix))     (own (serve-give-lease eyre-id))
  ?:  &(=('POST' meth) ?=([%api %'cancel-subscription' ~] suffix))
    (own (serve-my-cancel eyre-id))
  ?:  &(=('POST' meth) ?=([%api %'delete-account' ~] suffix))
    (own (serve-delete-account eyre-id))
  (send-err eyre-id 404 'no such route')
::  +ship-of: a ship named in a route. The segment carries its ~.
::
++  ship-of
  |=  seg=@ta
  ^-  (unit @p)
  =/  t=tape  (trip seg)
  ?~  t  ~
  =/  full=@t  ?:(=('~' i.t) seg (cat 3 '~' seg))
  (slaw %p full)
::  ==  settings
::
++  serve-settings
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / %'settings.json'))
  (send-json eyre-id 200 (mask-doc:arm doc))
::  +serve-set-settings: the whole document, replaced. The raw body goes
::  to the writer rather than the decoded row, so the difference between
::  a blank secret (keep) and a null one (clear) survives the trip.
::
++  serve-set-settings
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-settings:arm jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  cur=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  kept=settings:arm  (kept-secrets p.got jon cur)
  ?.  =('' (live-gap kept))  (send-err eyre-id 400 (live-gap kept))
  =/  op=json
    (pairs:enjs:format ~[['op' s+'set-settings'] ['settings' jon]])
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (mask-doc:arm (en-settings:arm kept)))
::  +settings-of: the settings as a row. A document that will not decode
::  reads as the starter, so a request never crashes on it.
::
++  settings-of
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,settings:arm)
  ^-  form:m
  ;<  jon=json  bind:m  (read-json (rf up / %'settings.json'))
  =/  got  (de-settings:arm jon)
  ?:  ?=(%| -.got)
    (pure:m [130 5.000.000 '' %stub | '' '' stripe-base:arm '' '' '' '' '' '' 1.440 60 | |])
  (pure:m p.got)
::  +two-xx: did the upstream say yes
::
++  two-xx  |=(s=@ud ^-(? &((gte s 200) (lth s 300))))
::  +stripe-why: what Stripe said went wrong, as a line a customer may
::  read. Stripe never echoes a key back, and nothing here adds one.
::
++  stripe-why
  |=  [status=@ud body=@t]
  ^-  @t
  ?:  =(0 status)  'stripe did not answer in time'
  =/  code=tape  (a-co:co status)
  =/  msg=@t  (read-error:arm body)
  =/  said=@t  ?:(=('' msg) 'no message' msg)
  (rap 3 'stripe answered ' (crip code) ': ' said ~)
::  +btcpay-why: what BTCPay said went wrong. A Greenfield error is
::  JSON with a message; anything else is left off rather than echoed,
::  since an HTML error page is no use to a customer and the api key
::  is never in either.
::
++  btcpay-why
  |=  [status=@ud body=@t]
  ^-  @t
  ?:  =(0 status)  'btcpay did not answer in time'
  =/  code=tape  (a-co:co status)
  =/  msg=@t  (read-error:arm body)
  ?:  =('' msg)  (rap 3 'btcpay answered ' (crip code) ~)
  (rap 3 'btcpay answered ' (crip code) ': ' msg ~)
::  ==  providers
::
++  serve-providers
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  =/  rows=(list json)
    (turn (sort ~(tap by pm) |=([a=[k=@t *] b=[k=@t *]] (aor k.a k.b))) tail-masked)
  (send-json eyre-id 200 a+rows)
++  tail-masked
  |=  [k=@t p=provider:arm]
  ^-  json
  (en-provider-masked:arm p)
::  +serve-add-provider: a new row. An id already held is 409, so the
::  page never silently overwrites a connection.
::
++  serve-add-provider
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-provider:arm jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  ?:  (~(has by pm) id.p.got)  (send-err eyre-id 409 'id: already a provider')
  ?:  (gte ~(wyt by pm) max-providers:arm)
    (send-err eyre-id 409 'providers: over 200')
  ;<  ~  bind:m  (poke-provider jon)
  (send-json eyre-id 200 (en-provider-masked:arm p.got))
::  +serve-put-provider: an edit. A blank secret keeps the stored one,
::  which the writer resolves; an unknown id is 409.
::
++  serve-put-provider
  |=  [eyre-id=@ta id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  ?=([%o *] jon)  (send-err eyre-id 400 'a JSON object is required')
  =/  with-id=json  [%o (~(put by p.jon) 'id' s+`@t`id)]
  =/  got  (de-provider:arm with-id)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  =/  was=(unit provider:arm)  (~(get by pm) `@t`id)
  ?~  was  (send-err eyre-id 409 'id: no such provider')
  ;<  s=settings:arm  bind:m  (settings-of 1)
  =/  drop-or=?  &(?=(%openrouter kind.u.was) !?=(%openrouter kind.p.got))
  ?:  &(drop-or =(`@t`id lease-provider.s))
    (send-err eyre-id 409 'kind: clear Lease provider under Payments and drop its leases before changing this provider\'s kind')
  ;<  leased=?  bind:m
    ?.  drop-or  (pure:(fiber:fiber:nexus ,?) |)
    (provider-has-leases 1 `@t`id lease-provider.s)
  ?:  leased
    (send-err eyre-id 409 'kind: drop existing leases on this provider before changing its kind')
  ;<  ~  bind:m  (poke-provider with-id)
  (send-json eyre-id 200 (en-provider-masked:arm p.got))
++  poke-provider
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (poke-writer 1 (pairs:enjs:format ~[['op' s+'set-provider'] ['provider' jon]]))
++  serve-drop-provider
  |=  [eyre-id=@ta id=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  ?.  (~(has by pm) `@t`id)  (send-err eyre-id 404 'no such provider')
  =/  op=json  (pairs:enjs:format ~[['op' s+'drop-provider'] ['id' s+`@t`id]])
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (pairs:enjs:format ~[['id' s+`@t`id] ['ok' b+&]]))
::  +decision-tier-model: the decision tier model when it is a
::  decisions-API model rather than a chat row in the catalog, else ''
::
++  decision-tier-model
  |=  cat=(list model-row:arm)
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ;<  sug=json  bind:m  (read-json (rf 1 / %'suggested.json'))
  =/  dm=@t  (gs:arm (gj:arm sug 'tiers') 'decision')
  ?:  =('' dm)  (pure:m '')
  ?^  (find-model:arm cat dm)  (pure:m '')
  (pure:m dm)
::  +probe-decisions: one tiny noul question to a decisions endpoint
::
++  probe-decisions
  |=  [p=provider:arm model=@t]
  =/  m  (fiber:fiber:nexus ,[status=@ud body=@t text=(unit @t) priced=?])
  ^-  form:m
  ;<  res=[status=@ud body=@t]  bind:m
    (post-json (decisions-url:arm base-url.p) api-key.p (decision-test-body:arm model) ~m2)
  =/  txt=(unit @t)
    ?.  (two-xx status.res)  ~
    (decision-test-text:arm (fall (de:json:html body.res) ~))
  =/  priced=?  &((two-xx status.res) ?=(^ (read-cost:aopen body.res)))
  (pure:m [status.res body.res txt priced])
::  +serve-test-decisions: test a %decisions provider directly through
::  its decisions route
::
++  serve-test-decisions
  |=  [eyre-id=@ta p=provider:arm jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  ;<  dm=@t  bind:m  (decision-tier-model cat)
  =/  asked=@t  (gs:arm jon 'model')
  =/  model=@t
    ?.  =('' asked)  asked
    ?.  =('' model.p)  model.p
    dm
  ?:  =('' model)
    (send-err eyre-id 400 'model: set a model on this provider or in the decision tier under Catalog to test a call')
  ;<  res=[status=@ud body=@t text=(unit @t) priced=?]  bind:m  (probe-decisions p model)
  ?:  =(0 status.res)
    %^  send-json  eyre-id  200
    (pairs:enjs:format ~[['status' (numb:enjs:format 0)] ['model' s+model] ['text' s+'no answer within two minutes']])
  ?.  (two-xx status.res)
    %^  send-json  eyre-id  200
    (pairs:enjs:format ~[['status' (numb:enjs:format status.res)] ['model' s+model] ['text' s+(read-error:arm body.res)]])
  ?~  text.res
    %^  send-json  eyre-id  200
    (pairs:enjs:format ~[['status' (numb:enjs:format 502)] ['model' s+model] ['text' s+'endpoint answered without decisions answers']])
  =/  msg=@t
    ?:  priced.res  u.text.res
    (rap 3 u.text.res '; no cost reported (own_free only)' ~)
  %^  send-json  eyre-id  200
  (pairs:enjs:format ~[['status' (numb:enjs:format status.res)] ['model' s+model] ['text' s+msg]])
::  +serve-test-provider: one tiny chat completion, so the owner sees
::  whether the key and the base url work before a customer does
::
++  serve-test-provider
  |=  [eyre-id=@ta id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  =/  p=(unit provider:arm)  (~(get by pm) `@t`id)
  ?~  p  (send-err eyre-id 404 'no such provider')
  ?:  ?=(%reins kind.u.p)  (serve-test-reins eyre-id u.p jon)
  ?:  ?=(%decisions kind.u.p)  (serve-test-decisions eyre-id u.p jon)
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  =/  mine=(list model-row:arm)
    (skim cat |=(r=model-row:arm &(enabled.r =(provider.r `@t`id))))
  =/  model=@t  ?~(mine (gs:arm jon 'model') upstream.i.mine)
  ::  a provider just added has no row switched on: it is tested by
  ::  listing its models, which needs no model named. An openrouter
  ::  provider pointed at a decisions-only endpoint answers 404 on
  ::  /models, so when a decisions-API tier model is configured we
  ::  probe the decisions route before calling it broken.
  ?:  =('' model)
    ;<  lres=[status=@ud body=@t]  bind:m  (get-json (join-url base-url.u.p '/models') api-key.u.p)
    ?:  &(?=(%openrouter kind.u.p) =(404 status.lres))
      ;<  dm=@t  bind:m  (decision-tier-model cat)
      ?:  =('' dm)
        %^  send-json  eyre-id  200
        (pairs:enjs:format ~[['status' (numb:enjs:format 404)] ['model' s+''] ['text' s+(read-error:arm body.lres)]])
      ;<  dres=[status=@ud body=@t text=(unit @t) priced=?]  bind:m  (probe-decisions u.p dm)
      ?:  &((two-xx status.dres) ?=(^ text.dres))
        =/  cost-note=@t  ?:(priced.dres '' '; no cost reported (own_free only)')
        %^  send-json  eyre-id  200
        %-  pairs:enjs:format
        :~  ['status' (numb:enjs:format status.dres)]
            ['model' s+dm]
            ['text' s+(rap 3 u.text.dres cost-note '; no /models list (ok for decisions-only; add /v1 if this serves chat)' ~)]
        ==
      ?:  (two-xx status.dres)
        %^  send-json  eyre-id  200
        (pairs:enjs:format ~[['status' (numb:enjs:format 502)] ['model' s+dm] ['text' s+'endpoint answered without decisions answers']])
      ?:  &(!=(0 status.dres) !=(404 status.dres))
        %^  send-json  eyre-id  200
        (pairs:enjs:format ~[['status' (numb:enjs:format status.dres)] ['model' s+dm] ['text' s+(read-error:arm body.dres)]])
      %^  send-json  eyre-id  200
      (pairs:enjs:format ~[['status' (numb:enjs:format 404)] ['model' s+''] ['text' s+(read-error:arm body.lres)]])
    =/  listed=@ud  (lent (ga:arm (fall (de:json:html body.lres) ~) 'data'))
    %^  send-json  eyre-id  200
    %-  pairs:enjs:format
    :~  ['status' (numb:enjs:format status.lres)]
        ['model' s+'']
        :-  'text'
        :-  %s
        ?.  (two-xx status.lres)
          ?:(=(0 status.lres) 'no answer within two minutes' (read-error:arm body.lres))
        (rap 3 'lists ' (crip (a-co:co listed)) ' models; import them, then switch one on to test a call' ~)
    ==
  =/  body=json
    %-  pairs:enjs:format
    :~  ['model' s+model]
        :-  'messages'
        :-  %a
        :~  (pairs:enjs:format ~[['role' s+'user'] ['content' s+'Say ok.']])
        ==
        ['max_tokens' (numb:enjs:format 5)]
    ==
  ;<  res=[status=@ud body=@t]  bind:m
    (post-json (join-url base-url.u.p '/chat/completions') api-key.u.p body ~m2)
  =/  answer=json  (fall (de:json:html body.res) ~)
  =/  choices=(list json)  (ga:arm answer 'choices')
  =/  text=@t
    ?^  choices  (gs:arm (gj:arm i.choices 'message') 'content')
    ?:  =(0 status.res)  'no answer within two minutes'
    (read-error:arm body.res)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['status' (numb:enjs:format status.res)]
      ['model' s+(gs:arm answer 'model')]
      ['text' s+text]
  ==
::  +serve-import: the provider's models listing folded into the
::  catalog. Every fresh row lands disabled, so nothing is sold until
::  the owner says so.
::
++  serve-import
  |=  [eyre-id=@ta id=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  =/  p=(unit provider:arm)  (~(get by pm) `@t`id)
  ?~  p  (send-err eyre-id 404 'no such provider')
  ?:  ?=(%reins kind.u.p)  (serve-import-reins eyre-id u.p)
  ?:  ?=(%decisions kind.u.p)
    %^  send-json  eyre-id  200
    %-  pairs:enjs:format
    :~  ['added' (numb:enjs:format 0)]
        ['zdr' (numb:enjs:format 0)]
        ['transcription' (numb:enjs:format 0)]
        ['note' s+'decisions providers have no model list']
    ==
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  =/  pct=@ud  ?:(=(0 (gn:arm sj 'markup_pct')) 130 (gn:arm sj 'markup_pct'))
  ;<  res=[status=@ud body=@t]  bind:m
    (get-json (join-url base-url.u.p '/models') api-key.u.p)
  ?:  =(0 status.res)  (send-err eyre-id 504 'no answer from the provider within two minutes')
  ?:  &(?=(%openrouter kind.u.p) =(404 status.res))
    ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
    ;<  dm=@t  bind:m  (decision-tier-model cat)
    ?:  =('' dm)
      (send-err eyre-id 502 'the provider answered 404')
    ;<  dres=[status=@ud body=@t text=(unit @t) priced=?]  bind:m  (probe-decisions u.p dm)
    ?.  &((two-xx status.dres) ?=(^ text.dres))
      (send-err eyre-id 502 'the provider answered 404')
    %^  send-json  eyre-id  200
    %-  pairs:enjs:format
    :~  ['added' (numb:enjs:format 0)]
        ['zdr' (numb:enjs:format 0)]
        ['transcription' (numb:enjs:format 0)]
        ['note' s+'no /models list (ok for decisions-only; add /v1 if this serves chat)']
    ==
  ?.  &((gte status.res 200) (lth status.res 300))
    (send-err eyre-id 502 (cat 3 'the provider answered ' (crip (a-co:co status.res))))
  =/  listing=json  (fall (de:json:html body.res) ~)
  =/  fresh=(list model-row:arm)  (import-rows:arm `@t`id pct listing)
  ::  OpenRouter's default listing leaves its speech to text models out;
  ::  they come from a second one and are tagged transcription. No
  ::  answer adds none.
  ;<  sres=[status=@ud body=@t]  bind:m
    ?.  ?=(%openrouter kind.u.p)  (pure:(fiber:fiber:nexus ,[status=@ud body=@t]) [0 ''])
    (get-json (join-url base-url.u.p '/models?output_modalities=transcription') api-key.u.p)
  =/  spoken=(list model-row:arm)
    ?.  &((gte status.sres 200) (lth status.sres 300))  ~
    (import-rows:arm `@t`id pct (fall (de:json:html body.sres) ~))
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  =/  merged=(list model-row:arm)  (merge-import:arm cat (weld fresh spoken))
  =.  merged
    (with-transcription:arm merged `@t`id (sy (turn spoken |=(r=model-row:arm upstream.r))))
  ::  any other provider says nothing, so a model named for speech to
  ::  text is tagged by its name
  =.  merged  (with-transcription:arm merged `@t`id (speech-named:arm merged))
  =/  added=@ud  (sub (lent merged) (lent cat))
  ::  OpenRouter says which models have an endpoint that keeps nothing;
  ::  its rows are tagged zdr by that list. No answer leaves the tags.
  ;<  zres=[status=@ud body=@t]  bind:m
    ?.  ?=(%openrouter kind.u.p)  (pure:(fiber:fiber:nexus ,[status=@ud body=@t]) [0 ''])
    (get-json (join-url base-url.u.p '/endpoints/zdr') api-key.u.p)
  =/  zdr=(set @t)  (zdr-ids:arm (fall (de:json:html body.zres) ~))
  =?  merged  &((gte status.zres 200) (lth status.zres 300) !=(~ zdr))
    (with-zdr:arm merged `@t`id zdr)
  =/  op=json
    (pairs:enjs:format ~[['op' s+'set-catalog'] ['catalog' (en-catalog:arm merged)]])
  ;<  ~  bind:m  (poke-writer 1 op)
  ::  the counts are this provider's rows; zdr is only ever OpenRouter's
  =/  own=(list model-row:arm)  (skim merged |=(r=model-row:arm =(provider.r `@t`id)))
  =/  tagged=@ud  (lent (skim own |=(r=model-row:arm (lien tags.r |=(t=@t =('zdr' t))))))
  =/  speech=@ud  (lent (skim own is-transcription:arm))
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['added' (numb:enjs:format added)]
      ['zdr' (numb:enjs:format tagged)]
      ['transcription' (numb:enjs:format speech)]
  ==
::  ==  the catalog
::
::  +serve-catalog: our own catalog when this ship is nobody's customer
::  or its own, which is the owner's editable rows; the vendor's public
::  catalog, read live and never cached, when the vendor is elsewhere
::
++  serve-catalog
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  own=?  =('1' (fall (get-key:kv:html-utils 'own' args) ''))
  ;<  our=@p  bind:m  get-our:io
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?:  ?|  own  ?=(~ vendor)  =(u.vendor our)  ==
    ;<  jon=json  bind:m  (read-json (rf 1 / %'catalog.json'))
    (send-json eyre-id 200 jon)
  ;<  got=(unit json)  bind:m  (vendor-catalog 1)
  ?~  got  (send-err eyre-id 502 'vendor unreachable')
  (send-json eyre-id 200 u.got)
::  +serve-set-catalog: the whole catalog, replaced. A row naming a
::  provider that is not there is refused by index, the way the lib
::  names any other bad field.
::
++  serve-set-catalog
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-catalog:arm jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  =/  bad=(unit @t)  (unknown-provider p.got pm 0)
  ?^  bad  (send-err eyre-id 400 u.bad)
  =/  op=json
    (pairs:enjs:format ~[['op' s+'set-catalog'] ['catalog' (en-catalog:arm p.got)]])
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (en-catalog:arm p.got))
++  unknown-provider
  |=  [rows=(list model-row:arm) pm=(map @t provider:arm) i=@ud]
  ^-  (unit @t)
  ?~  rows  ~
  ?.  (~(has by pm) provider.i.rows)
    =/  at=tape  (a-co:co i)
    `(crip (weld "row " (weld at " provider: unknown")))
  $(rows t.rows, i +(i))
::  ==  plans
::
::  +serve-plans: our own plans when this ship is nobody's customer or
::  its own, which is the owner's editable list; the vendor's plans,
::  read live, when the vendor is elsewhere. Nothing on a plan is a
::  secret, so the two answers are the same shape.
::
::  +serve-suggested: the vendor's suggested models, rev 0 and no roles
::  before any are set
::
++  serve-suggested
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / %'suggested.json'))
  =?  doc  !?=([%o *] (gj:arm doc 'tiers'))  (en-suggestion:arm (gn:arm doc 'rev') [~ ~])
  (send-json eyre-id 200 doc)
::  +serve-brave: a customer's Brave search on the vendor's key. Only
::  the two searches the apps make pass. A customer needs credit, and
::  each search Brave answers is charged at the vendor's cost for it
::  (brave.json's cost, Brave's list price unless set) times the
::  markup, and counted on the account. The owner may search too,
::  uncounted and free.
::
++  serve-brave
  |=  [eyre-id=@ta act=actor p=(list @t) args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  (brave-path-ok:arm p)
    (send-err eyre-id 404 'brave: only web search and place search pass')
  ;<  bj=json  bind:m  (read-json (rf 1 / %'brave.json'))
  =/  key=@t  (gs:arm bj 'key')
  ?:  =('' key)  (send-err eyre-id 503 'brave: the vendor has no Brave key')
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ;<  our=@p  bind:m  get-our:io
  =/  free=?  &(own-free.s =(ship.act our))
  ;<  a=(unit account:arm)  bind:m
    ?:  owner.act  (pure:(fiber:fiber:nexus ,(unit account:arm)) ~)
    (live-account-at 1 ship.act)
  ?:  &(!owner.act ?=(~ a))  (send-err eyre-id 403 'forbidden')
  ?:  &(!free ?=(^ a) |(!(syn:si balance.u.a) =(--0 balance.u.a)))
    (send-err eyre-id 402 'balance: empty')
  =/  api=@t  =/(u=@t (gs:arm bj 'url') ?:(=('' u) 'https://api.search.brave.com' u))
  =/  url=@t  (brave-url:arm api p (turn args |=([k=@t v=@t] [k v])))
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch [%'GET' url ~[['x-subscription-token' key] ['accept' 'application/json']] ~])
  ?:  =(0 status.res)  (send-err eyre-id 502 'brave: no answer')
  ;<  ~  bind:m
    =/  n  (fiber:fiber:nexus ,~)
    ?:  owner.act  (pure:n ~)
    ;<  ~  bind:n
      (poke-writer 1 (pairs:enjs:format ~[['op' s+'count-search'] ['ship' s+(scot %p ship.act)]]))
    ::  a search Brave refused costs the vendor nothing
    ?.  &((gte status.res 200) (lth status.res 300))  (pure:n ~)
    ?:  free  (pure:n ~)
    =/  cost=@ud  (brave-cost:arm bj)
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'debit']
        ['ship' s+(scot %p ship.act)]
        ['amount' (numb:enjs:format (debit-for:aopen cost 0 markup.s))]
        ['cost' (numb:enjs:format cost)]
        ['model' s+?:(=(~['res' 'v1' 'local' 'place_search'] p) 'brave/place' 'brave/search')]
        ['in' (numb:enjs:format 0)]
        ['out' (numb:enjs:format 0)]
        ['mode' s+'proxy']
        ['ref' s+'']
    ==
  (send-raw eyre-id status.res body.res)
::  +serve-brave-settings: the Brave settings without the key, and the
::  searches each account made, by month
::
++  serve-brave-settings
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  bj=json  bind:m  (read-json (rf 1 / %'brave.json'))
  ;<  sj=json  bind:m  (read-json (rf 1 / %'searches.json'))
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['key_set' b+!=('' (gs:arm bj 'key'))]
      ['url' s+(gs:arm bj 'url')]
      ['cost' (en-num:arm (brave-cost:arm bj))]
      ['searches' ?:(?=([%o *] sj) sj [%o ~])]
  ==
::  +serve-poke-ok: one op to the writer, answered ok at once
::
++  serve-poke-ok
  |=  [eyre-id=@ta op=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&]]))
::  +serve-set-suggested: the owner names a model per role. Every one
::  must be a model the catalog sells, so a customer is never pointed at
::  something it cannot buy.
::
++  serve-set-suggested
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-suggestion:arm jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  =/  sold=(set @t)
    (silt (turn (skim cat |=(r=model-row:arm enabled.r)) |=(r=model-row:arm id.r)))
  ::  the decision tier names a model for the decisions API, which no
  ::  chat catalog lists; every other tier must be a model sold here
  =/  bad=@t  (unsold:arm (~(del by tiers.p.got) 'decision') sold)
  =/  held=?  (lien cat |=(r=model-row:arm =(bad id.r)))
  ?.  =('' bad)
    %^  send-err  eyre-id  400
    ?:  held  (rap 3 'tiers: ' bad ' is switched off in the catalog; switch it on first' ~)
    (rap 3 'tiers: ' bad ' is not in the catalog' ~)
  ::  and a decision model that is no chat model sold here is one of the
  ::  decisions API's, so with no decisions or OpenRouter provider
  ::  nothing could run it
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  =/  dm=(unit @t)  (~(get by tiers.p.got) 'decision')
  ?:  ?&  ?=(^ dm)
          !(~(has in sold) u.dm)
          !(lien ~(val by pm) is-decisions-provider:arm)
      ==
    (send-err eyre-id 400 'tiers: decision is a chat model the catalog sells, or a decisions model on a decisions or OpenRouter provider')
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'set-suggested']
        ['tiers' (gj:arm jon 'tiers')]
        ['features' (gj:arm jon 'features')]
    ==
  ;<  ~  bind:m  prod-tick-views
  (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&]]))
++  serve-plans
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  own=?  =('1' (fall (get-key:kv:html-utils 'own' args) ''))
  ;<  our=@p  bind:m  get-our:io
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?:  ?|  own  ?=(~ vendor)  =(u.vendor our)  ==
    ;<  plans=(list plan:arm)  bind:m  (plans-of 1)
    (send-json eyre-id 200 (en-plans-public:arm plans))
  =/  road=road:tarball  [%& %& armillary-instance:arm %'plans.json']
  ;<  vw=(unit view:nexus)  bind:m  (peek-remote-wait u.vendor road)
  ?.  ?=([~ %file *] vw)  (send-err eyre-id 502 'vendor unreachable')
  =/  got=(unit json)  (sang-json sang.u.vw)
  ?~  got  (send-err eyre-id 502 'vendor unreachable')
  (send-json eyre-id 200 (en-plans-public:arm (plans-sorted:arm u.got)))
::  +serve-add-plan: a new plan. An id already held is 409, so the page
::  never silently overwrites one.
::
++  serve-add-plan
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-plan:arm jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  plans=(list plan:arm)  bind:m  (plans-of 1)
  ?^  (find-plan:arm plans id.p.got)  (send-err eyre-id 409 'id: already a plan')
  ;<  ~  bind:m  (poke-plan (en-plan:arm p.got))
  (send-json eyre-id 200 (en-plan:arm p.got))
::  +serve-put-plan: an edit. A blank stripe_price keeps the stored one,
::  so editing a name does not throw away the Price the owner made.
::
++  serve-put-plan
  |=  [eyre-id=@ta id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  ?=([%o *] jon)  (send-err eyre-id 400 'a JSON object is required')
  =/  with-id=json  [%o (~(put by p.jon) 'id' s+`@t`id)]
  =/  got  (de-plan:arm with-id)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  plans=(list plan:arm)  bind:m  (plans-of 1)
  =/  old=(unit plan:arm)  (find-plan:arm plans `@t`id)
  ?~  old  (send-err eyre-id 409 'id: no such plan')
  =/  price=@t
    ?:(=('' stripe-price.p.got) stripe-price.u.old stripe-price.p.got)
  =/  row=plan:arm  p.got(stripe-price price)
  ;<  ~  bind:m  (poke-plan (en-plan:arm row))
  (send-json eyre-id 200 (en-plan:arm row))
++  poke-plan
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (poke-writer 1 (pairs:enjs:format ~[['op' s+'set-plan'] ['plan' jon]]))
::  +serve-drop-plan: a plan an open subscription names cannot go, or
::  the next invoice would credit nothing
::
++  serve-drop-plan
  |=  [eyre-id=@ta id=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  plans=(list plan:arm)  bind:m  (plans-of 1)
  ?~  (find-plan:arm plans `@t`id)  (send-err eyre-id 404 'no such plan')
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts 1)
  =/  used=?
    %+  lien  all
    |=  [a=account:arm keys=@ud]
    ^-  ?
    &(=(plan.a `@t`id) !=('' stripe-subscription.a))
  ?:  used  (send-err eyre-id 409 'plan: a subscription names it')
  =/  op=json  (pairs:enjs:format ~[['op' s+'drop-plan'] ['id' s+`@t`id]])
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (pairs:enjs:format ~[['id' s+`@t`id] ['ok' b+&]]))
::  +serve-plan-stripe: the Product and the Price a subscription needs,
::  made on Stripe from the plan the owner already wrote. A top-up plan
::  needs neither: its checkout carries the amount inline.
::
++  serve-plan-stripe
  |=  [eyre-id=@ta id=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  plans=(list plan:arm)  bind:m  (plans-of 1)
  =/  p=(unit plan:arm)  (find-plan:arm plans `@t`id)
  ?~  p  (send-err eyre-id 404 'no such plan')
  ?.  ?=(%subscription kind.u.p)
    (send-err eyre-id 400 'kind: only a subscription needs a Stripe price')
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ?:  =('' stripe-key.s)  (send-err eyre-id 400 'stripe_key: not set')
  ;<  pr=[status=@ud body=@t]  bind:m
    (fetch (product-request:astripe stripe-url.s stripe-key.s name.u.p))
  ?.  (two-xx status.pr)  (send-err eyre-id 502 (stripe-why status.pr body.pr))
  =/  prod=(unit @t)  (read-id:astripe body.pr)
  ?~  prod  (send-err eyre-id 502 'stripe answered no product id')
  ::  a price on Stripe is in cents; a plan is in microdollars
  =/  cents=@ud  (div price.u.p 10.000)
  ;<  pz=[status=@ud body=@t]  bind:m
    %-  fetch
    (price-request:astripe stripe-url.s stripe-key.s u.prod cents interval.u.p)
  ?.  (two-xx status.pz)  (send-err eyre-id 502 (stripe-why status.pz body.pz))
  =/  made=(unit @t)  (read-id:astripe body.pz)
  ?~  made  (send-err eyre-id 502 'stripe answered no price id')
  =/  row=plan:arm  u.p(stripe-price u.made)
  ;<  ~  bind:m  (poke-plan (en-plan:arm row))
  (send-json eyre-id 200 (en-plan:arm row))
::  ==  accounts
::
++  serve-accounts
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  q=@t  (fall (get-key:kv:html-utils 'q' args) '')
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts 1)
  =/  kept=(list [=account:arm keys=@ud])
    ?:  =('' q)  all
    %+  skim  all
    |=  [a=account:arm keys=@ud]
    ^-  ?
    =/  hay=tape  (trip (scot %p ship.a))
    =/  needle=tape  (trip q)
    !=(~ (find needle hay))
  ;<  now=@da  bind:m  get-time:io
  ;<  rows=(list json)  bind:m  (summaries-with-lease kept now)
  (send-json eyre-id 200 a+rows)
::  +summaries-with-lease: the list rows, each carrying the lease's
::  one-word state, read from the account's lease.json
::
++  summaries-with-lease
  |=  [kept=(list [=account:arm keys=@ud]) now=@da]
  =/  m  (fiber:fiber:nexus ,(list json))
  ^-  form:m
  ?~  kept  (pure:m ~)
  ;<  lj=json  bind:m  (read-json (rf 1 (acct-dir ship.account.i.kept) %'lease.json'))
  =/  st=@t  (lease-state:arm (de-lease:arm lj) now)
  =/  row=json  (en-account-summary:arm account.i.kept keys.i.kept)
  =/  with=json  ?.(?=([%o *] row) row [%o (~(put by p.row) 'lease_state' s+st)])
  ;<  rest=(list json)  bind:m  (summaries-with-lease t.kept now)
  (pure:m [with rest])
::  +serve-account: one account with its public keys and the newest
::  hundred ledger rows
::
++  serve-account
  |=  [eyre-id=@ta seg=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  aj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (send-err eyre-id 404 'no such account')
  ;<  keys=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  =/  key-rows=(list json)
    %+  murn  ~(tap by km)
    |=  [id=@t j=json]
    ^-  (unit json)
    =/  k=(unit key:arm)  (de-key:arm j)
    ?~(k ~ `(en-key-public:arm u.k))
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 1 u.who)
  =/  sorted=(list row:arm)
    %+  turn
      %+  sort  rows
      |=  [x=[name=@ta =row:arm] y=[name=@ta =row:arm]]
      ^-  ?
      ?:  =(at.row.x at.row.y)  (aor name.y name.x)
      (gth at.row.x at.row.y)
    |=([nam=@ta r=row:arm] r)
  =/  newest=(list row:arm)  (scag 100 sorted)
  ::  what the customer has not fetched yet, by id and name. The secret
  ::  stays in pending.json and in that ship's own view.
  ;<  pend=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'pending.json'))
  =/  pm=(map @t json)  ?:(?=([%o *] pend) p.pend ~)
  =/  pend-rows=(list json)
    %+  turn  ~(tap by pm)
    |=  [id=@t j=json]
    ^-  json
    %-  pairs:enjs:format
    :~  ['id' s+id]
        ['name' s+(gs:arm j 'name')]
        ['nonce' s+(gs:arm j 'nonce')]
        ['made' s+(gs:arm j 'made')]
    ==
  ;<  cj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'checkouts.json'))
  ::  the owner sees the hash and the figures. The plaintext key is in
  ::  lease.json and in that ship's own view, and no read route here
  ::  answers it.
  ;<  lj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'lease.json'))
  =/  held=(unit lease:arm)  (de-lease:arm lj)
  =/  lease=json  ?~(held ~ (en-lease-owner:arm u.held))
  ;<  s=settings:arm  bind:m  (settings-of 1)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p u.who)]
      ['markup_pct' (en-num:arm markup.s)]
      ['account' (en-account:arm u.a)]
      ['lease' lease]
      ['lease_error' s+(gs:arm lj 'error')]
      ['plan' s+plan.u.a]
      ::  the owner's own read, so the Stripe ids are in it
      ['subscription' (en-subscription:arm stripe-subscription.u.a renews.u.a &)]
      ['keys' a+key-rows]
      ['pending' a+pend-rows]
      ['checkouts' cj]
      ['ledger' a+(turn newest en-row:arm)]
  ==
::  +serve-mint: a new inference key. The account is opened when it is
::  not there yet. The secret is answered once and stored only as a
::  salted hash.
::
++  serve-mint
  |=  [eyre-id=@ta seg=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  =/  name=@t  (gs:arm jon 'name')
  ?:  |(=('' name) (gth (met 3 name) max-name:arm))
    (send-err eyre-id 400 'name: 1 to 200 bytes')
  ;<  aj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?:  ?&(?=(^ a) closed.u.a)  (send-err eyre-id 409 'account: closed')
  ::  the owner does not open accounts: an account exists because its
  ::  ship said hello over ames, which is what makes it that ship's
  ?~  a  (send-err eyre-id 404 'no account: the ship must say hello over ames first')
  ;<  keys=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ?:  (gte ~(wyt by km) max-keys:arm)  (send-err eyre-id 409 'keys: over 20')
  ;<  eny=@uvJ  bind:m  get-entropy:io
  ;<  now=@da  bind:m  get-time:io
  =/  id=@t  (id-of:arm eny)
  ?:  (~(has by km) id)  (send-err eyre-id 409 'id: taken, try again')
  =/  salt=@t  (scot %uv (end [3 10] (rsh [3 5] eny)))
  =/  secret=@t  (secret-of:arm (rsh [3 15] eny))
  =/  k=key:arm  [id name salt (hash-token:arm salt secret) now ~]
  =/  op=json
    %-  pairs:enjs:format
    :~  ['op' s+'add-key']
        ['ship' s+(scot %p u.who)]
        ['key' (en-key-row:arm k)]
    ==
  ;<  err=(unit tang)  bind:m  (poke-soft:io (rf 1 / %'main.sig') [[/ %json] op])
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['id' s+id]
      ['name' s+name]
      ['made' (en-time:arm now)]
      ['secret' s+(rap 3 id '.' secret ~)]
  ==
++  serve-revoke
  |=  [eyre-id=@ta seg=@ta kid=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  keys=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'keys.json'))
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ?.  (~(has by km) `@t`kid)  (send-err eyre-id 404 'no such key')
  =/  op=json
    %-  pairs:enjs:format
    :~  ['op' s+'drop-key']
        ['ship' s+(scot %p u.who)]
        ['id' s+`@t`kid]
    ==
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (pairs:enjs:format ~[['id' s+`@t`kid] ['ok' b+&]]))
::  +serve-credit, +serve-refund: the owner's own money rows. The ref
::  stamps the second, so two clicks in one second are one row and the
::  second answers 409.
::
++  serve-credit
  |=  [eyre-id=@ta seg=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (serve-money eyre-id seg jon 'credit')
++  serve-refund
  |=  [eyre-id=@ta seg=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (serve-money eyre-id seg jon 'refund')
++  serve-money
  |=  [eyre-id=@ta seg=@ta jon=json kind=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  =/  amount=@ud  (gn:arm jon 'amount')
  ?:  =(0 amount)  (send-err eyre-id 400 'amount: a whole number above zero')
  ;<  a=(unit account:arm)  bind:m  (live-account-at 1 u.who)
  ?~  a  (send-err eyre-id 404 'no open account')
  =/  given=@t  (gs:arm jon 'ref')
  ;<  now=@da  bind:m  get-time:io
  =/  stamp=tape  (a-co:co (unix-secs:arm now))
  =/  ref=@t  ?:(=('' given) (crip (weld "owner-" stamp)) given)
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 1 u.who)
  ?:  (has-ref rows ref)  (send-err eyre-id 409 'ref: already recorded')
  =/  op=json
    %-  pairs:enjs:format
    :~  ['op' s+kind]
        ['ship' s+(scot %p u.who)]
        ['amount' (numb:enjs:format amount)]
        ['rail' s+'owner']
        ['ref' s+ref]
        ['note' s+(gs:arm jon 'note')]
    ==
  ;<  err=(unit tang)  bind:m  (poke-soft:io (rf 1 / %'main.sig') [[/ %json] op])
  ?^  err  (send-err eyre-id 500 'the writer refused the poke')
  ;<  ~  bind:m  (prod-tick-lease u.who)
  =/  move=@sd  ?:(=('credit' kind) (sun:si amount) (new:si | amount))
  =/  bal=@sd  (sum:si balance.u.a move)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p u.who)]
      ['ref' s+ref]
      ['amount' (numb:enjs:format amount)]
      ['balance' (en-sd:arm bal)]
  ==
++  live-account-at
  |=  [up=@ud who=@p]
  =/  m  (fiber:fiber:nexus ,(unit account:arm))
  ^-  form:m
  ;<  aj=json  bind:m  (read-json (rf up (acct-dir who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (pure:m ~)
  ?:  closed.u.a  (pure:m ~)
  (pure:m a)
++  serve-close
  |=  [eyre-id=@ta seg=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  aj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (send-err eyre-id 404 'no such account')
  ::  the writer cannot fetch, so the key upstream goes from here first
  ;<  *  bind:m  (kill-lease 1 u.who)
  =/  op=json
    (pairs:enjs:format ~[['op' s+'close-account'] ['ship' s+(scot %p u.who)]])
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (pairs:enjs:format ~[['ship' s+(scot %p u.who)] ['closed' b+&]]))
::  +serve-reconcile: the owner's Reconcile now button. Answers what
::  the reconcile made of it, whichever way it went.
::
::  +serve-lease-live: the key as OpenRouter sees it this second,
::  beside the figures the ship keeps, so the owner can see drift and
::  what the provider itself thinks remains. Read only; the tick and
::  Reconcile now are what move the ship's figures.
::
++  serve-lease-live
  |=  [eyre-id=@ta seg=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  got=(unit [=lease:arm base=@t key=@t])  bind:m  (lease-of 1 u.who)
  ?~  got  (send-err eyre-id 404 'no lease, or no provisioning key on the lease provider')
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (get-request:aopen base.u.got key.u.got hash.lease.u.got))
  ?.  (two-xx status.res)  (send-err eyre-id 502 (answered status.res))
  =/  live  (read-key-full:aopen body.res)
  ?~  live  (send-err eyre-id 502 'openrouter answered no key')
  =/  l=lease:arm  lease.u.got
  ;<  now=@da  bind:m  get-time:io
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p u.who)]
      ['hash' s+hash.l]
      ['name' s+name.u.live]
      ['markup_pct' (en-num:arm markup.s)]
      ['state' s+(lease-state:arm `l now)]
      :-  'ship_figures'
      %-  pairs:enjs:format
      :~  ['usage_seen' (en-num:arm usage-seen.l)]
          ['limit' (en-num:arm limit.l)]
          ['disabled' b+disabled.l]
          ['made' (en-time:arm made.l)]
          ['checked' (en-time:arm checked.l)]
      ==
      :-  'openrouter'
      %-  pairs:enjs:format
      :~  ['usage' (en-num:arm usage.u.live)]
          ['usage_daily' (en-num:arm daily.u.live)]
          ['usage_weekly' (en-num:arm weekly.u.live)]
          ['usage_monthly' (en-num:arm monthly.u.live)]
          ['limit' (en-num:arm limit.u.live)]
          ['limit_remaining' ?~(remaining.u.live ~ (en-num:arm u.remaining.u.live))]
          ['disabled' b+disabled.u.live]
          ['created_at' s+created.u.live]
          ['updated_at' s+updated.u.live]
      ==
      ['unbilled' (en-num:arm ?:((gth usage.u.live usage-seen.l) (sub usage.u.live usage-seen.l) 0))]
  ==
++  serve-reconcile
  |=  [eyre-id=@ta seg=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  ex=?  bind:m  (peek-exists:io (rf 1 (acct-dir u.who) %'account.json'))
  ?.  ex  (send-err eyre-id 404 'no such account')
  ;<  got=[ok=? why=@t]  bind:m  (reconcile 1 u.who)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p u.who)]
      ['ok' b+ok.got]
      ['why' s+why.got]
  ==
::  +serve-owner-drop-lease: the owner's Drop lease button. The key
::  goes upstream and the row goes here.
::
++  serve-owner-drop-lease
  |=  [eyre-id=@ta seg=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  ex=?  bind:m  (peek-exists:io (rf 1 (acct-dir u.who) %'account.json'))
  ?.  ex  (send-err eyre-id 404 'no such account')
  ;<  got=[ok=? why=@t]  bind:m  (kill-lease 1 u.who)
  ;<  ~  bind:m  (lease-error 1 u.who 'dropped by the owner')
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ship' s+(scot %p u.who)]
      ['ok' b+ok.got]
      ['why' s+why.got]
  ==
::  +serve-clear-subscription: the owner's Clear button, for a
::  subscription Stripe says is gone and never told us about
::
++  serve-clear-subscription
  |=  [eyre-id=@ta seg=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  aj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (send-err eyre-id 404 'no such account')
  ?:  =('' stripe-subscription.u.a)  (send-err eyre-id 409 'no subscription')
  =/  op=json
    (pairs:enjs:format ~[['op' s+'clear-subscription'] ['ship' s+(scot %p u.who)]])
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (pairs:enjs:format ~[['ship' s+(scot %p u.who)] ['ok' b+&]]))
::  +serve-set-subscription: the owner attaches a subscription Stripe
::  holds that the ship never heard of: a session whose webhook and
::  return page both missed, or one made in the Dashboard. The ids are
::  Stripe's; renews is left for the next invoice to say.
::
++  serve-set-subscription
  |=  [eyre-id=@ta seg=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  aj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'account.json'))
  =/  a=(unit account:arm)  (de-account:arm aj)
  ?~  a  (send-err eyre-id 404 'no such account')
  ?~  seen.u.a  (send-err eyre-id 409 'ship: never spoke to us over ames')
  =/  sub=@t  (gs:arm jon 'subscription')
  ?:  =('' sub)  (send-err eyre-id 400 'subscription: required')
  =/  op=json
    %-  pairs:enjs:format
    :~  ['op' s+'set-subscription']
        ['ship' s+(scot %p u.who)]
        ['customer' s+(gs:arm jon 'customer')]
        ['subscription' s+sub]
        ['plan' s+(gs:arm jon 'plan')]
    ==
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (pairs:enjs:format ~[['ship' s+(scot %p u.who)] ['ok' b+&]]))
::  +serve-drop-account: the owner deletes an account whole, the same
::  way a customer's delete op does, except that a rail that will not
::  answer does not stop it: what failed is noted and the account goes
::  anyway. The gate's broom runs on it.
::
++  serve-drop-account
  |=  [eyre-id=@ta seg=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (ship-of seg)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ;<  ex=?  bind:m  (peek-exists:io (rv 1 (acct-dir u.who)))
  ?.  ex  (send-err eyre-id 404 'no such account')
  ;<  got=[ok=? why=@t]  bind:m  (settle-money 1 u.who)
  ;<  ~  bind:m
    ?:  ok.got  (pure:(fiber:fiber:nexus ,~) ~)
    (poke-note 1 'delete-account' | why.got)
  =/  op=json
    (pairs:enjs:format ~[['op' s+'delete-account'] ['ship' s+(scot %p u.who)]])
  ;<  ~  bind:m  (poke-writer 1 op)
  (send-json eyre-id 200 (pairs:enjs:format ~[['ship' s+(scot %p u.who)] ['ok' b+&]]))
::  +serve-refunds-due: the bitcoin payments the owner still has to
::  refund by hand, and the button that says one is done
::
++  serve-refunds-due
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=json  bind:m  (read-json (rf 1 / %'refunds-due.json'))
  =/  rm=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  (send-json eyre-id 200 a+(turn ~(tap by rm) |=([k=@t j=json] j)))
++  serve-refund-done
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  id=@t  (gs:arm jon 'id')
  ?:  =('' id)  (send-err eyre-id 400 'id: required')
  ;<  cur=json  bind:m  (read-json (rf 1 / %'refunds-due.json'))
  ?.  (has-key:arm cur id)  (send-err eyre-id 404 'no such refund')
  ;<  ~  bind:m
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'drop-refund-due'] ['id' s+id]]))
  (send-json eyre-id 200 (pairs:enjs:format ~[['id' s+id] ['ok' b+&]]))
++  serve-log
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  log=json  bind:m  (read-json (rf 1 /tr %log))
  (send-json eyre-id 200 log)
::  +serve-tick: the owner prods the housekeeping fiber. It answers as
::  soon as the poke is sent: a pass talks to a provider and takes as
::  long as that takes.
::
++  serve-tick
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  *  bind:m  (poke-soft:io (rf 1 / %'tick.sig') [[/ %json] [%o ~]])
  (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&]]))
::  +prod-tick-views: ask the tick to write the views that are behind,
::  without waiting on it: a tick busy reconciling must not hold a save
::
++  prod-tick-views
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  wir=wire  bind:m  (nonce:io /prod-tick)
  %:  send-dart:io  %node  wir  (rf 1 / %'tick.sig')
    %poke  [[/ %json] (pairs:enjs:format ~[['views' b+&]])]
  ==
::  +prod-tick-lease: ask the tick to move one account's lease after its
::  balance moved, without waiting on it
::
++  prod-tick-lease
  |=  who=@p
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  wir=wire  bind:m  (nonce:io /prod-tick)
  %:  send-dart:io  %node  wir  (rf 1 / %'tick.sig')
    %poke  [[/ %json] (pairs:enjs:format ~[['lease' s+(scot %p who)]])]
  ==
++  prod-tick-autobill
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  wir=wire  bind:m  (nonce:io /prod-tick)
  %:  send-dart:io  %node  wir  (rf up / %'tick.sig')
    %poke  [[/ %json] (pairs:enjs:format ~[['autobill' b+&]])]
  ==
::  +serve-report: what the vendor made over a window. Every account's
::  ledger is walked once; the arithmetic is the lib's, so what the
::  page shows is what the unit tests check.
::
++  serve-report
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  raw=@t  (fall (get-key:kv:html-utils 'days' args) '')
  =/  asked=@ud  ?:(=('' raw) 30 (fall (rush raw dem) 30))
  ::  at most ten years, or the subtraction below runs past the epoch
  =/  days=@ud  ?:(=(0 asked) 30 (min asked 3.650))
  ;<  now=@da  bind:m  get-time:io
  =/  since=@da  (sub now (mul ~d1 days))
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts 1)
  =/  ships=(list @p)  (turn all |=([a=account:arm n=@ud] ship.a))
  ;<  got=[rep=report:arm n=@ud]  bind:m
    (report-each ships since *report:arm 0)
  (send-json eyre-id 200 (en-report:arm rep.got n.got days))
++  report-each
  |=  [ships=(list @p) since=@da rep=report:arm n=@ud]
  =/  m  (fiber:fiber:nexus ,[rep=report:arm n=@ud])
  ^-  form:m
  ?~  ships  (pure:m [rep n])
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 1 i.ships)
  =/  mine=(list row:arm)
    %+  skim  (turn rows |=([nam=@ta r=row:arm] r))
    |=(r=row:arm (gte at.r since))
  =/  next=report:arm  (report-add:arm rep mine since)
  (report-each t.ships since next ?~(mine n +(n)))
::  +serve-data: the owner's Data view over the last ?days (30 unless
::  given, 365 at most): every account with its use, a row a day, and
::  its lease's cap and spend; the days summed across accounts with the
::  provider's cost; and what each OpenRouter provider says of its own
::  credits, read live with its provisioning key
::
++  serve-data
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  raw=@t  (fall (get-key:kv:html-utils 'days' args) '')
  =/  days=@ud  (min 365 (max 1 ?:(=('' raw) 30 (fall (rush raw dem) 30))))
  ;<  now=@da  bind:m  get-time:io
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts 1)
  ;<  per=(list [a=account:arm k=@ud rows=(list row:arm) lj=json])  bind:m  (data-each all ~)
  ;<  provs=(list json)  bind:m  provider-credits
  =/  every=(list row:arm)  (zing (turn per |=([a=account:arm k=@ud rows=(list row:arm) lj=json] rows)))
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['days' (en-num:arm days)]
      ['totals' (daily-usage:arm every now days &)]
      :-  'accounts'
      :-  %a
      %+  turn  per
      |=  [a=account:arm k=@ud rows=(list row:arm) lj=json]
      =/  held=(unit lease:arm)  (de-lease:arm lj)
      %-  pairs:enjs:format
      :~  ['account' (en-account:arm a)]
          ['keys' (en-num:arm k)]
          ['lease' ?~(held ~ (en-lease-owner:arm u.held))]
          ['usage' (daily-usage:arm rows now days &)]
      ==
      ['providers' a+provs]
  ==
++  data-each
  |=  [all=(list [=account:arm keys=@ud]) acc=(list [a=account:arm k=@ud rows=(list row:arm) lj=json])]
  =/  m  (fiber:fiber:nexus ,(list [a=account:arm k=@ud rows=(list row:arm) lj=json]))
  ^-  form:m
  ?~  all  (pure:m (flop acc))
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 1 ship.account.i.all)
  ;<  lj=json  bind:m  (read-json (rf 1 (acct-dir ship.account.i.all) %'lease.json'))
  %+  data-each  t.all
  [[account.i.all keys.i.all (turn rows |=([n=@ta r=row:arm] r)) lj] acc]
::  +provider-credits: each OpenRouter provider holding a provisioning
::  key, with what OpenRouter says of the account's credits (dollars
::  bought and used), or why it could not say; a provider of another
::  kind, or with no provisioning key, has no such figure to read
::
++  provider-credits
  =/  m  (fiber:fiber:nexus ,(list json))
  ^-  form:m
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  =/  todo=(list provider:arm)  ~(val by pm)
  =|  out=(list json)
  |-
  ?~  todo  (pure:m (flop out))
  =/  p=provider:arm  i.todo
  =/  head=(list [@t json])  ~[['id' s+id.p] ['name' s+name.p] ['kind' s+`@t`kind.p]]
  ?.  &(?=(%openrouter kind.p) !=('' provisioning-key.p))
    $(todo t.todo, out [(pairs:enjs:format (snoc head ['credits' ~])) out])
  ;<  res=[status=@ud body=@t]  bind:m  (get-json (join-url base-url.p '/credits') provisioning-key.p)
  =/  data=json  (gj:arm (fall (de:json:html body.res) ~) 'data')
  =/  credits=json
    ?.  &((gte status.res 200) (lth status.res 300) ?=([%o *] data))
      (pairs:enjs:format ~[['error' s+?:(=(0 status.res) 'no answer' (cat 3 'the provider answered ' (crip (a-co:co status.res))))]])
    (pairs:enjs:format ~[['total' (gj:arm data 'total_credits')] ['used' (gj:arm data 'total_usage')]])
  $(todo t.todo, out [(pairs:enjs:format (snoc head ['credits' credits])) out])
::  ==  the inference API
::
::  +serve-models: the enabled catalog, rows whose provider still
::  exists, in OpenAI's list shape
::
++  serve-models
  |=  [eyre-id=@ta act=actor]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ;<  our=@p  bind:m  get-our:io
  =/  may-reins=?  |(owner.act &(own-free.s =(ship.act our)))
  =/  live=(list model-row:arm)
    %+  skim  cat
    |=  r=model-row:arm
    =/  p=(unit provider:arm)  (~(get by pm) provider.r)
    ?~  p  |
    ?:(?=(%reins kind.u.p) may-reins &)
  (send-json eyre-id 200 (en-models-list:arm live))
::  +worst-chat: the most a chat call may cost at its row's prices: the
::  body at four bytes a token in, and max_tokens out (8192 unset)
::
++  worst-chat
  |=  [row=model-row:arm jon=json size=@ud]
  ^-  @ud
  =/  cap=@ud
    ::  the larger of the two: a server may honour either
    =/  c=@ud  (max (gn:arm jon 'max_tokens') (gn:arm jon 'max_completion_tokens'))
    ?:(=(0 c) 8.192 c)
  (add (charge:arm (div (add size 3) 4) in.row) (charge:arm cap out.row))
::  +worst-audio: what a transcription is held at: a cent a megabyte of
::  body, at least a cent. ponytail: speech models price by the second,
::  which the body only hints at; this is the hold, not the charge
::
++  worst-audio  |=(size=@ud ^-(@ud (max 10.000 (mul 10.000 (div (add size 999.999) 1.000.000)))))
::  +hold-call: set a call's worst case aside, at least a microdollar so
::  every paid call is weighed. Answers the hold's nonce, or the status
::  and the reason the call may not start. The writer weighs holds one
::  at a time (+do-hold), and its verdict is read back from holds.json.
::
+$  hold-answer  (each @t [code=@ud why=@t])
++  hold-call
  |=  [who=@p amount=@ud]
  =/  m  (fiber:fiber:nexus ,hold-answer)
  ^-  form:m
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'hold']
        ['ship' s+(scot %p who)]
        ['nonce' s+n]
        ['amount' (numb:enjs:format (max 1 amount))]
    ==
  (await-hold who n 50)
::  +await-hold: the writer's verdict on one hold, looked for every tenth
::  of a second. No verdict in five seconds lets the hold go (the writer
::  takes pokes in order, so the release lands after it) and is 503.
::
++  await-hold
  |=  [who=@p n=@t left=@ud]
  =/  m  (fiber:fiber:nexus ,hold-answer)
  ^-  form:m
  ;<  hj=json  bind:m  (read-json (rf 1 (acct-dir who) %'holds.json'))
  =/  got=json  (gj:arm hj n)
  ?.  ?=([%o *] got)
    ?:  =(0 left)
      ;<  ~  bind:m  (release-call who n)
      (pure:m [%| 503 'busy: try again'])
    ;<  ~  bind:m  (nap (div ~s1 10))
    (await-hold who n (dec left))
  =/  why=@t  (gs:arm got 'refused')
  ?:  =('' why)  (pure:m [%& n])
  ;<  ~  bind:m  (release-call who n)
  (pure:m [%| 402 why])
::  +free-hold: a free call holds nothing
::
++  free-hold  (pure:(fiber:fiber:nexus ,hold-answer) [%& ''])
++  release-call
  |=  [who=@p n=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?:  =('' n)  (pure:m ~)
  %+  poke-writer  1
  %-  pairs:enjs:format
  :~  ['op' s+'hold']
      ['ship' s+(scot %p who)]
      ['nonce' s+n]
      ['release' b+&]
  ==
::  +serve-proxy: spec section 5, steps 1 to 7. The owner's cookie is
::  refused here on purpose: the page must not double as a free client.
::
++  serve-proxy
  |=  [eyre-id=@ta act=actor jon=json size=@ud kind=?(%chat %embeddings %transcription)]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?:  owner.act  (send-err eyre-id 403 'an inference key is required')
  ?.  ?=([%o *] jon)  (send-err eyre-id 400 'a JSON object is required')
  =/  want=@t  (gs:arm jon 'model')
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  =/  row=(unit model-row:arm)  (find-model:arm cat want)
  ?~  row  (send-err eyre-id 404 'model: not offered')
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  =/  p=(unit provider:arm)  (~(get by pm) provider.u.row)
  ?~  p  (send-err eyre-id 404 'model: not offered')
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ;<  our=@p  bind:m  get-our:io
  ::  the owner's own inference, on a key this ship's own account holds,
  ::  when own_free says so: no balance, no charge, no cost needed
  =/  free=?  &(own-free.s =(ship.act our))
  ::  reins models run on this ship's personal harnesses and subscriptions:
  ::  only this ship's own free calls may ever reach them. Checked before
  ::  the transcription check so remote customers never learn a reins id.
  ?:  &(?=(%reins kind.u.p) !free)
    ?:  =(ship.act our)
      (send-err eyre-id 403 'model: turn on own_free to use reins models')
    (send-err eyre-id 404 'model: not offered')
  =/  stt=?  ?=(%transcription kind)
  ?:  &(stt !(is-transcription:arm u.row))
    (send-err eyre-id 400 'model: not a transcription model')
  ?:  &(!stt (is-transcription:arm u.row))
    (send-err eyre-id 400 'model: a transcription model; send it to /v1/audio/transcriptions')
  ?:  &(?=(%reins kind.u.p) ?=(%embeddings kind))
    (send-err eyre-id 400 'model: embeddings are not supported on a reins provider')
  ?:  &(?=(%reins kind.u.p) stt)
    (send-err eyre-id 400 'model: transcription is not supported on a reins provider')
  =/  reins-bad=(unit @t)  ?.(?=(%reins kind.u.p) ~ (reins-req-why:arm jon))
  ?^  reins-bad  (send-err eyre-id 400 u.reins-bad)
  ::  a transcription is charged at the cost OpenRouter reports, since
  ::  its price may be per second or per token. ponytail: OpenRouter
  ::  only for a paid call; another provider reports no cost, and needs
  ::  a per second price in the catalog first
  ?:  &(stt !free !?=(%openrouter kind.u.p))
    (send-err eyre-id 400 'model: transcription is served through an OpenRouter provider only')
  ;<  a=(unit account:arm)  bind:m  (live-account-at 1 ship.act)
  ?~  a  (send-err eyre-id 403 'forbidden')
  ?:  (is-stream:arm jon)
    (send-err eyre-id 400 'stream: not supported on the proxy; take a lease')
  ::  the call's worst case is held while it runs, so calls in flight
  ::  together cannot each spend the whole balance
  =/  worst=@ud
    ?-  kind
      %chat           (worst-chat u.row jon size)
      %embeddings     (charge:arm (div (add size 3) 4) in.u.row)
      %transcription  (worst-audio size)
    ==
  =/  body=json  (swap-model:arm jon upstream.u.row ?=(%openrouter kind.u.p))
  ::  OpenRouter says what a chat cost when asked, which the charge then
  ::  follows: token prices miss cache writes, reasoning and a price
  ::  that moved since the import
  =?  body  &(?=(%chat kind) ?=(%openrouter kind.u.p) ?=([%o *] body))
    =/  u=json  (fall (~(get by p.body) 'usage') ~)
    =/  um=(map @t json)  ?:(?=([%o *] u) p.u ~)
    [%o (~(put by p.body) 'usage' [%o (~(put by um) 'include' b+&)])]
  =/  leaf=@t
    ?-  kind
      %chat           '/chat/completions'
      %embeddings     '/embeddings'
      %transcription  '/audio/transcriptions'
    ==
  ::  any provider but OpenRouter reads a transcription as OpenAI's
  ::  multipart form, which only a free call reaches
  =/  form=?  &(stt !?=(%openrouter kind.u.p))
  =/  parts=(unit [type=@t body=octs])  ?.(form ~ (audio-form:arm body))
  ?:  &(form ?=(~ parts))
    (send-err eyre-id 400 'input_audio: data in base64 and a format such as wav')
  ;<  hold=hold-answer  bind:m  ?:(free free-hold (hold-call ship.act worst))
  ?:  ?=(%| -.hold)  (send-err eyre-id code.p.hold why.p.hold)
  =/  held=@t  p.hold
  ;<  res=[status=@ud body=@t]  bind:m
    ?:  ?=(%reins kind.u.p)
      (reins-call u.p id.u.row upstream.u.row body ~m10)
    ?^  parts
      (post-form (join-url base-url.u.p leaf) api-key.u.p type.u.parts body.u.parts ~m10)
    (post-json (join-url base-url.u.p leaf) api-key.u.p body ~m10)
  ;<  ~  bind:m  ?:((two-xx status.res) (pure:(fiber:fiber:nexus ,~) ~) (release-call ship.act held))
  ?:  =(0 status.res)
    %^  send-json  eyre-id  504
    %-  pairs:enjs:format
    :~  :-  'error'
        %-  pairs:enjs:format
        :~  :-  'message'
            :-  %s
            (rap 3 'no answer from ' name.u.p ' within ten minutes' ~)
        ==
    ==
  ?.  &((gte status.res 200) (lth status.res 300))
    ::  the upstream's own body when it is JSON, else a line naming it
    =/  parsed=(unit json)  (de:json:html body.res)
    ?^  parsed  (send-raw eyre-id status.res body.res)
    =/  code=tape  (a-co:co status.res)
    =/  why=@t  (rap 3 name.u.p ' answered ' (crip code) ~)
    (send-err eyre-id status.res why)
  ?:  free  (send-raw eyre-id status.res body.res)
  =/  usage=(unit [in=@ud out=@ud])  (read-usage:arm body.res)
  ::  an answer that reports no usage is charged on its size, four bytes
  ::  a token, rather than given away. ponytail: a byte count is a rough
  ::  token count; a server that reports usage is charged exactly
  =/  toks=[in=@ud out=@ud]
    ?^  usage  u.usage
    [(div (add size 3) 4) ?:(?=(%chat kind) (div (add (met 3 body.res) 3) 4) 0)]
  =/  in-charge=@ud   (charge:arm in.toks in.u.row)
  =/  out-charge=@ud  ?:(?=(%chat kind) (charge:arm out.toks out.u.row) 0)
  =/  in-cost=@ud   (charge:arm in.toks cost-in.u.row)
  =/  out-cost=@ud  ?:(?=(%chat kind) (charge:arm out.toks cost-out.u.row) 0)
  ::  what OpenRouter says the call cost, at the markup, the way a
  ::  lease's spending is charged; token prices only when it said
  ::  nothing
  =/  spoke=(unit [cost=@ud in=@ud out=@ud])
    ?.(stt ~ (read-stt-usage:aopen body.res))
  =/  priced=(unit @ud)  ?:(stt ~ (read-cost:aopen body.res))
  =/  outs=@ud  ?:(?=(%chat kind) out.toks 0)
  =/  bill=[amount=@ud cost=@ud in=@ud out=@ud]
    ?^  spoke
      [(debit-for:aopen cost.u.spoke 0 markup.s) cost.u.spoke in.u.spoke out.u.spoke]
    ?^  priced
      [(debit-for:aopen u.priced 0 markup.s) u.priced in.toks outs]
    ::  a transcription's catalog price is OpenRouter's own unit, per
    ::  second or per token, so one that reports no cost is charged what
    ::  was held for it
    ?:  &(stt ?=(~ usage))  [worst 0 0 0]
    [(add in-charge out-charge) (add in-cost out-cost) in.toks outs]
  =/  answer=json  (fall (de:json:html body.res) ~)
  =/  mode=@t  'proxy'
  =/  op=json
    %-  pairs:enjs:format
    :~  ['op' s+'debit']
        ['ship' s+(scot %p ship.act)]
        ['amount' (numb:enjs:format amount.bill)]
        ['cost' (numb:enjs:format cost.bill)]
        ['model' s+id.u.row]
        ['in' (numb:enjs:format in.bill)]
        ['out' (numb:enjs:format out.bill)]
        ['mode' s+mode]
        ['ref' s+(gs:arm answer 'id')]
    ==
  ::  the debit is written before the answer goes out, so a crash
  ::  between the two costs the customer nothing and the owner one
  ::  request; the hold goes after the debit, so the two never both miss
  ;<  ~  bind:m  (poke-writer 1 op)
  ;<  ~  bind:m  (release-call ship.act held)
  (send-raw eyre-id status.res body.res)
::  +serve-decisions: OpenRouter's decisions route, gated and charged
::  like the proxy. The model must be the decision tier this vendor
::  suggests, so the route is no way to reach any other model. A chat
::  model the catalog sells is asked through its own provider
::  (+decide-on-chat) unless decision_provider explicitly names a
::  %decisions provider. Any other name is a decisions model:
::  +pick-decision-provider picks its provider deterministically, and
::  it is charged the cost reported at the markup; an answer that
::  reports none is refused, not given free.
::
++  serve-decisions
  |=  [eyre-id=@ta act=actor jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?:  owner.act  (send-err eyre-id 403 'an inference key is required')
  ?.  ?=([%o *] jon)  (send-err eyre-id 400 'a JSON object is required')
  ;<  sug=json  bind:m  (read-json (rf 1 / %'suggested.json'))
  =/  model=@t  (gs:arm (gj:arm sug 'tiers') 'decision')
  ?:  =('' model)  (send-err eyre-id 404 'decisions: not offered')
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ;<  our=@p  bind:m  get-our:io
  =/  free=?  &(own-free.s =(ship.act our))
  ;<  pm=(map @t provider:arm)  bind:m  (providers-of 1)
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  =/  raw-row=(unit model-row:arm)  (find-model:arm cat model)
  =/  raw-chat=(unit provider:arm)  ?~(raw-row ~ (~(get by pm) provider.u.raw-row))
  ::  never leak a private reins decision tier id to remote customers
  ?:  &(?=(^ raw-chat) ?=(%reins kind.u.raw-chat) !free !=(ship.act our))
    (send-err eyre-id 404 'decisions: not offered')
  =/  exp-dec=(unit provider:arm)
    ?:  =('' decision-provider.s)  ~
    =/  ep=(unit provider:arm)  (~(get by pm) decision-provider.s)
    ?:  ?&  ?=(^ ep)
            ?=(%decisions kind.u.ep)
            |(=('' model.u.ep) =(model model.u.ep))
        ==
      ep
    ~
  =/  row=(unit model-row:arm)  ?^(exp-dec ~ raw-row)
  =/  chat=(unit provider:arm)  ?^(exp-dec ~ raw-chat)
  ?.  =(model (gs:arm jon 'model'))
    (send-err eyre-id 404 (rap 3 'model: decisions are offered on ' model ' only' ~))
  =/  p=(unit provider:arm)
    ?^  chat  chat
    (pick-decision-provider:arm pm decision-provider.s lease-provider.s model)
  ?~  p  (send-err eyre-id 404 'decisions: not offered')
  ;<  a=(unit account:arm)  bind:m  (live-account-at 1 ship.act)
  ?~  a  (send-err eyre-id 403 'forbidden')
  ?:  &(?=(^ row) ?=(^ chat))
    (decide-on-chat eyre-id ship.act markup.s free u.row u.p jon)
  ::  a decisions model's call costs a fraction of a cent; a cent is held
  ;<  hold=hold-answer  bind:m  ?:(free free-hold (hold-call ship.act 10.000))
  ?:  ?=(%| -.hold)  (send-err eyre-id code.p.hold why.p.hold)
  =/  held=@t  p.hold
  ;<  res=[status=@ud body=@t]  bind:m
    (post-json (decisions-url:arm base-url.u.p) api-key.u.p jon ~m2)
  ;<  ~  bind:m  ?:((two-xx status.res) (pure:(fiber:fiber:nexus ,~) ~) (release-call ship.act held))
  ?:  =(0 status.res)
    (send-err eyre-id 504 (rap 3 'no answer from ' name.u.p ' within two minutes' ~))
  ?.  (two-xx status.res)
    =/  parsed=(unit json)  (de:json:html body.res)
    ?^  parsed  (send-raw eyre-id status.res body.res)
    (send-err eyre-id status.res (rap 3 name.u.p ' answered ' (crip (a-co:co status.res)) ~))
  ?:  free  (send-raw eyre-id status.res body.res)
  =/  cost=(unit @ud)  (read-cost:aopen body.res)
  ?~  cost
    ;<  ~  bind:m  (release-call ship.act held)
    (send-err eyre-id 502 (rap 3 name.u.p ' reported no cost for the decision' ~))
  =/  answer=json  (fall (de:json:html body.res) ~)
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'debit']
        ['ship' s+(scot %p ship.act)]
        ['amount' (numb:enjs:format (debit-for:aopen u.cost 0 markup.s))]
        ['cost' (numb:enjs:format u.cost)]
        ['model' s+model]
        ['in' (numb:enjs:format (whole-of:aopen (gj:arm (gj:arm answer 'usage') 'input_tokens')))]
        ['out' (numb:enjs:format 0)]
        ['mode' s+'proxy']
        ['ref' s+(gs:arm answer 'id')]
    ==
  ;<  ~  bind:m  (release-call ship.act held)
  (send-raw eyre-id status.res body.res)
::  +decide-on-chat: a decision asked of a chat model through its own
::  provider, as one completion asking for JSON (+decision-chat), and
::  answered in the decisions API's shape. A reply with no usable
::  answer for every question is 502 and charges nothing. The charge is
::  the proxy's: OpenRouter's reported cost at the markup, else tokens
::  at the catalog's prices.
::
++  decide-on-chat
  |=  [eyre-id=@ta who=@p markup=@ud free=? row=model-row:arm p=provider:arm jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  our=@p  bind:m  get-our:io
  ?:  &(?=(%reins kind.p) !free)
    ?:  =(who our)
      (send-err eyre-id 403 'model: turn on own_free to use reins models')
    (send-err eyre-id 404 'model: not offered')
  =/  router=?  ?=(%openrouter kind.p)
  =/  ask=json  (decision-chat:arm upstream.row jon router)
  =/  size=@ud  (met 3 (en:json:html ask))
  =/  worst=@ud  (add (charge:arm (div (add size 3) 4) in.row) (charge:arm 4.096 out.row))
  ;<  hold=hold-answer  bind:m  ?:(free free-hold (hold-call who worst))
  ?:  ?=(%| -.hold)  (send-err eyre-id code.p.hold why.p.hold)
  =/  held=@t  p.hold
  ::  ten minutes, the proxy's own wait: a local model on modest
  ::  hardware is the reason a chat model decides at all
  ;<  res=[status=@ud body=@t]  bind:m
    ?:  ?=(%reins kind.p)
      (reins-call p id.row upstream.row ask ~m10)
    (post-json (join-url base-url.p '/chat/completions') api-key.p ask ~m10)
  =/  answers=(unit json)
    ?.  (two-xx status.res)  ~
    (decision-answers:arm (gj:arm jon 'questions') body.res)
  ;<  ~  bind:m  ?^(answers (pure:(fiber:fiber:nexus ,~) ~) (release-call who held))
  ?:  =(0 status.res)
    (send-err eyre-id 504 (rap 3 'no answer from ' name.p ' within ten minutes' ~))
  ?.  (two-xx status.res)
    =/  parsed=(unit json)  (de:json:html body.res)
    ?^  parsed  (send-raw eyre-id status.res body.res)
    (send-err eyre-id status.res (rap 3 name.p ' answered ' (crip (a-co:co status.res)) ~))
  ?~  answers
    (send-err eyre-id 502 (rap 3 id.row ' gave no usable answer to every question' ~))
  ::  no usage reported is charged on the size, as on the proxy
  =/  toks=[in=@ud out=@ud]
    %+  fall  (read-usage:arm body.res)
    [(div (add size 3) 4) (div (add (met 3 body.res) 3) 4)]
  =/  priced=(unit @ud)  ?.(router ~ (read-cost:aopen body.res))
  =/  bill=[amount=@ud cost=@ud]
    ?^  priced  [(debit-for:aopen u.priced 0 markup) u.priced]
    :-  (add (charge:arm in.toks in.row) (charge:arm out.toks out.row))
    (add (charge:arm in.toks cost-in.row) (charge:arm out.toks cost-out.row))
  =/  ref=@t  (gs:arm (fall (de:json:html body.res) ~) 'id')
  ;<  ~  bind:m
    ?:  free  (pure:(fiber:fiber:nexus ,~) ~)
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'debit']
        ['ship' s+(scot %p who)]
        ['amount' (numb:enjs:format amount.bill)]
        ['cost' (numb:enjs:format cost.bill)]
        ['model' s+id.row]
        ['in' (numb:enjs:format in.toks)]
        ['out' (numb:enjs:format out.toks)]
        ['mode' s+'proxy']
        ['ref' s+ref]
    ==
  ;<  ~  bind:m  (release-call who held)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['id' s+ref]
      ['answers' u.answers]
      :-  'usage'
      %-  pairs:enjs:format
      :~  ['input_tokens' (numb:enjs:format in.toks)]
          ['output_tokens' (numb:enjs:format out.toks)]
      ==
  ==
::  ==  Talon's routes, on the customer ship
::
::  +nap: park this fiber for a span. Only a request fiber uses it, and
::  only to wait on something the client fiber is doing.
::
++  nap
  |=  span=@dr
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  wir=wire  bind:m  (nonce:io /nap)
  ;<  now=@da  bind:m  get-time:io
  ;<  ~  bind:m  (set-timer:io wir (add now span))
  ;<  ~  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?+  in  [%skip ~]
        ~  [%wait ~]
        [~ %poke * *]
      ?.  =([/ %timer-wake] p.sage.u.in)  [%skip ~]
      ?.(=(wir !<(path q.sage.u.in)) [%skip ~] [%done ~])
    ==
  (cancel-timer:io wir)
::  +vendor-of: the ship this one buys from, or ~
::
++  vendor-of
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(unit @p))
  ^-  form:m
  ;<  vj=json  bind:m  (read-json (rf up / %'vendor.json'))
  (pure:m (resolve-vendor:arm vj))
::  +prod-client: wake the client fiber. The payload says why; what to
::  send is already in client.json. The ack is never taken: a client
::  busy on a vendor that does not answer holds the poke for up to
::  thirty seconds, and a route counting down must not wait behind it.
::  The stamp lets the client skip a prod a later pass already
::  answered (+take-fresh-prod).
::
++  prod-client  |=(jon=json (prod-client-at 1 jon))
++  prod-client-at
  |=  [up=@ud jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  wir=wire  bind:m  (nonce:io /prod)
  ;<  now=@da  bind:m  get-time:io
  =/  doc=json  ?.(?=([%o *] jon) jon [%o (~(put by p.jon) 'at' s+(scot %da now))])
  (send-dart:io %node wir (rf up / %'client.sig') %poke [[/ %json] doc])
::  +fresh-nonce: an op's idempotency key, from entropy
::
++  fresh-nonce
  =/  m  (fiber:fiber:nexus ,@t)
  ^-  form:m
  ;<  eny=@uvJ  bind:m  get-entropy:io
  (pure:m (secret-of:arm eny))
::  +queue-at: one op onto the send queue under a nonce we chose
::
++  queue-at
  |=  [n=@t payload=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  1
  %-  pairs:enjs:format
  :~  ['op' s+'note-op']
      ['nonce' s+n]
      ['payload' payload]
      ['sent' b+|]
  ==
::  +held-keys: the inference keys this ship fetched
::
++  held-keys
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(list held-key:arm))
  ^-  form:m
  ;<  keys=json  bind:m  (read-json (rf up / %'keys.json'))
  ;<  vj=json  bind:m  (read-json (rf up / %'vendor.json'))
  =/  vendor=@t  (resolve-vendor-cord:arm vj)
  =/  km=(map @t json)  ?:(?=([%o *] keys) p.keys ~)
  ::  only the keys of the vendor this ship buys from now; a key with no
  ::  vendor is from before keys named theirs, when there was only one
  %-  pure:m
  %+  murn  ~(tap by km)
  |=  [k=@t j=json]
  =/  v=@t  (gs:arm j 'vendor')
  ?.  |(=('' v) =(vendor v))  ~
  (de-held:arm j)
::  +serve-my-account: the view this ship last read, with who it came
::  from and how old it is. fresh=1 reconciles any active lease on the
::  vendor, prods the client and waits.
::
++  serve-my-account
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  fresh=?  =('1' (fall (get-key:kv:html-utils 'fresh' args) ''))
  ;<  our=@p  bind:m  get-our:io
  ;<  vj=json  bind:m  (read-json (rf 1 / %'vendor.json'))
  =/  vendor=(unit @p)  (resolve-vendor:arm vj)
  =/  vtxt=@t  (resolve-vendor-cord:arm vj)
  ;<  before=json  bind:m  (read-json (rf 1 / %'view.json'))
  ;<  got=[doc=json refreshed=?]  bind:m
    ?.  fresh  (pure:(fiber:fiber:nexus ,[doc=json refreshed=?]) [before |])
    (refresh-live-view our vendor before)
  =/  doc=json  doc.got
  ;<  now=@da  bind:m  get-time:io
  =/  seen=(unit @da)  (gt:arm doc 'fetched')
  =/  stale=@ud
    ?~  seen  0
    ?:  (lth now u.seen)  0
    (div (sub now u.seen) ~s1)
  =/  base=(map @t json)  ?:(?=([%o *] doc) p.doc ~)
  ;<  free=?  bind:m  (free-here 1)
  ;<  hbj=json  bind:m  (read-json (rf 1 / %'host-billing.json'))
  =/  hb=host-billing:arm  (de-host-billing-stored:arm hbj)
  ;<  abj=json  bind:m  (read-json (rf 1 / %'auto-billing.json'))
  =/  abcfg=auto-billing-config:arm  (de-auto-billing-config-stored:arm abj)
  ;<  absj=json  bind:m  (read-json (rf 1 / %'auto-billing-state.json'))
  =/  abst=auto-billing-state:arm  (de-auto-billing-state:arm absj)
  =.  base  (~(put by base) 'vendor' s+vtxt)
  =.  base  (~(put by base) 'default_vendor' s+default-vendor-cord:arm)
  =.  base  (~(put by base) 'vendor_is_default' b+(vendor-is-default:arm vj))
  =.  base  (~(put by base) 'self' s+(scot %p our))
  =.  base  (~(put by base) 'free' b+free)
  =.  base  (~(put by base) 'stale' (en-num:arm stale))
  =.  base  (~(put by base) 'host_billing' (en-host-billing-summary:arm hb))
  =.  base  (~(put by base) 'auto_billing' (en-auto-billing-summary:arm abcfg abst))
  =?  base  fresh  (~(put by base) 'refreshed' b+refreshed.got)
  ::  ?history=1 is the Data view's: the whole ledger and the daily
  ::  series, read from the vendor now, since the status a pass reads
  ::  carries neither. A vendor from before history.json leaves the
  ::  answer as stored, which is its whole view.
  ?.  =('1' (fall (get-key:kv:html-utils 'history' args) ''))
    (send-json eyre-id 200 [%o base])
  ?:  |(?=(~ vendor) =(u.vendor our))  (send-json eyre-id 200 [%o base])
  =/  road=road:tarball
    [%& %& (weld armillary-instance:arm (acct-dir our)) %'history.json']
  ;<  vw=(unit view:nexus)  bind:m  (peek-remote-wait u.vendor road)
  =.  base  (~(put by base) 'history_ok' b+?=(^ vw))
  =/  hist=(unit json)  ?.(?=([~ %file *] vw) ~ (sang-json sang.u.vw))
  =?  base  ?=([~ %o *] hist)
    (~(gas by base) ~[['ledger' (gj:arm u.hist 'ledger')] ['daily' (gj:arm u.hist 'daily')]])
  (send-json eyre-id 200 [%o base])
::  +fire-refresh: send a fire-and-forget %refresh op to the vendor's
::  inbox so it reconciles any active lease and pushes a fresh view.
::
++  fire-refresh
  |=  vendor=@p
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  our=@p  bind:m  get-our:io
  ?:  =(vendor our)
    ;<  *  bind:m  (poke-soft:io (rf 1 / %'inbox.sig') [[/ %json] (en-inbox:arm [%refresh ~])])
    (pure:m ~)
  =/  =lane:tarball  [%& armillary-instance:arm %'inbox.sig']
  =/  req=load:remo:nexus
    [[/inbox-poke lane] %poke [[/ %json] (en-inbox:arm [%refresh ~])]]
  ;<  w=wire  bind:m  (nonce:io /ref)
  %-  send-dart:io
  [%node w &+&+[/sys/gall %'main.sig'] %poke [[/ %gall-poke] [[vendor %grubbery] grubbery-load+req]]]
::  +ensure-default-hello: on a fresh install using the implicit default
::  provider (~nisfeb) with no account view yet, queue %hello once on
::  the first explicit customer action so the account opens cleanly
::  without sending unsolicited boot pokes from provider-only ships.
::
++  ensure-default-hello
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  vj=json  bind:m  (read-json (rf up / %'vendor.json'))
  ?.  (vendor-is-default:arm vj)  (pure:m |)
  ;<  vw=json  bind:m  (read-json (rf up / %'view.json'))
  ?:  !=('' (gs:arm vw 'ship'))  (pure:m |)
  ;<  cj=json  bind:m  (read-json (rf up / %'client.json'))
  =/  om=(map @t json)  =/(o=json (gj:arm cj 'ops') ?:(?=([%o *] o) p.o ~))
  =/  already=?
    %+  lien  ~(val by om)
    |=  j=json
    =('hello' (gs:arm (gj:arm j 'payload') 'op'))
  ?:  already  (pure:m &)
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m
    %+  poke-writer  up
    %-  pairs:enjs:format
    :~  ['op' s+'note-op']
        ['nonce' s+n]
        ['payload' (en-inbox:arm [%hello ~])]
    ==
  (pure:m &)
::  +refresh-live-view: read a fresh balance view from the vendor. On a
::  leased account, ask the vendor to reconcile the lease first so recent
::  direct provider spend is included immediately.
::
++  refresh-live-view
  |=  [our=@p vendor=(unit @p) before=json]
  =/  m  (fiber:fiber:nexus ,[doc=json refreshed=?])
  ^-  form:m
  ?~  vendor  (pure:m [before |])
  ;<  *  bind:m  (ensure-default-hello 1)
  =/  was-seq=@ud  (gn:arm before 'fetched_seq')
  =/  was-fet=@t   (gs:arm before 'fetched')
  =/  was-rev=@ud  (gn:arm before 'rev')
  ;<  lj=json  bind:m  (read-json (rf 1 / %'lease.json'))
  =/  vlease=json  (gj:arm before 'lease')
  =/  has-lease=?
    ?|  !=('' (gs:arm lj 'key'))
        &(?=([%o *] vlease) !=(~ p.vlease))
    ==
  ?:  =(u.vendor our)
    ;<  has-acct=?  bind:m  (peek-exists:io (rf 1 (acct-dir our) %'account.json'))
    ?.  has-acct  (pure:m [before |])
    ;<  free=?  bind:m  (free-here 1)
    ;<  ~  bind:m
      ?:  free  (pure:(fiber:fiber:nexus ,~) ~)
      ;<  olj=json  bind:(fiber:fiber:nexus ,~)  (read-json (rf 1 (acct-dir our) %'lease.json'))
      =/  held=(unit lease:arm)  (de-lease:arm olj)
      ?~  held  (pure:(fiber:fiber:nexus ,~) ~)
      ;<  now=@da  bind:(fiber:fiber:nexus ,~)  get-time:io
      ?:  (lth now (add checked.u.held ~s5))
        (pure:(fiber:fiber:nexus ,~) ~)
      ;<  got=[ok=? why=@t]  bind:(fiber:fiber:nexus ,~)  (reconcile 1 our)
      ?:  ok.got  (pure:(fiber:fiber:nexus ,~) ~)
      (touch-seen 1 our hash.u.held usage-seen.u.held now)
    ;<  ~  bind:m  (poke-writer 1 (ship-op 'write-view' our))
    ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
    ;<  r1=[doc=json moved=?]  bind:m  (await-rev-only was-seq was-fet was-rev 5)
    ?:  moved.r1  (pure:m r1)
    ;<  mid=json  bind:m  (read-json (rf 1 / %'view.json'))
    ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
    (await-fetched (gn:arm mid 'fetched_seq') (gs:arm mid 'fetched') 3)
  ?:  has-lease
    ;<  ~  bind:m  (fire-refresh u.vendor)
    ;<  r1=[doc=json moved=?]  bind:m  (await-rev-only was-seq was-fet was-rev 5)
    ?:  moved.r1  (pure:m r1)
    ;<  mid=json  bind:m  (read-json (rf 1 / %'view.json'))
    ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
    (await-fetched (gn:arm mid 'fetched_seq') (gs:arm mid 'fetched') 15)
  ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
  (await-fetched was-seq was-fet 20)
::  +await-rev-only: wait for a full view store whose rev advanced (used
::  while waiting on a vendor %refresh reconcile + push nudge).
::
++  await-rev-only
  |=  [was-seq=@ud was-fet=@t was-rev=@ud left=@ud]
  =/  m  (fiber:fiber:nexus ,[doc=json moved=?])
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / %'view.json'))
  =/  stored=?
    |(!=(was-seq (gn:arm doc 'fetched_seq')) !=(was-fet (gs:arm doc 'fetched')))
  ?:  &(stored !=(was-rev (gn:arm doc 'rev')))  (pure:m [doc &])
  ?:  =(0 left)  (pure:m [doc |])
  ;<  ~  bind:m  (nap ~s1)
  (await-rev-only was-seq was-fet was-rev (dec left))
::  +await-fetched: wait for view.json to be stored again (comparing
::  monotonic fetched_seq so same-second refreshes never stall), or until
::  the countdown runs out. Returns [doc moved].
::
++  await-fetched
  |=  [was-seq=@ud was-fet=@t left=@ud]
  =/  m  (fiber:fiber:nexus ,[doc=json moved=?])
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / %'view.json'))
  ?:  |(!=(was-seq (gn:arm doc 'fetched_seq')) !=(was-fet (gs:arm doc 'fetched')))
    (pure:m [doc &])
  ?:  =(0 left)  (pure:m [doc |])
  ;<  ~  bind:m  (nudge left)
  ;<  ~  bind:m  (nap ~s1)
  (await-fetched was-seq was-fet (dec left))
::  +serve-balance: compact live balance endpoint for Armillary UI and
::  Grubbery's AI conversation interface. GET /api/balance reads cached
::  state (?fresh=1 refreshes live); POST /api/balance/refresh always
::  refreshes live.
::
++  serve-balance
  |=  [eyre-id=@ta args=quay:eyre force=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  fresh=?  |(force =('1' (fall (get-key:kv:html-utils 'fresh' args) '')))
  ;<  our=@p  bind:m  get-our:io
  ;<  vj=json  bind:m  (read-json (rf 1 / %'vendor.json'))
  =/  vendor=(unit @p)  (resolve-vendor:arm vj)
  =/  clean-v=@t  (resolve-vendor-cord:arm vj)
  ;<  before=json  bind:m  (read-json (rf 1 / %'view.json'))
  ;<  got=[doc=json refreshed=?]  bind:m
    ?.  fresh  (pure:(fiber:fiber:nexus ,[doc=json refreshed=?]) [before |])
    (refresh-live-view our vendor before)
  ;<  now=@da  bind:m  get-time:io
  ;<  free=?  bind:m  (free-here 1)
  ;<  lj=json  bind:m  (read-json (rf 1 / %'lease.json'))
  ;<  held=(list held-key:arm)  bind:m  (held-keys 1)
  =/  mode=@t
    ?:  &(!=('' (gs:arm lj 'key')) !(gb:arm lj 'disabled'))  'lease'
    ?^  held  'proxy'
    'none'
  %^  send-json  eyre-id  200
  (balance-summary:arm our clean-v free doc.got mode now refreshed.got)
::  +serve-set-vendor: who this ship buys from. A fresh vendor is told
::  hello at once, which is what opens the account over there.
::
++  serve-set-vendor
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-op-vendor:arm jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  =/  txt=@t  ?~(p.got '' (scot %p u.p.got))
  ::  naming a vendor again takes back a delete still queued for it: the
  ::  owner chose to stay, and a late resend would delete the account
  ::  the hello below opens again
  ;<  cj=json  bind:m  (read-json (rf 1 / %'client.json'))
  =/  om=(map @t json)  =/(o=json (gj:arm cj 'ops') ?:(?=([%o *] o) p.o ~))
  ::  but not one already sent and unanswered: the client sent it once a
  ::  minute, and ames delivers every copy once the vendor is back, so
  ::  the vendor is named again once it answers, or the client gives up
  ::  on it after a day
  =/  waiting=?
    %+  lien  ~(tap by om)
    |=  [n=@t j=json]
    ?&  =(txt (gs:arm j 'vendor'))
        =('delete-account' (gs:arm (gj:arm j 'payload') 'op'))
        !(gb:arm j 'done')
    ==
  ?:  waiting
    (send-err eyre-id 409 'vendor: your account delete there is not answered yet; it is given up after a day')
  =/  undo=(list @t)
    %+  murn  ~(tap by om)
    |=  [n=@t j=json]
    ?.  &(=(txt (gs:arm j 'vendor')) =('delete-account' (gs:arm (gj:arm j 'payload') 'op')))  ~
    `n
  ;<  ~  bind:m
    |-  ?~  undo  (pure:(fiber:fiber:nexus ,~) ~)
    ;<  ~  bind:(fiber:fiber:nexus ,~)
      (poke-writer 1 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+i.undo]]))
    $(undo t.undo)
  ;<  ~  bind:m
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'set-vendor'] ['ship' s+txt] ['reset' b+(gb:arm jon 'reset')]]))
  ;<  ~  bind:m
    ?~  p.got  (pure:(fiber:fiber:nexus ,~) ~)
    ;<  n=@t  bind:(fiber:fiber:nexus ,~)  fresh-nonce
    (queue-at n (en-inbox:arm [%hello ~]))
  ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&] ['abort' b+&] ['vendor' s+txt]]))
  ::  the first prod can reach the client before the writer has stored
  ::  the vendor, and a client that read no vendor goes back to sleep.
  ::  The second one finds it; abort carries the new vendor so it only
  ::  interrupts a wait still aimed at an old vendor.
  ;<  ~  bind:m  (nap ~s1)
  ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&] ['abort' b+&] ['vendor' s+txt]]))
  =/  is-def=?
    &(?=(^ p.got) =(default-vendor:arm u.p.got))
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ship' s+txt]
      ['default_vendor' s+default-vendor-cord:arm]
      ['vendor_is_default' b+is-def]
      ['ok' b+&]
  ==
::  +serve-my-keys: the keys this ship holds, never their secrets
::
++  serve-my-keys
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  held=(list held-key:arm)  bind:m  (held-keys 1)
  (send-json eyre-id 200 a+(turn held en-held-public:arm))
::  +serve-my-mint: ask the vendor for a key and wait for it. Thirty
::  seconds without one is 202 with the nonce, not a failure: the op is
::  still queued and the next pass will land it.
::
++  serve-my-mint
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  name=@t  (gs:arm jon 'name')
  ?:  |(=('' name) (gth (met 3 name) max-name:arm))
    (send-err eyre-id 400 'name: 1 to 200 bytes')
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (send-err eyre-id 409 'vendor: not set')
  ;<  *  bind:m  (ensure-default-hello 1)
  ;<  held=(list held-key:arm)  bind:m  (held-keys 1)
  =/  before=(set @t)  (sy (turn held |=(k=held-key:arm id.k)))
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m  (queue-at n (en-inbox:arm [%mint-key name n]))
  ;<  got=(unit held-key:arm)  bind:m  (await-key before 30)
  ?~  got
    %^  send-json  eyre-id  202
    (pairs:enjs:format ~[['pending' b+&] ['nonce' s+n]])
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['id' s+id.u.got]
      ['name' s+name.u.got]
      ['made' (en-time:arm made.u.got)]
      ['secret' s+(rap 3 id.u.got '.' secret.u.got ~)]
  ==
::  +await-key: a key id this ship did not hold a moment ago
::
++  await-key
  |=  [before=(set @t) left=@ud]
  =/  m  (fiber:fiber:nexus ,(unit held-key:arm))
  ^-  form:m
  ;<  held=(list held-key:arm)  bind:m  (held-keys 1)
  =/  fresh=(list held-key:arm)
    (skip held |=(k=held-key:arm (~(has in before) id.k)))
  ?^  fresh  (pure:m `i.fresh)
  ?:  =(0 left)  (pure:m ~)
  ::  a nudge every third second, so a pass that peeked a moment too
  ::  early is followed by one that does not
  ;<  ~  bind:m  (nudge left)
  ;<  ~  bind:m  (nap ~s1)
  (await-key before (dec left))
::  +nudge: prod the client every third second of a wait
::
++  nudge
  |=  left=@ud
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ?.  =(0 (mod left 3))  (pure:m ~)
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
  (prod-client (pairs:enjs:format ~[['peek' b+&] ['abort' b+&] ['vendor' s+(scot %p u.vendor)]]))
::  +serve-my-revoke: the vendor is told to revoke it and this ship
::  forgets it at once, so a key that is gone here is gone here even if
::  the vendor is down
::
++  serve-my-revoke
  |=  [eyre-id=@ta id=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  held=(list held-key:arm)  bind:m  (held-keys 1)
  ?.  (lien held |=(k=held-key:arm =(id.k `@t`id)))
    (send-err eyre-id 404 'no such key')
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m  (queue-at n (en-inbox:arm [%drop-key `@t`id]))
  ;<  ~  bind:m
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'forget-key'] ['id' s+`@t`id]]))
  (send-json eyre-id 200 (pairs:enjs:format ~[['id' s+`@t`id] ['ok' b+&]]))
::  +serve-my-checkout: ask the vendor to open a checkout and wait for
::  the url to show in the view. "wait": false answers 202 with the
::  nonce at once, for the page, which asks +serve-checkout-phase how
::  far it has got and says so; Talon sends no "wait" and waits here.
::
++  serve-my-checkout
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  rail=@t  (gs:arm jon 'rail')
  ?.  |(=('stripe' rail) =('btcpay' rail))
    (send-err eyre-id 400 'rail: stripe or btcpay')
  =/  plan=@t  (gs:arm jon 'plan')
  =/  amount=@ud  (gn:arm jon 'amount')
  ?:  &(=('' plan) =(0 amount))  (send-err eyre-id 400 'plan or amount required')
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (send-err eyre-id 409 'vendor: not set')
  ;<  *  bind:m  (ensure-default-hello 1)
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m  (queue-at n (en-inbox:arm [%checkout rail plan amount n]))
  ?:  &((has-key:arm jon 'wait') !(gb:arm jon 'wait'))
    %^  send-json  eyre-id  202
    (pairs:enjs:format ~[['pending' b+&] ['nonce' s+n]])
  ;<  got=(unit json)  bind:m  (await-checkout n 60)
  ?~  got
    %^  send-json  eyre-id  202
    (pairs:enjs:format ~[['pending' b+&] ['nonce' s+n]])
  ::  the vendor refused it, and the note says why. The customer route
  ::  is the only place that reason is ever seen as an error.
  =/  status=@t  (gs:arm u.got 'status')
  =/  note=@t  (gs:arm u.got 'note')
  ?:  ?|(=('refused' status) =('unavailable' status))
    (send-err eyre-id 502 ?:(=('' note) status note))
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['nonce' s+n]
      ['url' s+(gs:arm u.got 'url')]
      ['status' s+status]
  ==
::  +serve-my-cancel-checkout: ask the vendor to cancel a checkout this
::  ship has not paid. The view must hold it as pending; the vendor
::  decides from its own row and answers by rewriting it, so this waits
::  for the row's status or note to move. "wait": false answers 202 at
::  once, for the page, which reads the row through the phase route.
::
++  serve-my-cancel-checkout
  |=  [eyre-id=@ta n=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (send-err eyre-id 409 'vendor: not set')
  ;<  vw=json  bind:m  (read-json (rf 1 / %'view.json'))
  =/  row=json  (gj:arm (gj:arm vw 'checkouts') `@t`n)
  ?.  ?=([%o *] row)  (send-err eyre-id 404 'no such checkout')
  ?.  =('pending' (gs:arm row 'status'))  (send-err eyre-id 409 'checkout: not pending')
  ;<  q=@t  bind:m  fresh-nonce
  ;<  ~  bind:m  (queue-at q (en-inbox:arm [%cancel-checkout `@t`n]))
  ?:  &((has-key:arm jon 'wait') !(gb:arm jon 'wait'))
    (send-json eyre-id 202 (pairs:enjs:format ~[['pending' b+&]]))
  ;<  got=json  bind:m  (await-row-moved `@t`n row 30)
  ?:  =(got row)  (send-json eyre-id 202 (pairs:enjs:format ~[['pending' b+&]]))
  %^  send-json  eyre-id  200
  (pairs:enjs:format ~[['status' s+(gs:arm got 'status')] ['note' s+(gs:arm got 'note')]])
::  +await-row-moved: a checkout row's status or note changed in the
::  view, or thirty seconds gone; the row as it stands either way
::
++  await-row-moved
  |=  [n=@t was=json left=@ud]
  =/  m  (fiber:fiber:nexus ,json)
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / %'view.json'))
  =/  row=json  (gj:arm (gj:arm doc 'checkouts') n)
  ?:  ?|  !=((gs:arm row 'status') (gs:arm was 'status'))
          !=((gs:arm row 'note') (gs:arm was 'note'))
      ==
    (pure:m row)
  ?:  =(0 left)  (pure:m was)
  ;<  ~  bind:m  (nudge left)
  ;<  ~  bind:m  (nap ~s1)
  (await-row-moved n was (dec left))
::  +serve-checkout-phase: how far a checkout from +serve-my-checkout
::  has got. ?nudge=1 wakes the client, as +await-checkout does every
::  third second of its own wait.
::
++  serve-checkout-phase
  |=  [eyre-id=@ta n=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ~  bind:m
    ?.  =('1' (fall (get-key:kv:html-utils 'nudge' args) ''))
      (pure:(fiber:fiber:nexus ,~) ~)
    (prod-client (pairs:enjs:format ~[['peek' b+&]]))
  ;<  vw=json  bind:m  (read-json (rf 1 / %'view.json'))
  ;<  cj=json  bind:m  (read-json (rf 1 / %'client.json'))
  (send-json eyre-id 200 (checkout-phase:arm vw cj `@t`n))
::  +serve-my-cancel: the customer asks its vendor to stop the
::  subscription renewing. The vendor answers in the view, so this is a
::  202 and nothing more.
::
++  serve-my-cancel
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (send-err eyre-id 409 'vendor: not set')
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m  (queue-at n (en-inbox:arm [%cancel-subscription ~]))
  (send-json eyre-id 202 (pairs:enjs:format ~[['queued' b+&]]))
::  +serve-delete-account: the person deletes its account on the
::  vendor. The op is queued naming the vendor itself, and the route
::  waits thirty seconds for the vendor's tombstone. Deleted: everything
::  about the vendor is forgotten here first, then 200. Refused:
::  nothing is forgotten, 502 with the vendor's reason. No answer yet:
::  forgotten all the same, 202 with the nonce, and the client keeps
::  sending the op until the vendor answers, restarts and all.
::
++  serve-delete-account
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (send-err eyre-id 409 'vendor: not set')
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'note-op']
        ['nonce' s+n]
        ['payload' (en-inbox:arm [%delete-account n])]
        ['sent' b+|]
        ['vendor' s+(scot %p u.vendor)]
    ==
  ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
  ;<  got=(unit json)  bind:m  (await-answer n 30)
  ?:  &(?=(^ got) !(gb:arm u.got 'deleted'))
    ;<  ~  bind:m
      (poke-writer 1 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+n]]))
    (send-err eyre-id 502 (gs:arm u.got 'why'))
  ;<  ~  bind:m  (poke-writer 1 (pairs:enjs:format ~[['op' s+'forget-vendor']]))
  ;<  ~  bind:m
    ?~  got  (pure:(fiber:fiber:nexus ,~) ~)
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'drop-op'] ['nonce' s+n]]))
  ::  the writer applies the forget after this fiber has moved on, and
  ::  the next read of the account must not find the vendor. The client
  ::  is prodded once more so it wakes without a vendor and keeps the
  ::  delete op on its one minute cadence.
  ;<  ~  bind:m  (await-forgotten 20)
  ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
  ?~  got
    (send-json eyre-id 202 (pairs:enjs:format ~[['queued' b+&] ['nonce' s+n]]))
  (send-json eyre-id 200 (pairs:enjs:format ~[['deleted' b+&]]))
::  +await-answer: the delete op's row answered, or thirty seconds gone
::
++  await-answer
  |=  [n=@t left=@ud]
  =/  m  (fiber:fiber:nexus ,(unit json))
  ^-  form:m
  ;<  cj=json  bind:m  (read-json (rf 1 / %'client.json'))
  =/  row=json  (gj:arm (gj:arm cj 'ops') n)
  ?:  (gb:arm row 'done')  (pure:m `row)
  ?:  =(0 left)  (pure:m ~)
  ;<  ~  bind:m  (nudge left)
  ;<  ~  bind:m  (nap ~s1)
  (await-answer n (dec left))
++  await-forgotten
  |=  left=@ud
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vj=json  bind:m  (read-json (rf 1 / %'vendor.json'))
  ?:  =('' (resolve-vendor-cord:arm vj))  (pure:m ~)
  ?:  =(0 left)  (pure:m ~)
  ;<  ~  bind:m  (nap (div ~s1 4))
  (await-forgotten (dec left))
++  await-checkout
  |=  [n=@t left=@ud]
  =/  m  (fiber:fiber:nexus ,(unit json))
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / %'view.json'))
  =/  row=json  (gj:arm (gj:arm doc 'checkouts') n)
  ?:  ?=([%o *] row)  (pure:m `row)
  ?:  =(0 left)  (pure:m ~)
  ;<  ~  bind:m
    ?.  &(=(0 (mod left 12)) (lth left 55))  (pure:(fiber:fiber:nexus ,~) ~)
    ;<  vendor=(unit @p)  bind:(fiber:fiber:nexus ,~)  (vendor-of 1)
    ?~  vendor  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
    (prod-client (pairs:enjs:format ~[['peek' b+&] ['abort' b+&] ['vendor' s+(scot %p u.vendor)]]))
  ;<  ~  bind:m  (nap (div ~s1 2))
  (await-checkout n (dec left))
::  +vendor-catalog: the vendor's public catalog, read live. Our own
::  ship is read locally; another ship is peeked, which needs the
::  vendor to have granted /public a peek on that file.
::
++  vendor-catalog
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,(unit json))
  ^-  form:m
  ;<  our=@p  bind:m  get-our:io
  ;<  vendor=(unit @p)  bind:m  (vendor-of up)
  ?:  ?|(?=(~ vendor) =(u.vendor our))
    ;<  jon=json  bind:m  (read-json (rf up / %'catalog-public.json'))
    (pure:m `jon)
  =/  road=road:tarball  [%& %& armillary-instance:arm %'catalog-public.json']
  ;<  vw=(unit view:nexus)  bind:m  (peek-remote-wait u.vendor road)
  ?.  ?=([~ %file *] vw)  (pure:m ~)
  (pure:m (sang-json sang.u.vw))
::  +free-here: this ship is its own vendor and own_free is on, so its
::  own calls cost nothing and an app should not wait on a balance
::
++  free-here
  |=  up=@ud
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  s=settings:arm  bind:m  (settings-of up)
  ;<  our=@p  bind:m  get-our:io
  ;<  vendor=(unit @p)  bind:m  (vendor-of up)
  (pure:m &(own-free.s =(`our vendor)))
::  +serve-inference: the whole of Talon's integration. The newest key
::  this ship holds, the vendor's proxy base and what it sells.
::
++  serve-inference
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ::  a lease beats the proxy while it can spend. A disabled one falls
  ::  back to the proxy, which answers 402 with a line a person can
  ::  read, so a client keeps its one code path.
  ;<  lj=json  bind:m  (read-json (rf 1 / %'lease.json'))
  =/  leased=@t  (gs:arm lj 'key')
  ;<  doc=json  bind:m  (read-json (rf 1 / %'view.json'))
  ;<  held=(list held-key:arm)  bind:m  (held-keys 1)
  ;<  free=?  bind:m  (free-here 1)
  ?:  &(!=('' leased) !(gb:arm lj 'disabled'))
    %^  send-json  eyre-id  200
    %^  with-suggested  [doc free]  held
    %-  inference-json:arm
    :*  'lease'
        (gs:arm lj 'base_url')
        leased
        (strings:arm (ga:arm lj 'models'))
    ==
  ?~  held  (send-err eyre-id 404 'no key yet')
  =/  newest=held-key:arm
    %+  roll  `(list held-key:arm)`t.held
    |=  [k=held-key:arm best=_i.held]
    ?:((gth made.k made.best) k best)
  =/  base=@t  (rap 3 (public-url-of doc) '/apps/armillary/v1' ~)
  ;<  models=(list @t)  bind:m
    ?:  free
      ;<  own-cat=(list model-row:arm)  bind:(fiber:fiber:nexus ,(list @t))  (catalog-of 1)
      ;<  pm=(map @t provider:arm)  bind:(fiber:fiber:nexus ,(list @t))  (providers-of 1)
      %-  pure:(fiber:fiber:nexus ,(list @t))
      %+  murn  own-cat
      |=  r=model-row:arm
      ?:  |(!enabled.r (is-transcription:arm r) !(~(has by pm) provider.r))  ~
      `id.r
    ;<  cat=(unit json)  bind:(fiber:fiber:nexus ,(list @t))  (vendor-catalog 1)
    %-  pure:(fiber:fiber:nexus ,(list @t))
    ?.  ?=([~ %a *] cat)  ~
    %+  murn  p.u.cat
    |=  j=json
    ^-  (unit @t)
    ?:  (lien (strings:arm (ga:arm j 'tags')) |=(t=@t =('transcription' t)))  ~
    `(gs:arm j 'id')
  =/  key=@t  (rap 3 id.newest '.' secret.newest ~)
  (send-json eyre-id 200 (with-suggested [doc free] held (inference-json:arm 'proxy' base key models)))
::  +with-suggested: an inference answer with the vendor's suggested
::  models from the view (rev 0 and nothing before any arrive) and where
::  to search: the vendor's Brave proxy with this ship's newest armillary
::  key, which a lease does not replace. free says this ship's own calls
::  cost nothing (+free-here), so an app does not gate on a balance.
::
++  with-suggested
  |=  [[doc=json free=?] held=(list held-key:arm) inf=json]
  ^-  json
  ?.  ?=([%o *] inf)  inf
  =/  sug=json  (gj:arm doc 'suggested')
  =?  sug  !?=([%o *] (gj:arm sug 'tiers'))  (en-suggestion:arm (gn:arm sug 'rev') [~ ~])
  [%o (~(gas by p.inf) ~[['suggested' sug] ['search' (search-of doc held)] ['free' b+free]])]
::  +search-of: the vendor's Brave proxy and the key an app sends it, or
::  an empty object while this ship holds no armillary key or the vendor
::  has no Brave key
::
++  search-of
  |=  [doc=json held=(list held-key:arm)]
  ^-  json
  ?~  held  [%o ~]
  ?.  =(b+& (gj:arm doc 'search_offered'))  [%o ~]
  =/  newest=held-key:arm
    %+  roll  `(list held-key:arm)`t.held
    |=([k=held-key:arm best=_i.held] ?:((gth made.k made.best) k best))
  %-  pairs:enjs:format
  :~  ['url' s+(rap 3 (public-url-of doc) '/apps/armillary/brave' ~)]
      ['key' s+(rap 3 id.newest '.' secret.newest ~)]
  ==
::  +serve-take-lease: ask the vendor for a lease and wait for the
::  answer to show in the view. The ship's own view carries the key,
::  and the caller here is this ship's owner or a client on the
::  owner's cookie, so the route answers it.
::
++  serve-take-lease
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (send-err eyre-id 409 'vendor: not set')
  ;<  *  bind:m  (ensure-default-hello 1)
  ;<  before=json  bind:m  (read-json (rf 1 / %'view.json'))
  ::  a lease asked for again clears the mark a drop left, or the next
  ::  peek would throw the fresh key away
  ;<  ~  bind:m
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'store-lease'] ['lease' ~]]))
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m  (queue-at n (en-inbox:arm [%lease ~]))
  ;<  doc=json  bind:m  (await-lease (gn:arm before 'rev') (gs:arm before 'lease_error') 30)
  =/  lease=json  (gj:arm doc 'lease')
  =/  why=@t  (gs:arm doc 'lease_error')
  ?:  ?=([%o *] lease)  (send-json eyre-id 200 lease)
  ?:  =('not offered' why)  (send-err eyre-id 404 'no lease for this account')
  ?:  =('' why)
    %^  send-json  eyre-id  202
    (pairs:enjs:format ~[['pending' b+&] ['nonce' s+n]])
  (send-err eyre-id 502 why)
::  +await-lease: the answer to a lease op, or thirty seconds. A view
::  that moved is the answer only when it holds a lease or an error
::  other than the one before: the vendor's nudges bring views written
::  for other reasons, and one from before the op still says why the
::  last lease went.
::
++  await-lease
  |=  [was=@ud why=@t left=@ud]
  =/  m  (fiber:fiber:nexus ,json)
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf 1 / %'view.json'))
  ?:  ?&  !=(was (gn:arm doc 'rev'))
          |(?=([%o *] (gj:arm doc 'lease')) !=(why (gs:arm doc 'lease_error')))
      ==
    (pure:m doc)
  ?:  =(0 left)  (pure:m doc)
  ;<  ~  bind:m  (nudge left)
  ;<  ~  bind:m  (nap ~s1)
  (await-lease was why (dec left))
::  +serve-give-lease: give the lease back. This ship forgets the key
::  at once, so a key that is gone here is gone here even if the vendor
::  is down; the vendor deletes it upstream when the op lands.
::
++  serve-give-lease
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (send-err eyre-id 409 'vendor: not set')
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m  (queue-at n (en-inbox:arm [%drop-lease ~]))
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'store-lease']
        ['lease' (pairs:enjs:format ~[['dropped' b+&]])]
    ==
  (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&]]))
::  ==  the stub checkout, public
::
::  +safe-nonce: a nonce as it may appear in a URL and in HTML. Only
::  these characters, so nothing that reaches the page has to be
::  escaped on the way out.
::
++  safe-nonce
  |=  t=@t
  ^-  ?
  =/  tap=tape  (trip t)
  ?:  ?|(?=(~ tap) (gth (lent tap) 64))  |
  %+  levy  `tape`tap
  |=  c=@t
  ^-  ?
  ?|  &((gte c 'a') (lte c 'z'))
      &((gte c 'A') (lte c 'Z'))
      &((gte c '0') (lte c '9'))
      =('-' c)
      =('_' c)
      =('.' c)
  ==
::  +serve-pay-page: the browser page a stub checkout URL opens. Public:
::  the ship paying has no login here. Nothing is written by the GET.
::
++  serve-pay-page
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  raw=@t  (fall (get-key:kv:html-utils 'ship' args) '')
  =/  nonce=@t  (fall (get-key:kv:html-utils 'nonce' args) '')
  =/  who=(unit @p)  (slaw %p raw)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ?.  (safe-nonce nonce)  (send-err eyre-id 400 'nonce: 1 to 64 bytes')
  =/  ship=@t  (scot %p u.who)
  =/  parts=(list @t)
    :~  '<!doctype html><html lang="en"><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width, initial-scale=1">'
        '<title>armillary checkout</title></head><body>'
        '<h1>Stub checkout</h1>'
        '<p>Account <code>'
        ship
        '</code>, order <code>'
        nonce
        '</code>.</p>'
        '<p>This vendor is in stub mode. No money moves: paying credits the account so the whole loop can be run without a rail.</p>'
        '<form method="post" action="/apps/armillary/pay/stub?ship='
        ship
        '&amp;nonce='
        nonce
        '"><button type="submit">Pay</button></form>'
        '</body></html>'
    ==
  =/  heads  ~[['content-type' 'text/html; charset=utf-8'] ['cache-control' 'no-store']]
  (send-simple:srv eyre-id [[200 heads] `(as-octs:mimes:html (rap 3 parts))])
::  +serve-pay-stub: the button. In stub mode it credits the checkout's
::  amount and marks the row paid; the credit op dedupes on the ref, so
::  two clicks are one credit.
::
++  serve-pay-stub
  |=  [eyre-id=@ta args=quay:eyre jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  qship=@t  (fall (get-key:kv:html-utils 'ship' args) '')
  =/  raw=@t  ?:(=('' qship) (gs:arm jon 'ship') qship)
  =/  qnonce=@t  (fall (get-key:kv:html-utils 'nonce' args) '')
  =/  nonce=@t  ?:(=('' qnonce) (gs:arm jon 'nonce') qnonce)
  =/  who=(unit @p)  (slaw %p raw)
  ?~  who  (send-err eyre-id 400 'ship: not an @p')
  ?.  (safe-nonce nonce)  (send-err eyre-id 400 'nonce: 1 to 64 bytes')
  ;<  sj=json  bind:m  (read-json (rf 1 / %'settings.json'))
  ?:  =('live' (gs:arm sj 'mode'))  (send-err eyre-id 403 'stub mode only')
  ::  and only for this ship's own account, so a checkout another ship
  ::  opened before stub_open went off still credits nothing
  ;<  our=@p  bind:m  get-our:io
  ?:  &(!=(u.who our) !(gb:arm sj 'stub_open'))
    (send-err eyre-id 403 'stub mode credits this ship alone')
  ;<  cj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'checkouts.json'))
  =/  cm=(map @t json)  ?:(?=([%o *] cj) p.cj ~)
  =/  row=(unit json)  (~(get by cm) nonce)
  ?~  row  (send-err eyre-id 404 'no such checkout')
  ?:  =('cancelled' (gs:arm u.row 'status'))  (send-err eyre-id 409 'checkout: cancelled')
  =/  ship=@t  (scot %p u.who)
  =/  amount=@ud  (gn:arm u.row 'amount')
  ::  plans arrive in phase 3, so a plan checkout in stub mode is worth
  ::  ten dollars and nothing turns on the number
  =/  credit=@ud  ?:(=(0 amount) 10.000.000 amount)
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'credit']
        ['ship' s+ship]
        ['amount' (en-num:arm credit)]
        ['rail' s+'stub']
        ['ref' s+(rap 3 'stub-' nonce ~)]
        ['note' s+'stub checkout']
    ==
  ;<  ~  bind:m  (prod-tick-lease u.who)
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'set-checkout']
        ['ship' s+ship]
        ['nonce' s+nonce]
        ['rail' s+(gs:arm u.row 'rail')]
        ['plan' s+(gs:arm u.row 'plan')]
        ['amount' (en-num:arm amount)]
        ['url' s+(gs:arm u.row 'url')]
        ['sid' s+(gs:arm u.row 'sid')]
        ['expires' s+(gs:arm u.row 'expires')]
        ['status' s+'paid']
        ['note' s+'']
    ==
  =/  heads  ~[['content-type' 'text/plain; charset=utf-8'] ['cache-control' 'no-store']]
  (send-simple:srv eyre-id [[200 heads] `(as-octs:mimes:html 'paid')])
::  ==  verifying a Stripe payment
::
::    Two routes reach the same two arms: the webhook, which Stripe calls
::    when it can, and the return page, which the person's own browser
::    loads on the way back. Either one credits; whichever is second
::    finds the ref already recorded and credits nothing. The body of a
::    webhook is read for the event type and the object id and for
::    nothing else: the amount, the ship and the state all come from
::    reading the object back from Stripe.
::
::  +poke-note: one line in the audit ring, through the writer
::
++  poke-note
  |=  [up=@ud what=@t ok=? why=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  %-  pairs:enjs:format
  :~  ['op' s+'note']
      ['what' s+what]
      ['ok' b+ok]
      ['why' s+why]
  ==
::  +poke-note-money: the same ring row with the ship it moved money on
::  and how much, which is what a dispute leaves behind
::
++  poke-note-money
  |=  [up=@ud what=@t ok=? why=@t who=@t amount=@sd]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  %-  pairs:enjs:format
  :~  ['op' s+'note']
      ['what' s+what]
      ['ok' b+ok]
      ['why' s+why]
      ['ship' s+who]
      ['amount' (en-sd:arm amount)]
  ==
::  +checkout-by-sid: the checkout row a session id belongs to. The row
::  is written before the url is answered, so a session with no row here
::  is one this ship never made.
::
++  checkout-by-sid
  |=  [cj=json sid=@t]
  ^-  (unit [nonce=@t row=json])
  ?:  =('' sid)  ~
  =/  cm=(map @t json)  ?:(?=([%o *] cj) p.cj ~)
  =/  hits=(list [@t json])
    (skim ~(tap by cm) |=([n=@t j=json] =(sid (gs:arm j 'sid'))))
  ?~(hits ~ `i.hits)
::  +mark-checkout: the checkout row, with its status moved and every
::  other field as it was. set-checkout replaces the row whole, so a
::  status update has to carry the stored url and sid back with it or
::  they would be dropped.
::
++  mark-checkout
  |=  [who=@p nonce=@t row=json status=@t intent=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ::  a blank intent keeps the stored one: only a Stripe session that
  ::  reached a PaymentIntent has one to give
  =/  pi=@t  ?:(=('' intent) (gs:arm row 'intent') intent)
  ?:  ?&(=(status (gs:arm row 'status')) =(pi (gs:arm row 'intent')))
    (pure:m ~)
  ::  a cancelled row stays cancelled when the rail's own event says the
  ::  invoice expired or went invalid, which the cancel itself caused; a
  ::  payment that lands on it anyway still shows
  ?:  ?&  =('cancelled' (gs:arm row 'status'))
          |(=('expired' status) =('invalid' status))
      ==
    (pure:m ~)
  %+  poke-writer  1
  %-  pairs:enjs:format
  :~  ['op' s+'set-checkout']
      ['ship' s+(scot %p who)]
      ['nonce' s+nonce]
      ['rail' s+(gs:arm row 'rail')]
      ['plan' s+(gs:arm row 'plan')]
      ['amount' (gj:arm row 'amount')]
      ['url' s+(gs:arm row 'url')]
      ['sid' s+(gs:arm row 'sid')]
      ['intent' s+pi]
      ['expires' s+(gs:arm row 'expires')]
      ['status' s+status]
      ['note' s+'']
  ==
::  +mark-paid: the money arrived. The PaymentIntent lands on the row
::  here, since a dispute months later is found by nothing else.
::
++  mark-paid
  |=  [who=@p nonce=@t row=json intent=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (mark-checkout who nonce row 'paid' intent)
::  +credit-session: read a Checkout Session back from Stripe and credit
::  what it says was paid. A cent is ten thousand microdollars.
::
++  credit-session
  |=  sid=@t
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?.  (id-ok:arm sid)  (pure:m [| 'sid: not a Stripe id'])
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ?:  =('' stripe-key.s)  (pure:m [| 'stripe_key: not set'])
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (session-request:astripe stripe-url.s stripe-key.s sid))
  ?.  (two-xx status.res)  (pure:m [| (stripe-why status.res body.res)])
  =/  got  (read-session:astripe body.res)
  ?~  got  (pure:m [| 'stripe answered no session'])
  ?.  paid.u.got  (pure:m [| 'not paid yet'])
  =/  who=(unit @p)  (slaw %p ship.u.got)
  ?~  who  (pure:m [| 'ship: not an @p'])
  ;<  ok=?  bind:m  (seen-over-ames 1 u.who)
  ?.  ok  (pure:m [| 'ship: never spoke to us over ames'])
  ;<  cj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'checkouts.json'))
  =/  hit=(unit [nonce=@t row=json])  (checkout-by-sid cj id.u.got)
  ?~  hit  (pure:m [| 'unknown session'])
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 1 u.who)
  ::  the row already paid is credited too: the ledger ref alone was
  ::  the guard, and compaction once folded old credits away with it
  =/  already=?  |((has-ref rows id.u.got) =('paid' (gs:arm row.u.hit 'status')))
  ::  a subscription's every period, the first too, is credited by its
  ::  invoice at the plan's credit; crediting the session as well gave
  ::  the first month twice
  =/  subs=?  =('subscription' mode.u.got)
  ;<  ~  bind:m
    ?:  |(already subs)  (pure:(fiber:fiber:nexus ,~) ~)
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'credit']
        ['ship' s+(scot %p u.who)]
        ['amount' (en-num:arm (mul subtotal.u.got 10.000))]
        ['rail' s+'stripe']
        ['ref' s+id.u.got]
        ['note' s+'stripe checkout']
    ==
  ;<  ~  bind:m
    ?:  |(already subs)  (pure:(fiber:fiber:nexus ,~) ~)
    (prod-tick-lease u.who)
  ::  a subscription session is also where the Stripe ids first arrive.
  ::  renews is unknown until the first invoice says so.
  ;<  ~  bind:m
    ?.  =('subscription' mode.u.got)  (pure:(fiber:fiber:nexus ,~) ~)
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'set-subscription']
        ['ship' s+(scot %p u.who)]
        ['customer' s+customer.u.got]
        ['subscription' s+subscription.u.got]
        ['plan' s+(gs:arm row.u.hit 'plan')]
    ==
  ::  a subscription's payments are its invoices' (+credit-invoice), so
  ::  its session's row names none, and a dispute finds the invoice
  ;<  ~  bind:m  (mark-paid u.who nonce.u.hit row.u.hit ?:(subs '' intent.u.got))
  (pure:m [& ?:(already 'already recorded' '')])
::  +credit-invoice: a subscription renewed. The plan says what to
::  credit, and the invoice says when the next period ends.
::
++  credit-invoice
  |=  iid=@t
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?.  (id-ok:arm iid)  (pure:m [| 'invoice: not a Stripe id'])
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ?:  =('' stripe-key.s)  (pure:m [| 'stripe_key: not set'])
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (invoice-request:astripe stripe-url.s stripe-key.s iid &))
  ::  an API older than 2025-03 refuses the payments expand, and holds
  ::  the PaymentIntent on the invoice itself
  ;<  res=[status=@ud body=@t]  bind:m
    ?.  =(400 status.res)  (pure:(fiber:fiber:nexus ,[status=@ud body=@t]) res)
    (fetch (invoice-request:astripe stripe-url.s stripe-key.s iid |))
  ?.  (two-xx status.res)  (pure:m [| (stripe-why status.res body.res)])
  =/  got  (read-invoice:astripe body.res)
  ?~  got  (pure:m [| 'stripe answered no invoice'])
  ?.  paid.u.got  (pure:m [| 'not paid yet'])
  ::  Managed Payments raises an invoice for every payment, top-ups
  ::  included. One with no subscription behind it was credited by its
  ::  session already and is nothing to do, not a refusal.
  ?:  =('' subscription.u.got)  (pure:m [& 'not a subscription invoice'])
  ?:  =('' customer.u.got)  (pure:m [| 'no customer on the invoice'])
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts 1)
  =/  hits=(list [=account:arm keys=@ud])
    %+  skim  all
    |=  [a=account:arm keys=@ud]
    ^-  ?
    =(stripe-customer.a customer.u.got)
  ?~  hits  (pure:m [| 'no account on that customer'])
  =/  a=account:arm  account.i.hits
  ?~  seen.a  (pure:m [| 'ship: never spoke to us over ames'])
  ;<  plans=(list plan:arm)  bind:m  (plans-of 1)
  =/  byp=(unit plan:arm)  (plan-by-price:arm plans price.u.got)
  =/  p=(unit plan:arm)  ?^(byp byp (find-plan:arm plans plan.a))
  ?~  p  (pure:m [| 'no plan on that price'])
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 1 ship.a)
  =/  already=?  (has-ref rows id.u.got)
  ;<  ~  bind:m
    ?:  already  (pure:(fiber:fiber:nexus ,~) ~)
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'credit']
        ['ship' s+(scot %p ship.a)]
        ['amount' (en-num:arm credit.u.p)]
        ['rail' s+'stripe']
        ['ref' s+id.u.got]
        ['note' s+'stripe subscription']
    ==
  ;<  ~  bind:m  ?:(already (pure:(fiber:fiber:nexus ,~) ~) (prod-tick-lease ship.a))
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'set-subscription']
        ['ship' s+(scot %p ship.a)]
        ['customer' s+customer.u.got]
        ['subscription' s+subscription.u.got]
        ['plan' s+id.u.p]
        ['renews' (en-time:arm (from-unix:arm period-end.u.got))]
    ==
  ::  the invoice's payment is a checkout row of its own, keyed by the
  ::  invoice, so a dispute or a refund on any period finds its credit
  ;<  now=@da  bind:m  get-time:io
  =/  row=json
    %-  pairs:enjs:format
    :~  ['rail' s+'stripe']
        ['plan' s+id.u.p]
        ['amount' (en-num:arm price.u.p)]
        ['url' s+'']
        ['sid' s+id.u.got]
        ['expires' (en-time:arm now)]
        ['status' s+'']
    ==
  ;<  ~  bind:m  (mark-paid ship.a id.u.got row intent.u.got)
  (pure:m [& ?:(already 'already recorded' '')])
::  +drop-subscription: Stripe says the subscription is gone. The
::  account it belongs to is the one holding that id.
::
++  drop-subscription
  |=  sub=@t
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?:  =('' sub)  (pure:m [| 'no subscription id'])
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts 1)
  =/  hits=(list [=account:arm keys=@ud])
    %+  skim  all
    |=  [a=account:arm keys=@ud]
    ^-  ?
    =(stripe-subscription.a sub)
  ::  a deleted ship's subscription going is the deletion's own doing
  ?~  hits  (pure:m [& 'no account on that subscription'])
  =/  op=json
    %-  pairs:enjs:format
    :~  ['op' s+'clear-subscription']
        ['ship' s+(scot %p ship.account.i.hits)]
    ==
  ;<  ~  bind:m  (poke-writer 1 op)
  (pure:m [& ''])
::  +fail-session: a payment method that settles later and then did
::  not. Nothing on the ledger moves, since nothing was ever credited:
::  the row says failed so the customer sees why its url went nowhere.
::
++  fail-session
  |=  sid=@t
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?.  (id-ok:arm sid)  (pure:m [| 'sid: not a Stripe id'])
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ?:  =('' stripe-key.s)  (pure:m [| 'stripe_key: not set'])
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (session-request:astripe stripe-url.s stripe-key.s sid))
  ?.  (two-xx status.res)  (pure:m [| (stripe-why status.res body.res)])
  =/  got  (read-session:astripe body.res)
  ?~  got  (pure:m [| 'stripe answered no session'])
  =/  who=(unit @p)  (slaw %p ship.u.got)
  ?~  who  (pure:m [| 'ship: not an @p'])
  ;<  cj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'checkouts.json'))
  =/  hit=(unit [nonce=@t row=json])  (checkout-by-sid cj id.u.got)
  ?~  hit  (pure:m [| 'unknown session'])
  ;<  ~  bind:m  (mark-checkout u.who nonce.u.hit row.u.hit 'failed' '')
  (pure:m [& ''])
::  +checkout-by-intent: the account and the checkout row a Stripe
::  PaymentIntent belongs to. A dispute names no ship and no session,
::  only the payment, so the row that kept the intent is the only way
::  back to whose money this was.
::
++  checkout-by-intent
  |=  [up=@ud intent=@t]
  =/  m  (fiber:fiber:nexus ,(unit [who=@p nonce=@t row=json]))
  ^-  form:m
  ?:  =('' intent)  (pure:m ~)
  ;<  all=(list [=account:arm keys=@ud])  bind:m  (all-accounts up)
  (intent-each up (turn all |=([a=account:arm n=@ud] ship.a)) intent)
::  +intent-each: the walk, by arm name: a $ with arguments inside a
::  ;< continuation cannot find the trap
::
++  intent-each
  |=  [up=@ud ships=(list @p) intent=@t]
  =/  m  (fiber:fiber:nexus ,(unit [who=@p nonce=@t row=json]))
  ^-  form:m
  ?~  ships  (pure:m ~)
  ;<  cj=json  bind:m  (read-json (rf up (acct-dir i.ships) %'checkouts.json'))
  =/  cm=(map @t json)  ?:(?=([%o *] cj) p.cj ~)
  =/  hits=(list [@t json])
    (skim ~(tap by cm) |=([n=@t j=json] =(intent (gs:arm j 'intent'))))
  ?^  hits  (pure:m `[i.ships i.hits])
  (intent-each up t.ships intent)
::  +take-dispute: the customer told its bank the charge was not its
::  own. The money is gone from us whatever we do next, so the credit
::  comes back off the ledger at once and the lease is recapped to the
::  balance that is left.
::
::    A balance below zero blocks the proxy and the lease until a
::    top-up covers it. That is the intent: the credit was spent, the
::    money was taken back, and the customer is told so by the 402.
::
++  take-dispute
  |=  id=@t
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?.  (id-ok:arm id)  (pure:m [| 'dispute: not a Stripe id'])
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ?:  =('' stripe-key.s)  (pure:m [| 'stripe_key: not set'])
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (dispute-request:astripe stripe-url.s stripe-key.s id))
  ?.  (two-xx status.res)  (pure:m [| (stripe-why status.res body.res)])
  =/  got  (read-dispute:astripe body.res)
  ?~  got  (pure:m [| 'stripe answered no dispute'])
  ?.  =(id id.u.got)  (pure:m [| 'stripe answered for another dispute'])
  ;<  hit=(unit [who=@p nonce=@t row=json])  bind:m
    (checkout-by-intent 1 intent.u.got)
  ?~  hit  (pure:m [| 'unknown payment'])
  ::  what the payment charged, so the credit comes back in proportion
  ::  to what the dispute takes: its amount carries the tax, which was
  ::  never credited. Unread, the dispute's own amount is taken, never
  ::  past the credit.
  ;<  paid=@ud  bind:m  (charge-amount s charge.u.got)
  =/  sid=@t  (gs:arm row.u.hit 'sid')
  =/  txt=@t  (scot %p who.u.hit)
  =/  ref=@t  (rap 3 'dispute-' sid '-' id.u.got ~)
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'take-back']
        ['ship' s+txt]
        ['payment' s+sid]
        ['source' s+ref]
        ['ref' s+ref]
        ['legacy' s+(rap 3 'dispute-' id.u.got ~)]
        ['back' (en-num:arm amount.u.got)]
        ['paid' (en-num:arm paid)]
        ['rail' s+'stripe']
        ['note' s+(rap 3 'dispute ' status.u.got ~)]
    ==
  ;<  *  bind:m  (reconcile 1 who.u.hit)
  ;<  ~  bind:m
    %^  poke-note-money  1  'stripe.dispute'
    [& (rap 3 id.u.got ' ' status.u.got ~) txt --0]
  (pure:m [& (rap 3 id.u.got ' ' status.u.got ~)])
::  +charge-amount: what a charge took, in cents, or 0 unread
::
++  charge-amount
  |=  [s=settings:arm id=@t]
  =/  m  (fiber:fiber:nexus ,@ud)
  ^-  form:m
  ?.  (id-ok:arm id)  (pure:m 0)
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (charge-request:astripe stripe-url.s stripe-key.s id))
  ?.  (two-xx status.res)  (pure:m 0)
  =/  got  (read-charge:astripe body.res)
  ?~  got  (pure:m 0)
  ?.  =(id id.u.got)  (pure:m 0)
  (pure:m amount.u.got)
::  +credited-for: what a credit with this ref put on the ledger
::
++  credited-for
  |=  [rows=(list [name=@ta =row:arm]) ref=@t]
  ^-  (unit @ud)
  ?:  =('' ref)  ~
  =/  hit  (skim rows |=([* r=row:arm] &(?=(%credit kind.r) =(ref ref.r))))
  ?~  hit  ~
  `amount.row.i.hit
::  +take-refund: a refund made on Stripe takes back the credit it
::  undoes. amount_refunded runs up across partial refunds, so each
::  delivery takes back only what is new, and never past the credit.
::
++  take-refund
  |=  id=@t
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?.  (id-ok:arm id)  (pure:m [| 'charge: not a Stripe id'])
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ?:  =('' stripe-key.s)  (pure:m [| 'stripe_key: not set'])
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (charge-request:astripe stripe-url.s stripe-key.s id))
  ?.  (two-xx status.res)  (pure:m [| (stripe-why status.res body.res)])
  =/  got  (read-charge:astripe body.res)
  ?~  got  (pure:m [| 'stripe answered no charge'])
  ?.  =(id id.u.got)  (pure:m [| 'stripe answered for another charge'])
  ;<  hit=(unit [who=@p nonce=@t row=json])  bind:m
    (checkout-by-intent 1 intent.u.got)
  ?~  hit  (pure:m [| 'unknown payment'])
  =/  sid=@t  (gs:arm row.u.hit 'sid')
  =/  txt=@t  (scot %p who.u.hit)
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'take-back']
        ['ship' s+txt]
        ['payment' s+sid]
        ['source' s+(rap 3 'refund-' sid '-' ~)]
        ['ref' s+(rap 3 'refund-' sid '-' (crip (a-co:co refunded.u.got)) ~)]
        ['back' (en-num:arm refunded.u.got)]
        ['paid' (en-num:arm amount.u.got)]
        ['rail' s+'stripe']
        ['note' s+'refunded on stripe']
    ==
  ::  the lease is recapped to what is left, as after a dispute
  ;<  *  bind:m  (reconcile 1 who.u.hit)
  (pure:m [& ''])
::  +read-dispute-status: where a dispute ended up. Nothing moves on a
::  close: a dispute we won is credited back by the owner, by hand,
::  because only the owner knows the money really came back.
::
++  read-dispute-status
  |=  id=@t
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?.  (id-ok:arm id)  (pure:m [| 'dispute: not a Stripe id'])
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ?:  =('' stripe-key.s)  (pure:m [| 'stripe_key: not set'])
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch (dispute-request:astripe stripe-url.s stripe-key.s id))
  ?.  (two-xx status.res)  (pure:m [| (stripe-why status.res body.res)])
  =/  got  (read-dispute:astripe body.res)
  ?~  got  (pure:m [| 'stripe answered no dispute'])
  (pure:m [& (rap 3 id.u.got ' ' status.u.got ~)])
::  +serve-stripe-hook: the webhook, public and without a cookie. Every
::  case answers 200, even a failed read: Stripe retries a non-2xx, and
::  a retry storm against an upstream that is already unhappy helps
::  nobody. The one exception is a bad signature, which is a 400.
::
++  serve-stripe-hook
  |=  [eyre-id=@ta heads=header-list:http raw=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ;<  now=@da  bind:m  get-time:io
  =/  sig=@t  (fall (get-header:http 'stripe-signature' heads) '')
  ::  live mode checks the signature always. A stub secret may be blank
  ::  because the stub is on this machine and nothing else can reach it.
  ?:  ?&(?=(%live mode.s) =('' stripe-webhook-secret.s))
    =/  why=@t  'signature: no signing secret configured'
    ;<  ~  bind:m  (poke-note 1 'stripe.webhook' | why)
    (send-err eyre-id 400 why)
  =/  checked=?
    ?:  =('' stripe-webhook-secret.s)  &
    (verify-signature:astripe stripe-webhook-secret.s sig raw (unix-secs:arm now))
  ::  no note for a bad signature: anyone may post here, and a note each
  ::  would flush the audit ring
  ?.  checked  (send-err eyre-id 400 'signature')
  =/  ev=(unit [type=@t id=@t])  (event-of:astripe raw)
  ?~  ev  (send-ok eyre-id)
  =/  type=@t  type.u.ev
  ?:  ?|  =('checkout.session.completed' type)
          =('checkout.session.async_payment_succeeded' type)
      ==
    ;<  got=[ok=? why=@t]  bind:m  (credit-session id.u.ev)
    ;<  ~  bind:m  (poke-note 1 'stripe.webhook' ok.got why.got)
    (send-ok eyre-id)
  ?:  =('invoice.paid' type)
    ;<  got=[ok=? why=@t]  bind:m  (credit-invoice id.u.ev)
    ;<  ~  bind:m  (poke-note 1 'stripe.webhook' ok.got why.got)
    (send-ok eyre-id)
  ?:  =('checkout.session.async_payment_failed' type)
    ;<  got=[ok=? why=@t]  bind:m  (fail-session id.u.ev)
    ;<  ~  bind:m  (poke-note 1 'stripe.webhook' ok.got why.got)
    (send-ok eyre-id)
  ?:  =('customer.subscription.deleted' type)
    ;<  got=[ok=? why=@t]  bind:m  (drop-subscription id.u.ev)
    ;<  ~  bind:m  (poke-note 1 'stripe.webhook' ok.got why.got)
    (send-ok eyre-id)
  ::  a dispute that lands writes its own ring row, with the ship and
  ::  what came off its balance; only a failure is noted here
  ?:  =('charge.dispute.created' type)
    ;<  got=[ok=? why=@t]  bind:m  (take-dispute id.u.ev)
    ;<  ~  bind:m
      ?:  ok.got  (pure:(fiber:fiber:nexus ,~) ~)
      (poke-note 1 'stripe.dispute' | why.got)
    (send-ok eyre-id)
  ?:  =('charge.refunded' type)
    ;<  got=[ok=? why=@t]  bind:m  (take-refund id.u.ev)
    ;<  ~  bind:m  (poke-note 1 'stripe.refund' ok.got why.got)
    (send-ok eyre-id)
  ?:  =('charge.dispute.closed' type)
    ;<  got=[ok=? why=@t]  bind:m  (read-dispute-status id.u.ev)
    ;<  ~  bind:m  (poke-note 1 'stripe.dispute' ok.got why.got)
    (send-ok eyre-id)
  (send-ok eyre-id)
++  send-ok
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&]]))
::  +credit-btc-invoice: read an invoice back from BTCPay and do what
::  its status says. One arm serves the webhook and the return page, so
::  a customer whose webhook never arrived still gets credited by
::  coming back to the browser tab.
::
::    The invoice's own metadata names the ship. Nothing in the webhook
::    body and nothing in the return query decides whose money this is.
::
++  credit-btc-invoice
  |=  id=@t
  =/  m  (fiber:fiber:nexus ,[ok=? why=@t])
  ^-  form:m
  ?.  (id-ok:arm id)  (pure:m [| 'invoice: not a BTCPay id'])
  ;<  s=settings:arm  bind:m  (settings-of 1)
  =/  unset=?
    ?|  =('' btcpay-url.s)
        =('' btcpay-store.s)
        =('' btcpay-key.s)
    ==
  ?:  unset  (pure:m [| 'btcpay: not set'])
  ;<  res=[status=@ud body=@t]  bind:m
    %-  fetch
    (invoice-get-request:abtc btcpay-url.s btcpay-store.s btcpay-key.s id)
  ?.  (two-xx status.res)  (pure:m [| (btcpay-why status.res body.res)])
  =/  got  (read-invoice:abtc body.res)
  ?~  got  (pure:m [| 'btcpay answered no invoice'])
  =/  who=(unit @p)  (slaw %p ship.u.got)
  ?~  who  (pure:m [| 'ship: not an @p'])
  ;<  ok=?  bind:m  (seen-over-ames 1 u.who)
  ?.  ok  (pure:m [| 'ship: never spoke to us over ames'])
  ;<  cj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'checkouts.json'))
  =/  hit=(unit [nonce=@t row=json])  (checkout-by-sid cj id.u.got)
  ?~  hit  (pure:m [| 'unknown invoice'])
  =/  st=@t  status.u.got
  ::  seen on chain and not yet confirmed: the row says so and nothing
  ::  is credited until the store's confirmation count is met
  ?:  =('Processing' st)
    ;<  ~  bind:m  (mark-checkout u.who nonce.u.hit row.u.hit 'processing' '')
    (pure:m [& 'processing'])
  ?:  =('Expired' st)
    ;<  ~  bind:m  (mark-checkout u.who nonce.u.hit row.u.hit 'expired' '')
    (pure:m [& 'expired'])
  ?:  =('Invalid' st)
    ;<  ~  bind:m  (mark-checkout u.who nonce.u.hit row.u.hit 'invalid' '')
    (pure:m [& 'invalid'])
  ?.  (settled:abtc st)  (pure:m [| 'not settled yet'])
  =/  micro=(unit @ud)  (micro-of:abtc amount.u.got)
  ?~  micro  (pure:m [| 'amount: not a decimal'])
  ;<  rows=(list [name=@ta =row:arm])  bind:m  (ledger-of 1 u.who)
  =/  already=?  |((has-ref rows id.u.got) =('paid' (gs:arm row.u.hit 'status')))
  ;<  ~  bind:m
    ?:  already  (pure:(fiber:fiber:nexus ,~) ~)
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'credit']
        ['ship' s+(scot %p u.who)]
        ['amount' (en-num:arm u.micro)]
        ['rail' s+'btcpay']
        ['ref' s+id.u.got]
        ['note' s+'btcpay invoice']
    ==
  ;<  ~  bind:m  ?:(already (pure:(fiber:fiber:nexus ,~) ~) (prod-tick-lease u.who))
  ;<  ~  bind:m  (mark-paid u.who nonce.u.hit row.u.hit '')
  (pure:m [& ?:(already 'already recorded' '')])
::  +serve-btcpay-hook: the webhook, public and without a cookie. A bad
::  or missing signature is a 401; after that every case answers 200,
::  even a failed read, since BTCPay retries a non-2xx six times and a
::  retry storm against an upstream that is already unhappy helps
::  nobody.
::
++  serve-btcpay-hook
  |=  [eyre-id=@ta heads=header-list:http raw=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  s=settings:arm  bind:m  (settings-of 1)
  =/  sig=@t  (fall (get-header:http 'btcpay-sig' heads) '')
  ::  live mode checks the signature always, as the Stripe hook does
  ?:  ?&(?=(%live mode.s) =('' btcpay-webhook-secret.s))
    =/  why=@t  'signature: no signing secret configured'
    ;<  ~  bind:m  (poke-note 1 'btcpay.webhook' | why)
    (send-err eyre-id 400 why)
  =/  checked=?
    ?:  =('' btcpay-webhook-secret.s)  &
    (verify-sig:abtc btcpay-webhook-secret.s sig raw)
  ?.  checked  (send-err eyre-id 401 'signature')
  =/  ev=(unit [type=@t id=@t])  (event-of:abtc raw)
  ?~  ev  (send-ok eyre-id)
  =/  type=@t  type.u.ev
  ?:  ?|  =('InvoiceSettled' type)
          =('InvoiceProcessing' type)
          =('InvoiceExpired' type)
          =('InvoiceInvalid' type)
      ==
    ;<  got=[ok=? why=@t]  bind:m  (credit-btc-invoice id.u.ev)
    ;<  ~  bind:m  (poke-note 1 'btcpay.webhook' ok.got why.got)
    (send-ok eyre-id)
  (send-ok eyre-id)
::  +fill: one placeholder in a template, replaced once
::
++  fill
  |=  [tpl=@t key=@t val=@t]
  ^-  @t
  =/  t=tape  (trip tpl)
  =/  k=tape  (trip key)
  =/  at=(unit @ud)  (find k t)
  ?~  at  tpl
  =/  pre=@t  (crip (scag u.at t))
  =/  post=@t  (crip (slag (add u.at (lent k)) t))
  (rap 3 pre val post ~)
::  +send-return: the little page a browser lands on after paying. The
::  handler writes only its own fixed strings into it, so nothing here
::  needs escaping, and it reads no cookie and shows no balance.
::
++  send-return
  |=  [eyre-id=@ta state=@t detail=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  vw=view:nexus  bind:m  (peek:io (rf 1 / %'return.html') `[/ %mime])
  =/  got=(unit mime)
    ?.  ?=([%file *] vw)  ~
    (mole |.(!<(mime (need-vase:tarball sang.vw))))
  =/  tpl=@t
    ?~  got  '<!doctype html><html lang="en"><body><h1>{{state}}</h1><p>{{detail}}</p></body></html>'
    q.q.u.got
  =/  page=@t  (fill (fill tpl '{{state}}' state) '{{detail}}' detail)
  =/  heads  ~[['content-type' 'text/html; charset=utf-8'] ['cache-control' 'no-store']]
  (send-simple:srv eyre-id [[200 heads] `(as-octs:mimes:html page)])
::  +pending-text: what the return page says when nothing is confirmed
::
++  pending-text
  ^-  @t
  'We have not confirmed this payment yet. Give it a minute and reload.'
::  +serve-pay-return: where a rail sends the browser. On the card rail
::  the sid is the whole of it: the ship in the query is ignored, since
::  the session's own metadata is the only thing that says whose
::  account this is.
::
++  serve-pay-return
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  cancelled=@t  (fall (get-key:kv:html-utils 'cancelled' args) '')
  =/  sid=@t  (fall (get-key:kv:html-utils 'sid' args) '')
  =/  rail=@t  (fall (get-key:kv:html-utils 'rail' args) '')
  =/  nonce=@t  (fall (get-key:kv:html-utils 'nonce' args) '')
  =/  ship=@t  (fall (get-key:kv:html-utils 'ship' args) '')
  ?.  =('' cancelled)
    (send-return eyre-id 'Payment cancelled.' 'Go back to the app.')
  ?:  &(=('btcpay' rail) !=('' nonce))
    (serve-btc-return eyre-id ship nonce)
  ?:  =('' sid)  (send-return eyre-id 'Payment pending.' pending-text)
  ::  a public route: the session must be one of the named ship's own
  ::  checkouts before Stripe is asked anything, and only a credit is
  ::  noted, so a stranger can neither spend our Stripe calls nor flush
  ::  the audit ring
  =/  who=(unit @p)  (slaw %p ship)
  ?.  &(?=(^ who) (id-ok:arm sid))  (send-return eyre-id 'Payment pending.' pending-text)
  ;<  cj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'checkouts.json'))
  ?~  (checkout-by-sid cj sid)  (send-return eyre-id 'Payment pending.' pending-text)
  ;<  got=[ok=? why=@t]  bind:m  (credit-session sid)
  ;<  ~  bind:m
    ?.  &(ok.got =('' why.got))  (pure:(fiber:fiber:nexus ,~) ~)
    (poke-note 1 'stripe.return' ok.got why.got)
  ?:  ok.got
    %^  send-return  eyre-id  'Payment received.'
    'Your balance updates on your ship within a minute. You can close this tab.'
  =/  detail=@t
    ?:(=('' why.got) pending-text (rap 3 pending-text ' ' why.got ~))
  (send-return eyre-id 'Payment pending.' detail)
::  +serve-btc-return: where BTCPay sends the browser. An invoice id is
::  not in the redirect, so the nonce finds the row and the row holds
::  the id. This is the one place the ship in the query is used, and
::  only to find the row: the invoice's metadata is what credits.
::
++  serve-btc-return
  |=  [eyre-id=@ta ship=@t nonce=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  who=(unit @p)  (slaw %p ship)
  ?~  who  (send-return eyre-id 'Payment pending.' pending-text)
  ;<  cj=json  bind:m  (read-json (rf 1 (acct-dir u.who) %'checkouts.json'))
  =/  cm=(map @t json)  ?:(?=([%o *] cj) p.cj ~)
  =/  row=(unit json)  (~(get by cm) nonce)
  ?~  row  (send-return eyre-id 'Payment pending.' pending-text)
  =/  sid=@t  (gs:arm u.row 'sid')
  ?:  =('' sid)  (send-return eyre-id 'Payment pending.' pending-text)
  ;<  got=[ok=? why=@t]  bind:m  (credit-btc-invoice sid)
  ;<  ~  bind:m
    ?.  &(ok.got =('' why.got))  (pure:(fiber:fiber:nexus ,~) ~)
    (poke-note 1 'btcpay.return' ok.got why.got)
  ?:  &(ok.got =('processing' why.got))
    %^  send-return  eyre-id  'Payment seen.'
    'Waiting for confirmations. Your balance updates on your ship once it settles, usually within an hour on chain and at once over Lightning.'
  =/  done=?
    ?&  ok.got
        !=('expired' why.got)
        !=('invalid' why.got)
    ==
  ?:  done
    %^  send-return  eyre-id  'Payment received.'
    'Your balance updates on your ship within a minute. You can close this tab.'
  =/  detail=@t
    ?:(=('' why.got) pending-text (rap 3 pending-text ' ' why.got ~))
  (send-return eyre-id 'Payment pending.' detail)
::  ==  the page
::
::  +serve-file: one of the page's grubs, no-cache so an updated desk
::  shows at the next load
::
++  serve-file
  |=  [eyre-id=@ta name=@ta]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  ct=(unit @t)
    ?+  name  ~
      %'armillary.html'  `'text/html; charset=utf-8'
      %'armillary.css'   `'text/css; charset=utf-8'
      %'armillary.js'    `'text/javascript; charset=utf-8'
      %'widget.js'       `'text/javascript; charset=utf-8'
      %'icon.svg'        `'image/svg+xml'
    ==
  ?~  ct  (send-err eyre-id 404 'no such file')
  ;<  vw=view:nexus  bind:m  (peek:io (rf 1 / name) `[/ %mime])
  ?.  ?=([%file *] vw)  (send-err eyre-id 404 'no such file')
  =/  got=(unit mime)  (mole |.(!<(mime (need-vase:tarball sang.vw))))
  ?~  got  (send-err eyre-id 500 'unreadable file')
  ::  nosniff: each of the three files is served with its own type, and
  ::  a browser must not guess a different one out of the bytes
  =/  heads
    :~  ['content-type' u.ct]
        ['cache-control' 'no-cache']
        ['x-content-type-options' 'nosniff']
    ==
  (send-simple:srv eyre-id [[200 heads] `q.u.got])
::  ==  reins: local %reins agent on this ship
::
::  +err-json: an OpenAI-shaped JSON error body as a cord
::
++  err-json
  |=  msg=@t
  ^-  @t
  %-  en:json:html
  (pairs:enjs:format ~[['error' (pairs:enjs:format ~[['message' s+msg]])]])
::  +scry-soft: typed scry through /sys/scry/main.sig with a 30s timeout.
::  Sets the timer before sending the dart, matches vetoes and packs on
::  its own wire, and answers ~ on a veto, pack error or timeout.
::
++  scry-soft
  |=  [mark=@tas pax=path]
  =/  m  (fiber:fiber:nexus ,(unit vase))
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  ;<  sw=wire  bind:m  (nonce:io /scry-req)
  ;<  tw=wire  bind:m  (nonce:io /scry)
  ;<  ~  bind:m  (set-timer:io tw (add now ~s30))
  ;<  ~  bind:m
    %-  send-dart:io
    [%node sw [%& %& /sys/scry %'main.sig'] %poke [[/ %scry-request] [mark pax]]]
  ;<  got=(unit vase)  bind:m
    =/  n  (fiber:fiber:nexus ,(unit vase))
    ^-  form:n
    |=  input:fiber:nexus
    :+  ~  q.state
    ?+  in  [%skip ~]
        ~  [%wait ~]
        [~ %veto %node * * *]
      ?.(=(sw wire.dart.u.in) [%skip ~] [%done ~])
        [~ %pack * *]
      ?.  =(sw wire.u.in)  [%skip ~]
      ?^(err.u.in [%done ~] [%wait ~])
        [~ %poke * *]
      ?:  &(=([/ mark] p.sage.u.in) =(/sys/scry path.q.from.u.in))
        [%done `q.sage.u.in]
      ?.  =([/ %timer-wake] p.sage.u.in)  [%skip ~]
      ?.  =(tw (fall (mole |.(!<(path q.sage.u.in))) /))  [%skip ~]
      [%done ~]
    ==
  ;<  ~  bind:m  (cancel-timer:io tw)
  (pure:m got)
++  scry-loob
  |=  pax=path
  =/  m  (fiber:fiber:nexus ,(unit ?))
  ^-  form:m
  ;<  v=(unit vase)  bind:m  (scry-soft %loob pax)
  (pure:m ?~(v ~ `(fall (mole |.(!<(? u.v))) |)))
++  scry-json
  |=  pax=path
  =/  m  (fiber:fiber:nexus ,(each json @t))
  ^-  form:m
  ;<  v=(unit vase)  bind:m  (scry-soft %json pax)
  ?~  v  (pure:m [%| 'no answer: the scry road is refused or %reins did not reply'])
  =/  j=(unit json)  (mole |.(!<(json u.v)))
  ?~  j  (pure:m [%| 'the answer is not JSON'])
  ?~  u.j  (pure:m [%| 'a null answer from %reins'])
  (pure:m [%& u.j])
::  +reins-live: whether %reins is running on this ship, or ~ when the
::  /sys/scry/ road is refused
::
++  reins-live
  =/  m  (fiber:fiber:nexus ,(unit ?))
  ^-  form:m
  (scry-loob /gu/reins/$)
::  +gall-poke-wait: poke a local gall agent and wait up to 30s for its
::  poke-ack. Answers ~ on ack, or a short error message on nack, veto
::  or timeout.
::
++  gall-poke-wait
  |=  [our=@p agent=@tas mark=@tas noun=*]
  =/  m  (fiber:fiber:nexus ,(unit @t))
  ^-  form:m
  ;<  now=@da  bind:m  get-time:io
  ;<  w=wire  bind:m  (nonce:io /reins-poke)
  ;<  tw=wire  bind:m  (nonce:io /reins-timer)
  ;<  ~  bind:m
    %-  send-dart:io
    [%node w &+&+[/sys/gall %'main.sig'] %poke [[/ %gall-poke] [[our agent] [mark noun]]]]
  ;<  ~  bind:m  (set-timer:io tw (add now ~s30))
  ;<  err=(unit @t)  bind:m
    |=  input:fiber:nexus
    :+  ~  q.state
    ?+  in  [%skip ~]
        ~  [%wait ~]
        [~ %veto %node * * *]
      ?.(=(w wire.dart.u.in) [%skip ~] [%done `'the /sys/gall/ road is refused'])
        [~ %pack * *]
      ?.  =(w wire.u.in)  [%skip ~]
      ?~(err.u.in [%wait ~] [%done `(crash-head u.err.u.in)])
        [~ %poke * *]
      ?:  =([/ %timer-wake] p.sage.u.in)
        ?.(=(tw !<(path q.sage.u.in)) [%skip ~] [%done `(cat 3 'no answer from %' agent)])
      ?.  =([/ %poke-ack] p.sage.u.in)  [%skip ~]
      =/  [aw=wire e=(unit tang)]  !<([wire (unit tang)] q.sage.u.in)
      ?.  =(w aw)  [%skip ~]
      [%done ?~(e ~ `(crash-head u.e))]
    ==
  ;<  ~  bind:m  (cancel-timer:io tw)
  (pure:m err)
::  +reins-poke: poke local %reins with %json (builtin /mar/clay/base/json)
::
++  reins-poke
  |=  [our=@p host=@p cmd=json]
  =/  m  (fiber:fiber:nexus ,(unit @t))
  ^-  form:m
  (gall-poke-wait our %reins %json (reins-do-json:arm host cmd))
::  +do-reins-track: writer op that atomically reserves, updates or drops
::  an ephemeral Reins session slot in /reins-active.json. Weighing the
::  cap here (the same pattern +do-hold uses) eliminates check-then-act
::  races under a burst: a fifth concurrent call gets a 'refused' entry.
::
++  do-reins-track
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  got  (de-op-reins-track:arm jon)
  ?:  ?=(%| -.got)  (refuse 'reins-track' p.got '')
  ;<  cur=json  bind:m  (read-json (rf 0 / %'reins-active.json'))
  =/  mp=(map @t json)  ?:(?=([%o *] cur) p.cur ~)
  ;<  now=@da  bind:m  get-time:io
  ?:  drop.p.got
    ;<  ~  bind:m  (over:io (rf 0 / %'reins-active.json') [[/ %json] [%o (~(del by mp) key.p.got)]])
    (pure:m |)
  ::  updating an existing reservation (e.g. stamping host after resolve)
  ::  never re-checks the cap
  =/  existing=(unit json)  (~(get by mp) key.p.got)
  ?:  &(?=(^ existing) =('' (gs:arm u.existing 'refused')))
    =/  row=json  (pairs:enjs:format ~[['host' s+host.p.got] ['at' (en-time:arm now)]])
    ;<  ~  bind:m  (over:io (rf 0 / %'reins-active.json') [[/ %json] [%o (~(put by mp) key.p.got row)]])
    (pure:m |)
  =/  live=@ud
    %-  lent
    %+  skim  ~(tap by mp)
    |=  [* v=json]
    ?.  =('' (gs:arm v 'refused'))  |
    =/  at=(unit @da)  (gt:arm v 'at')
    ?~(at | (lte now (add u.at ~m12)))
  =/  row=json
    ?:  (gte live max-reins-concurrent:arm)
      (pairs:enjs:format ~[['refused' s+'reins: too many concurrent calls; try again']])
    (pairs:enjs:format ~[['host' s+host.p.got] ['at' (en-time:arm now)]])
  ;<  ~  bind:m  (over:io (rf 0 / %'reins-active.json') [[/ %json] [%o (~(put by mp) key.p.got row)]])
  (pure:m |)
::  +reins-claim: reserve one slot in /reins-active.json through the
::  writer and read the verdict back (mirroring +hold-call / +await-hold)
::
++  reins-claim
  |=  key=@t
  =/  m  (fiber:fiber:nexus ,(each ~ [code=@ud why=@t]))
  ^-  form:m
  ;<  ~  bind:m
    %+  poke-writer  1
    (pairs:enjs:format ~[['op' s+'reins-track'] ['key' s+key] ['host' s+'']])
  (await-reins-claim key 50)
++  await-reins-claim
  |=  [key=@t left=@ud]
  =/  m  (fiber:fiber:nexus ,(each ~ [code=@ud why=@t]))
  ^-  form:m
  ;<  aj=json  bind:m  (read-json (rf 1 / %'reins-active.json'))
  =/  got=json  (gj:arm aj key)
  ?.  ?=([%o *] got)
    ?:  =(0 left)
      ;<  ~  bind:m  (reins-untrack 1 key)
      (pure:m [%| 503 'busy: try again'])
    ;<  ~  bind:m  (nap (div ~s1 10))
    (await-reins-claim key (dec left))
  =/  why=@t  (gs:arm got 'refused')
  ?:  =('' why)  (pure:m [%& ~])
  ;<  ~  bind:m  (reins-untrack 1 key)
  (pure:m [%| 429 why])
++  reins-untrack
  |=  [up=@ud key=@t]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  (pairs:enjs:format ~[['op' s+'reins-track'] ['key' s+key] ['drop' b+&]])
::  +reins-teardown: end and forget an ephemeral session so %reins stays
::  tidy, retrying forget once after 3s if the session is still winding
::  down. Drops the tracking row when forget succeeds or %reins reports
::  the session is already gone; keeps it on transient failure for tick.
::
++  reins-teardown
  |=  [up=@ud our=@p host=@p key=@uv]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  sid-j=json  (reins-sid-json:arm our key)
  ;<  *  bind:m
    (reins-poke our host (pairs:enjs:format ~[['action' s+'end-session'] ['sid' sid-j]]))
  ;<  ~  bind:m  (nap ~s2)
  ;<  e1=(unit @t)  bind:m
    (reins-poke our host (pairs:enjs:format ~[['action' s+'forget-session'] ['sid' sid-j]]))
  =/  gone1=?  |(?=(~ e1) (reins-gone-err:arm u.e1))
  ;<  done=?  bind:m
    =/  p  (fiber:fiber:nexus ,?)
    ?:  gone1  (pure:p &)
    ;<  ~  bind:p  (nap ~s3)
    ;<  e2=(unit @t)  bind:p
      (reins-poke our host (pairs:enjs:format ~[['action' s+'forget-session'] ['sid' sid-j]]))
    (pure:p |(?=(~ e2) (reins-gone-err:arm u.e2)))
  ?.  done  (pure:m ~)
  (reins-untrack up (scot %uv key))
::  +tick-reins: reap at most three stale ephemeral Reins sessions per
::  pass (older than twelve minutes), with one quick end+forget attempt
::  each so the shared tick fiber stays responsive. Drops rows that are
::  already gone (%no-such-session) or older than one hour so no row can
::  stick forever and starve the per-pass budget.
::
++  tick-reins
  |=  now=@da
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cur=json  bind:m  (read-json (rf 0 / %'reins-active.json'))
  ?.  ?=([%o *] cur)  (pure:m ~)
  =/  rows=(list [k=@t v=json])  ~(tap by p.cur)
  ?~  rows  (pure:m ~)
  ;<  our=@p  bind:m  get-our:io
  =/  todo=(list [k=@t v=json])  rows
  =/  left=@ud  3
  |-  ^-  form:m
  ?:  |(?=(~ todo) =(0 left))  (pure:m ~)
  =/  at=(unit @da)  (gt:arm v.i.todo 'at')
  =/  hp=(unit @p)   (slaw %p (gs:arm v.i.todo 'host'))
  =/  kp=(unit @uv)  (slaw %uv k.i.todo)
  ::  drop orphaned refused markers or unparseable rows right away
  ?.  &(?=(^ at) =('' (gs:arm v.i.todo 'refused')))
    ;<  ~  bind:m  (reins-untrack 0 k.i.todo)
    $(todo t.todo)
  ?.  (gth now (add u.at ~m12))
    $(todo t.todo)
  =/  expired=?  (gth now (add u.at ~h1))
  ;<  ~  bind:m
    ?.  &(?=(^ hp) ?=(^ kp))
      (reins-untrack 0 k.i.todo)
    =/  sid-j=json  (reins-sid-json:arm our u.kp)
    ;<  *  bind:(fiber:fiber:nexus ,~)
      (reins-poke our u.hp (pairs:enjs:format ~[['action' s+'end-session'] ['sid' sid-j]]))
    ;<  ~  bind:(fiber:fiber:nexus ,~)  (nap ~s1)
    ;<  ef=(unit @t)  bind:(fiber:fiber:nexus ,~)
      (reins-poke our u.hp (pairs:enjs:format ~[['action' s+'forget-session'] ['sid' sid-j]]))
    ?:  |(expired ?=(~ ef) (reins-gone-err:arm u.ef))
      (reins-untrack 0 k.i.todo)
    (pure:(fiber:fiber:nexus ,~) ~)
  $(todo t.todo, left (dec left))
::  +reins-discover: probe %reins and read every active candidate host's
::  inventory. Returns availability, a human note when none is usable,
::  each online host's inventory, and dispatch accounts.
::
+$  reins-info
  $:  avail=?
      note=@t
      hosts=(list [ship=@p inv=json])
      accounts=(list @t)
  ==
++  reins-discover
  |=  pinned=@t
  =/  m  (fiber:fiber:nexus ,reins-info)
  ^-  form:m
  ;<  live=(unit ?)  bind:m  reins-live
  ?~  live  (pure:m [| 'the /sys/scry/ road is refused' ~ ~])
  ?.  u.live  (pure:m [| '%reins is not installed on this ship' ~ ~])
  ;<  disp=(each json @t)  bind:m  (scry-json /gx/reins/dispatch/json)
  ;<  devs=(each json @t)  bind:m  (scry-json /gx/reins/devices/json)
  =/  dj=json  ?:(?=(%& -.disp) p.disp [%o ~])
  =/  dv=json  ?:(?=(%& -.devs) p.devs [%o ~])
  =/  accts=(list @t)  (reins-accounts:arm dj)
  =/  cands=(list @p)  (reins-candidate-hosts:arm pinned dj dv)
  ?~  cands
    (pure:m [& 'no online %reins host available' ~ accts])
  ;<  got=(list [ship=@p inv=json])  bind:m
    =/  n  (fiber:fiber:nexus ,(list [ship=@p inv=json]))
    =/  xs=(list @p)  cands
    =|  out=(list [ship=@p inv=json])
    |-  ^-  form:n
    ?~  xs  (pure:n (flop out))
    ;<  inv=(each json @t)  bind:n  (scry-json /gx/reins/inventory/(scot %p i.xs)/json)
    ?.  ?=(%& -.inv)  $(xs t.xs)
    ?.  =('up' (gs:arm p.inv 'harness'))  $(xs t.xs)
    $(xs t.xs, out [[i.xs p.inv] out])
  =/  note=@t
    ?~  got  'no online %reins host with a running harness'
    ''
  (pure:m [& note got accts])
::  +reins-resolve: pick the best online host offering the named
::  inference-capable agent (and the pinned account, when set)
::
++  reins-resolve
  |=  [pinned=@t agent=@ta acct=@t]
  =/  m  (fiber:fiber:nexus ,(each @p @t))
  ^-  form:m
  ;<  info=reins-info  bind:m  (reins-discover pinned)
  ?.  avail.info  (pure:m [%| note.info])
  =/  xs=(list [ship=@p inv=json])  hosts.info
  |-  ^-  form:m
  ?~  xs
    ?:  =('' note.info)
      (pure:m [%| (rap 3 'no online %reins host offers inference-capable ' `@t`agent ~)])
    (pure:m [%| note.info])
  ?:  ?&  (reins-has-agent:arm agent inv.i.xs)
          (reins-host-has-account:arm agent acct inv.i.xs)
      ==
    (pure:m [%& ship.i.xs])
  $(xs t.xs)
::  +reins-call: run one OpenAI chat completion through %reins in
::  tool-free headless mode and return [status body] in the same shape
::  +post-json uses: 200 with OpenAI chat.completion JSON, 0 on timeout,
::  or 4xx/502 with an OpenAI error JSON body.
::
++  reins-call
  |=  [p=provider:arm model-id=@t upstream=@t jon=json dur=@dr]
  =/  m  (fiber:fiber:nexus ,[status=@ud body=@t])
  ^-  form:m
  =/  parsed=(unit [agent=@ta model=@t])  (reins-parse-upstream:arm upstream)
  ?~  parsed
    (pure:m [400 (err-json 'model: not a chat-capable reins agent')])
  =/  agent=@ta  agent.u.parsed
  =/  model=@t   model.u.parsed
  ::  atomically claim a concurrency slot through the writer before
  ::  running discovery scries, so bursts cannot race past the cap
  ;<  eny=@uvJ  bind:m  get-entropy:io
  =/  raw-k=@  (end [3 8] eny)
  =/  key=@uv  ?:(=(0 raw-k) 0v1 `@uv`raw-k)
  =/  key-t=@t  (scot %uv key)
  ;<  claimed=(each ~ [code=@ud why=@t])  bind:m  (reins-claim key-t)
  ?:  ?=(%| -.claimed)
    (pure:m [code.p.claimed (err-json why.p.claimed)])
  ;<  tgt=(each @p @t)  bind:m  (reins-resolve host.p agent account.p)
  ?:  ?=(%| -.tgt)
    ;<  ~  bind:m  (reins-untrack 1 key-t)
    (pure:m [502 (err-json (cat 3 'reins: ' p.tgt))])
  =/  host=@p  p.tgt
  ;<  t0=@da  bind:m  get-time:io
  ;<  our=@p  bind:m  get-our:io
  =/  sid-j=json  (reins-sid-json:arm our key)
  =/  opts=@t  (reins-start-opts:arm model account.p)
  ;<  ~  bind:m
    %+  poke-writer  1
    (pairs:enjs:format ~[['op' s+'reins-track'] ['key' s+key-t] ['host' s+(scot %p host)]])
  =/  start-cmd=json
    %-  pairs:enjs:format
    :~  ['action' s+'start-session']
        ['sid' sid-j]
        ['agentId' s+`@t`agent]
        ['cwd' s+'']
        ['opts' s+opts]
    ==
  ;<  e1=(unit @t)  bind:m  (reins-poke our host start-cmd)
  ?^  e1
    ;<  ~  bind:m  (reins-teardown 1 our host key)
    (pure:m [502 (err-json (cat 3 'reins start-session failed: ' u.e1))])
  =/  pr=[text=@t images=(list [mime=@t data=@t])]  (reins-chat-prompt:arm jon)
  =/  turn-pairs=(list [@t json])
    :~  ['action' s+'send-turn']
        ['sid' sid-j]
        ['text' s+text.pr]
    ==
  =?  turn-pairs  ?=(^ images.pr)
    %+  snoc  turn-pairs
    :-  'images'
    :-  %a
    %+  turn  images.pr
    |=  [mime=@t data=@t]
    (pairs:enjs:format ~[['mime' s+mime] ['data' s+data]])
  ;<  e2=(unit @t)  bind:m  (reins-poke our host (pairs:enjs:format turn-pairs))
  ?^  e2
    ;<  ~  bind:m  (reins-teardown 1 our host key)
    (pure:m [502 (err-json (cat 3 'reins send-turn failed: ' u.e2))])
  =/  deadline=@da  (add t0 (max ~s30 dur))
  =/  seq=@ud  0
  =/  txt=@t  ''
  =/  work=?  |
  =/  in-t=@ud  0
  =/  out-t=@ud  0
  ;<  res=[txt=@t in=@ud out=@ud err=(unit @t) timed=?]  bind:m
    =/  n  (fiber:fiber:nexus ,[txt=@t in=@ud out=@ud err=(unit @t) timed=?])
    |-  ^-  form:n
    ;<  now=@da  bind:n  get-time:io
    ?:  (gte now deadline)
      (pure:n [txt in-t out-t ~ &])
    ;<  ~  bind:n  (nap ~s2)
    ;<  lg=(each json @t)  bind:n
      (scry-json /gx/reins/session/(scot %p our)/(scot %uv key)/log/(scot %ud seq)/json)
    ?.  ?=(%& -.lg)  $
    =/  f  (reins-fold-log:arm p.lg seq txt work in-t out-t)
    ;<  ~  bind:n
      =/  pf  (fiber:fiber:nexus ,~)
      =/  ps=(list @t)  perm-ids.f
      |-  ^-  form:pf
      ?~  ps  (pure:pf ~)
      =/  deny-cmd=json
        %-  pairs:enjs:format
        :~  ['action' s+'answer-permission']
            ['sid' sid-j]
            ['reqId' s+i.ps]
            ['verdict' s+'deny']
        ==
      ;<  *  bind:pf  (reins-poke our host deny-cmd)
      $(ps t.ps)
    ?^  failed.f  (pure:n [text.f in.f out.f failed.f |])
    ?:  done.f    (pure:n [text.f in.f out.f ~ |])
    $(seq next-seq.f, txt text.f, work saw-work.f, in-t in.f, out-t out.f)
  ;<  ~  bind:m  (reins-teardown 1 our host key)
  ?:  timed.res  (pure:m [0 ''])
  ?^  err.res  (pure:m [502 (err-json (cat 3 'reins: ' u.err.res))])
  ?:  =('' (trim-cord:arm txt.res))
    (pure:m [502 (err-json 'reins returned an empty answer')])
  ;<  t1=@da  bind:m  get-time:io
  =/  rid=@t  (cat 3 'reins-' (scot %uv key))
  (pure:m [200 (reins-wrap-chat-resp:arm rid model-id (unix-secs:arm t1) txt.res in.res out.res)])
::  +serve-reins: GET /api/reins. Reports whether %reins is installed on
::  this ship, its online hosts, chat agents, discovered models and
::  dispatch accounts.
::
++  serve-reins
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  info=reins-info  bind:m  (reins-discover '')
  =/  host-rows=(list json)
    %+  turn  hosts.info
    |=  [sh=@p inv=json]
    ^-  json
    =/  ags=(list json)
      %+  turn  (reins-host-agents:arm inv)
      |=  [aid=@t aname=@t ms=(list [id=@t label=@t])]
      ^-  json
      %-  pairs:enjs:format
      :~  ['id' s+aid]
          ['name' s+aname]
          :-  'models'
          :-  %a
          %+  turn  ms
          |=  [mid=@t lbl=@t]
          (pairs:enjs:format ~[['id' s+mid] ['label' s+lbl]])
      ==
    %-  pairs:enjs:format
    :~  ['ship' s+(scot %p sh)]
        ['harness' s+(gs:arm inv 'harness')]
        ['agents' a+ags]
    ==
  ::  deduplicated model summary across every online host
  =/  mod-st=[seen=(set @t) out=(list json)]  [~ ~]
  =.  mod-st
    %+  roll  hosts.info
    |=  [[* inv=json] acc=_mod-st]
    ^-  _mod-st
    %+  roll  (reins-host-agents:arm inv)
    |=  [[aid=@t aname=@t ms=(list [id=@t label=@t])] a2=_acc]
    ^-  _mod-st
    %+  roll  ms
    |=  [[mid=@t lbl=@t] a3=_a2]
    ^-  _mod-st
    =/  full=@t  (rap 3 aid '/' mid ~)
    ?:  (~(has in seen.a3) full)  a3
    =/  row=json
      %-  pairs:enjs:format
      :~  ['id' s+full]
          ['agent' s+aid]
          ['model' s+mid]
          ['label' s+(rap 3 aname ': ' lbl ~)]
      ==
    [(~(put in seen.a3) full) [row out.a3]]
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['available' b+avail.info]
      ['note' s+note.info]
      ['hosts' a+host-rows]
      ['models' a+(flop out.mod-st)]
      ['accounts' a+(turn accounts.info |=(a=@t `json`s+a))]
  ==
::  +serve-import-reins: import chat-capable models from %reins on this
::  ship into the catalog as disabled rows
::
++  serve-import-reins
  |=  [eyre-id=@ta p=provider:arm]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  info=reins-info  bind:m  (reins-discover host.p)
  ?.  avail.info  (send-err eyre-id 502 note.info)
  =/  invs=(list json)  (turn hosts.info |=([* inv=json] inv))
  =/  fresh=(list model-row:arm)  (reins-import-rows:arm id.p invs)
  ?~  fresh
    =/  why=@t  ?:(=('' note.info) 'no online %reins host with chat agents found' note.info)
    (send-err eyre-id 502 why)
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  =/  merged=(list model-row:arm)  (merge-import:arm cat fresh)
  =/  added=@ud  (sub (lent merged) (lent cat))
  =/  op=json
    (pairs:enjs:format ~[['op' s+'set-catalog'] ['catalog' (en-catalog:arm merged)]])
  ;<  ~  bind:m  (poke-writer 1 op)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['added' (numb:enjs:format added)]
      ['zdr' (numb:enjs:format 0)]
      ['transcription' (numb:enjs:format 0)]
  ==
::  +serve-test-reins: test a %reins provider. With no model switched on
::  yet, lists what %reins offers; with a model named or switched on,
::  runs a tiny completion through %reins.
::
++  serve-test-reins
  |=  [eyre-id=@ta p=provider:arm jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cat=(list model-row:arm)  bind:m  (catalog-of 1)
  =/  mine=(list model-row:arm)
    (skim cat |=(r=model-row:arm &(enabled.r =(provider.r id.p))))
  =/  model=@t  ?~(mine (gs:arm jon 'model') upstream.i.mine)
  ?:  =('' model)
    ;<  info=reins-info  bind:m  (reins-discover host.p)
    ?.  avail.info
      %^  send-json  eyre-id  200
      (pairs:enjs:format ~[['status' (numb:enjs:format 502)] ['model' s+''] ['text' s+note.info]])
    =/  invs=(list json)  (turn hosts.info |=([* inv=json] inv))
    =/  listed=@ud  (lent (reins-import-rows:arm id.p invs))
    ?:  =(0 listed)
      =/  why=@t  ?:(=('' note.info) 'no online %reins host with chat agents found' note.info)
      %^  send-json  eyre-id  200
      (pairs:enjs:format ~[['status' (numb:enjs:format 502)] ['model' s+''] ['text' s+why]])
    =/  hs=@ud  (lent hosts.info)
    %^  send-json  eyre-id  200
    %-  pairs:enjs:format
    :~  ['status' (numb:enjs:format 200)]
        ['model' s+'']
        :-  'text'
        :-  %s
        %:  rap  3
          'lists '  (crip (a-co:co listed))  ' models across '
          (crip (a-co:co hs))  ?:(=(1 hs) ' host' ' hosts')
          '; import them, then switch one on to test a call'
          ~
        ==
    ==
  =/  body=json
    %-  pairs:enjs:format
    :~  ['model' s+model]
        :-  'messages'
        :-  %a
        :~  (pairs:enjs:format ~[['role' s+'user'] ['content' s+'Say ok.']])
        ==
        ['max_tokens' (numb:enjs:format 5)]
    ==
  ;<  res=[status=@ud body=@t]  bind:m  (reins-call p model model body ~m2)
  =/  answer=json  (fall (de:json:html body.res) ~)
  =/  choices=(list json)  (ga:arm answer 'choices')
  =/  text=@t
    ?^  choices  (gs:arm (gj:arm i.choices 'message') 'content')
    ?:  =(0 status.res)  'no answer within two minutes'
    (read-error:arm body.res)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['status' (numb:enjs:format status.res)]
      ['model' s+?:(=('' (gs:arm answer 'model')) model (gs:arm answer 'model'))]
      ['text' s+text]
  ==
::  ==  host billing (Infinitum Systems stored-card link), usage summary,
::      and in-situ top-up
::
::  +do-set-host-billing: writer op storing or clearing /host-billing.json.
::  Changing the URL without supplying a new token clears the old secret.
::
++  do-set-host-billing
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  curj=json  bind:m  (read-json (rf 0 / %'host-billing.json'))
  =/  cur=host-billing:arm  (de-host-billing-stored:arm curj)
  ?:  (gb:arm jon 'clear')
    =/  doc=json  (en-host-billing-full:arm empty-host-billing:arm)
    ?:  =(curj doc)  (note-then-no 'set-host-billing' 'unchanged' '')
    ;<  ~  bind:m  (over:io (rf 0 / %'host-billing.json') [[/ %json] doc])
    ;<  ~  bind:m  (pause-auto-billing-if-active 'host billing unlinked; link a stored card and resume')
    ;<  ~  bind:m  (note 'set-host-billing' & 'cleared' '' --0)
    (pure:m &)
  =/  incoming=json  (gj:arm jon 'doc')
  ;<  s=settings:arm  bind:m  (settings-of 0)
  =/  got  (de-host-billing-with:arm incoming ?=(%stub mode.s))
  ?:  ?=(%| -.got)  (refuse 'set-host-billing' p.got '')
  =/  merged=host-billing:arm  (merge-host-billing:arm p.got incoming cur)
  =/  doc=json  (en-host-billing-full:arm merged)
  ?:  =(curj doc)  (note-then-no 'set-host-billing' 'unchanged' '')
  ;<  ~  bind:m  (over:io (rf 0 / %'host-billing.json') [[/ %json] doc])
  ;<  ~  bind:m
    ?.  &(!=('' url.cur) |(!=(url.cur url.merged) !=(token.cur token.merged)))
      (pure:(fiber:fiber:nexus ,~) ~)
    (pause-auto-billing-if-active 'host billing endpoint or token changed; review and resume automated billing')
  ;<  ~  bind:m  (note 'set-host-billing' & '' '' --0)
  (pure:m &)
::  +serve-host-billing: owner read of /host-billing.json (token masked).
::
++  serve-host-billing
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  hbj=json  bind:m  (read-json (rf 1 / %'host-billing.json'))
  =/  hb=host-billing:arm  (de-host-billing-stored:arm hbj)
  (send-json eyre-id 200 (en-host-billing-public:arm hb))
::  +serve-set-host-billing: owner configure or update host billing link.
::
++  serve-set-host-billing
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  s=settings:arm  bind:m  (settings-of 1)
  =/  got  (de-host-billing-with:arm jon ?=(%stub mode.s))
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  ;<  curj=json  bind:m  (read-json (rf 1 / %'host-billing.json'))
  =/  cur=host-billing:arm  (de-host-billing-stored:arm curj)
  =/  merged=host-billing:arm  (merge-host-billing:arm p.got jon cur)
  ;<  ~  bind:m
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'set-host-billing'] ['doc' jon]]))
  (send-json eyre-id 200 (en-host-billing-public:arm merged))
::  +serve-drop-host-billing: owner unlink host billing.
::
++  serve-drop-host-billing
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  ~  bind:m
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'set-host-billing'] ['clear' b+&]]))
  (send-json eyre-id 200 (en-host-billing-public:arm empty-host-billing:arm))
::  +serve-usage: lightweight balance, usage gauge, recent history and
::  top-up capabilities for Grubbery's Ask Jake UI and embeddable widgets.
::
++  serve-usage
  |=  [eyre-id=@ta args=quay:eyre]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  fresh=?  =('1' (fall (get-key:kv:html-utils 'fresh' args) ''))
  ;<  our=@p  bind:m  get-our:io
  ;<  vj=json  bind:m  (read-json (rf 1 / %'vendor.json'))
  =/  vendor=(unit @p)  (resolve-vendor:arm vj)
  =/  vtxt=@t  (resolve-vendor-cord:arm vj)
  ;<  before=json  bind:m  (read-json (rf 1 / %'view.json'))
  ;<  got=[doc=json refreshed=?]  bind:m
    ?.  fresh  (pure:(fiber:fiber:nexus ,[doc=json refreshed=?]) [before |])
    (refresh-live-view our vendor before)
  ;<  now=@da  bind:m  get-time:io
  ;<  free=?  bind:m  (free-here 1)
  ;<  hbj=json  bind:m  (read-json (rf 1 / %'host-billing.json'))
  =/  hb=host-billing:arm  (de-host-billing-stored:arm hbj)
  ;<  abj=json  bind:m  (read-json (rf 1 / %'auto-billing.json'))
  =/  abcfg=auto-billing-config:arm  (de-auto-billing-config-stored:arm abj)
  ;<  absj=json  bind:m  (read-json (rf 1 / %'auto-billing-state.json'))
  =/  abst=auto-billing-state:arm  (de-auto-billing-state:arm absj)
  ;<  s=settings:arm  bind:m  (settings-of 1)
  =/  min-t=@ud  ?:(=(vtxt (scot %p our)) min-topup.s 0)
  =/  sum=json  (usage-summary:arm our vtxt free doc.got hb min-t now)
  =/  out=json
    ?.  ?=([%o *] sum)  sum
    :-  %o
    %-  ~(gas by p.sum)
    :~  ['vendor_is_default' b+(vendor-is-default:arm vj)]
        ['auto_billing' (en-auto-billing-summary:arm abcfg abst)]
        ['refreshed' b+refreshed.got]
    ==
  (send-json eyre-id 200 out)
::  +serve-topup: in-situ token top-up endpoint. Charges the linked
::  Infinitum Systems stored card when available; falls back to Stripe
::  Checkout (or BTCPay) otherwise, never risking a double charge on
::  ambiguous upstream failures.
::
++  serve-topup
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  got  (de-topup-req:arm jon)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  =/  req=topup-req:arm  p.got
  ;<  our=@p  bind:m  get-our:io
  ;<  vendor=(unit @p)  bind:m  (vendor-of 1)
  ?~  vendor  (send-err eyre-id 409 'vendor: not set')
  ;<  free=?  bind:m  (free-here 1)
  ?:  free  (send-err eyre-id 409 'account is free; no top-up needed')
  ;<  vw=json  bind:m  (read-json (rf 1 / %'view.json'))
  ?:  (gb:arm vw 'closed')  (send-err eyre-id 409 'account is closed')
  ;<  hbj=json  bind:m  (read-json (rf 1 / %'host-billing.json'))
  =/  hb=host-billing:arm  (de-host-billing-stored:arm hbj)
  =/  linked=?  (host-billing-linked:arm hb)
  ?:  &(?=(%stored-card rail.req) !linked)
    (send-err eyre-id 409 'stored card billing is not linked')
  ?:  &(?=(%stored-card rail.req) !=('' plan.req))
    (send-err eyre-id 400 'stored-card top-up requires an amount, not a plan')
  =/  card-amt-ok=?
    &((gte amount.req min-stored-card-micro:arm) =(0 (mod amount.req 10.000)))
  ?:  &(?=(%stored-card rail.req) (lth amount.req min-stored-card-micro:arm))
    (send-err eyre-id 400 'amount: at least $1.00 for stored-card top-up')
  ?:  &(?=(%stored-card rail.req) !=(0 (mod amount.req 10.000)))
    (send-err eyre-id 400 'amount: whole cents required')
  =/  try-card=?
    ?|  ?=(%stored-card rail.req)
        &(?=(%auto rail.req) linked =('' plan.req) card-amt-ok)
    ==
  ?.  try-card
    =/  crail=@t  ?:(?=(%btcpay rail.req) 'btcpay' 'stripe')
    (start-topup-checkout eyre-id u.vendor crail plan.req amount.req wait.req)
  ?:  =('' idem.req)
    (send-err eyre-id 400 'idempotency_key: required for stored-card top-up')
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ?.  (safe-billing-url-mode:arm url.hb max-url:arm ?=(%stub mode.s))
    (send-err eyre-id 409 'host billing URL must use https:// in live mode')
  ;<  lock-n=@t  bind:m  fresh-nonce
  ;<  lock-got=(each ~ [code=@ud why=@t])  bind:m
    (acquire-topup-lock lock-n amount.req idem.req)
  ?:  ?=(%| -.lock-got)
    (send-err eyre-id code.p.lock-got why.p.lock-got)
  =/  idem=@t  idem.req
  =/  vtxt=@t  (scot %p u.vendor)
  =/  payload=json  (en-stored-card-req:arm our vtxt plan.req amount.req idem)
  =/  heads=(list [@t @t])
    :~  ['authorization' (rap 3 'Bearer ' token.hb ~)]
        ['content-type' 'application/json']
        ['idempotency-key' idem]
    ==
  ;<  res=[status=@ud body=@t]  bind:m
    (fetch [%'POST' url.hb heads `(as-octs:mimes:html (en:json:html payload))])
  =/  out=stored-card-outcome:arm
    (parse-stored-card-resp:arm status.res body.res amount.req)
  =/  rel-budget=?
    ?|  ?=(%fallback -.out)
        &(?=(%refused -.out) !ambiguous.out)
    ==
  ;<  ~  bind:m  (release-topup-lock lock-n idem rel-budget)
  ?-    -.out
      %paid
    =/  ok-note=@t
      (clip-cord:arm (rap 3 (format-usd:arm (sun:si credited.out) |) ' ' charge-id.out ~) 200)
    ;<  ~  bind:m  (poke-note 1 'topup.stored-card' & ok-note)
    ;<  pre=json  bind:m  (read-json (rf 1 / %'view.json'))
    =/  was-seq=@ud  (gn:arm pre 'fetched_seq')
    =/  was-fetched=@t  (gs:arm pre 'fetched')
    ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
    =/  base=(list [@t json])
      :~  ['ok' b+&]
          ['method' s+'stored-card']
          ['status' s+'paid']
          ['amount' (en-num:arm amount.req)]
          ['credited' (en-num:arm credited.out)]
          ['charge_id' s+charge-id.out]
          ['nonce' s+idem]
      ==
    ?.  wait.req
      %^  send-json  eyre-id  200
      (pairs:enjs:format (snoc base ['balance_pending' b+&]))
    ;<  got=[doc=json moved=?]  bind:m  (await-fetched was-seq was-fetched 8)
    =/  bal=@sd  (gsd:arm doc.got 'balance')
    =/  stale=?  !moved.got
    %^  send-json  eyre-id  200
    %-  pairs:enjs:format
    ;:  weld
      base
      :~  ['balance' (en-sd:arm bal)]
          ['balance_text' s+(format-usd:arm bal |)]
          ['balance_stale' b+stale]
      ==
    ==
      %pending
    ;<  ~  bind:m  (poke-note 1 'topup.stored-card' & 'pending')
    ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
    %^  send-json  eyre-id  202
    %-  pairs:enjs:format
    :~  ['ok' b+&]
        ['method' s+'stored-card']
        ['status' s+'pending']
        ['message' s+msg.out]
        ['nonce' s+idem]
        ['ambiguous' b+&]
        ['fallback_available' b+|]
    ==
      %action
    ;<  ~  bind:m  (poke-note 1 'topup.stored-card' | 'requires_action')
    %^  send-json  eyre-id  200
    %-  pairs:enjs:format
    :~  ['ok' b+|]
        ['method' s+'stored-card']
        ['status' s+'requires_action']
        ['url' s+url.out]
        ['message' s+msg.out]
        ['fallback' s+'checkout']
        ['nonce' s+idem]
    ==
      %fallback
    ;<  ~  bind:m  (poke-note 1 'topup.stored-card' | (clip-cord:arm msg.out 200))
    ?:  ?=(%auto rail.req)
      (start-topup-checkout eyre-id u.vendor 'stripe' plan.req amount.req wait.req)
    %^  send-json  eyre-id  409
    %-  pairs:enjs:format
    :~  ['error' (pairs:enjs:format ~[['message' s+msg.out]])]
        ['fallback_available' b+&]
        ['ambiguous' b+|]
    ==
      %refused
    ;<  ~  bind:m  (poke-note 1 'topup.stored-card' | (clip-cord:arm msg.out 200))
    %^  send-json  eyre-id  status.out
    %-  pairs:enjs:format
    :~  ['error' (pairs:enjs:format ~[['message' s+msg.out]])]
        ['fallback_available' b+!ambiguous.out]
        ['ambiguous' b+ambiguous.out]
    ==
  ==
::  +start-topup-checkout: Stripe/BTCPay checkout fallback used by
::  +serve-topup when stored-card billing is unlinked or declined to
::  attempt a charge.
::
++  start-topup-checkout
  |=  [eyre-id=@ta vendor=@p rail=@t plan=@t amount=@ud wait=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  *  bind:m  (ensure-default-hello 1)
  ;<  n=@t  bind:m  fresh-nonce
  ;<  ~  bind:m  (queue-at n (en-inbox:arm [%checkout rail plan amount n]))
  ?.  wait
    %^  send-json  eyre-id  202
    %-  pairs:enjs:format
    :~  ['ok' b+&]
        ['method' s+'checkout']
        ['rail' s+rail]
        ['pending' b+&]
        ['nonce' s+n]
    ==
  ;<  got=(unit json)  bind:m  (await-checkout n 60)
  ?~  got
    %^  send-json  eyre-id  202
    %-  pairs:enjs:format
    :~  ['ok' b+&]
        ['method' s+'checkout']
        ['rail' s+rail]
        ['pending' b+&]
        ['nonce' s+n]
    ==
  =/  status=@t  (gs:arm u.got 'status')
  =/  note=@t  (gs:arm u.got 'note')
  ?:  ?|(=('refused' status) =('unavailable' status))
    (send-err eyre-id 502 ?:(=('' note) status note))
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ok' b+&]
      ['method' s+'checkout']
      ['rail' s+rail]
      ['nonce' s+n]
      ['url' s+(gs:arm u.got 'url')]
      ['status' s+status]
  ==
::  +do-topup-lock: single-writer lock and rolling 24h budget gate for
::  in-flight stored-card top-ups, preventing concurrent cross-tab or
::  widget+page double charges and runaway charge loops. Locks expire
::  after three minutes (exceeding the two-minute fetch deadline) and
::  clear on clean reload (%over); /topup-budget.json is %fall so daily
::  totals survive reloads.
::
++  do-topup-lock
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  n=@t  (gs:arm jon 'nonce')
  ?:  =('' n)  (pure:m |)
  ;<  cur=json  bind:m  (read-json (rf 0 / %'topup-lock.json'))
  =/  owner=@t  (gs:arm cur 'owner')
  ;<  now=@da  bind:m  get-time:io
  ?:  (gb:arm jon 'release')
    ?.  =(owner n)  (pure:m |)
    ;<  ~  bind:m
      ?.  (gb:arm jon 'release_budget')  (pure:(fiber:fiber:nexus ,~) ~)
      =/  idem=@t  (gs:arm jon 'idem')
      ?:  =('' idem)  (pure:(fiber:fiber:nexus ,~) ~)
      ;<  bj=json  bind:(fiber:fiber:nexus ,~)  (read-json (rf 0 / %'topup-budget.json'))
      (over:io (rf 0 / %'topup-budget.json') [[/ %json] (release-topup-budget:arm bj idem now)])
    ;<  ~  bind:m  (over:io (rf 0 / %'topup-lock.json') [[/ %json] [%o ~]])
    (pure:m |)
  =/  at=(unit @da)  (gt:arm cur 'at')
  =/  gj=json  (gj:arm cur 'grants')
  =/  gm=(map @t json)  ?:(?=([%o *] gj) p.gj ~)
  ?:  &(!=('' owner) !=(owner n) ?=(^ at) (lth now (add u.at ~m3)))
    =/  den=json
      (pairs:enjs:format ~[['ok' b+|] ['code' (en-num:arm 409)] ['why' s+'a stored-card top-up is already in progress']])
    =/  next=json
      %-  pairs:enjs:format
      :~  ['owner' s+owner]
          ['at' (en-time:arm u.at)]
          ['grants' [%o (~(put by gm) n den)]]
      ==
    ;<  ~  bind:m  (over:io (rf 0 / %'topup-lock.json') [[/ %json] next])
    (pure:m |)
  =/  amt=@ud  (gn:arm jon 'amount')
  =/  idem=@t  (gs:arm jon 'idem')
  ;<  bj=json  bind:m  (read-json (rf 0 / %'topup-budget.json'))
  =/  cap  (check-topup-budget:arm bj amt idem now)
  ?:  ?=(%| -.cap)
    =/  ccode=@ud  ?:(=('idempotency_key: reused with a different amount' p.cap) 409 429)
    =/  den=json
      (pairs:enjs:format ~[['ok' b+|] ['code' (en-num:arm ccode)] ['why' s+p.cap]])
    =/  next=json
      %-  pairs:enjs:format
      :~  ['owner' s+'']
          ['grants' [%o (~(put by gm) n den)]]
      ==
    ;<  ~  bind:m  (over:io (rf 0 / %'topup-lock.json') [[/ %json] next])
    (pure:m |)
  ;<  ~  bind:m
    (over:io (rf 0 / %'topup-budget.json') [[/ %json] (reserve-topup-budget:arm bj amt idem now)])
  =/  next=json
    %-  pairs:enjs:format
    :~  ['owner' s+n]
        ['at' (en-time:arm now)]
        ['grants' (pairs:enjs:format ~[[n (pairs:enjs:format ~[['ok' b+&]])]])]
    ==
  ;<  ~  bind:m  (over:io (rf 0 / %'topup-lock.json') [[/ %json] next])
  (pure:m |)
++  acquire-topup-lock
  |=  [n=@t amount=@ud idem=@t]
  (acquire-topup-lock-at 1 n amount idem)
++  acquire-topup-lock-at
  |=  [up=@ud n=@t amount=@ud idem=@t]
  =/  m  (fiber:fiber:nexus ,(each ~ [code=@ud why=@t]))
  ^-  form:m
  ;<  ~  bind:m
    %+  poke-writer  up
    %-  pairs:enjs:format
    :~  ['op' s+'topup-lock']
        ['nonce' s+n]
        ['amount' (en-num:arm amount)]
        ['idem' s+idem]
    ==
  (await-topup-lock-at up n idem 30)
++  await-topup-lock-at
  |=  [up=@ud n=@t idem=@t left=@ud]
  =/  m  (fiber:fiber:nexus ,(each ~ [code=@ud why=@t]))
  ^-  form:m
  ;<  doc=json  bind:m  (read-json (rf up / %'topup-lock.json'))
  =/  gj=json  (gj:arm doc 'grants')
  =/  verdict=json  (gj:arm gj n)
  ?:  ?=([%o *] verdict)
    ?:  (gb:arm verdict 'ok')  (pure:m [%& ~])
    =/  code=@ud  (gn:arm verdict 'code')
    =/  why=@t  (gs:arm verdict 'why')
    (pure:m [%| ?:((gth code 0) code 409) ?:(=('' why) 'a stored-card top-up is already in progress' why)])
  ?:  =(0 left)
    ;<  ~  bind:m  (release-topup-lock-at up n idem |)
    (pure:m [%| 503 'busy: try again'])
  ;<  ~  bind:m  (nap (div ~s1 10))
  (await-topup-lock-at up n idem (dec left))
++  release-topup-lock
  |=  [n=@t idem=@t rel-budget=?]
  (release-topup-lock-at 1 n idem rel-budget)
++  release-topup-lock-at
  |=  [up=@ud n=@t idem=@t rel-budget=?]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  %+  poke-writer  up
  %-  pairs:enjs:format
  :~  ['op' s+'topup-lock']
      ['nonce' s+n]
      ['idem' s+idem]
      ['release' b+&]
      ['release_budget' b+rel-budget]
  ==
::  ==  automated billing (auto top-up and scheduled replenishment)
::
++  pause-auto-billing-if-active
  |=  reason=@t
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cfgj=json  bind:m  (read-json (rf 0 / %'auto-billing.json'))
  =/  cfg=auto-billing-config:arm  (de-auto-billing-config-stored:arm cfgj)
  ?.  |(enabled.topup.cfg enabled.replenish.cfg)  (pure:m ~)
  ;<  stj=json  bind:m  (read-json (rf 0 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  =/  next=auto-billing-state:arm  (apply-auto-billing-pause:arm st reason)
  (over:io (rf 0 / %'auto-billing-state.json') [[/ %json] (en-auto-billing-state:arm next)])
++  do-set-auto-billing
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  oldj=json  bind:m  (read-json (rf 0 / %'auto-billing.json'))
  =/  old=auto-billing-config:arm  (de-auto-billing-config-stored:arm oldj)
  =/  incoming=json  (gj:arm jon 'doc')
  =/  got  (de-auto-billing-config:arm incoming old)
  ?:  ?=(%| -.got)  (refuse 'set-auto-billing' p.got '')
  ;<  stj=json  bind:m  (read-json (rf 0 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  ;<  now=@da  bind:m  get-time:io
  =/  next-st=auto-billing-state:arm
    (apply-auto-billing-config:arm old p.got st (gb:arm jon 'charge_now') (gb:arm jon 'resume') now)
  =/  cfg-doc=json  (en-auto-billing-config:arm p.got)
  =/  st-doc=json   (en-auto-billing-state:arm next-st)
  ?:  &(=(oldj cfg-doc) =(stj st-doc))
    (note-then-no 'set-auto-billing' 'unchanged' '')
  ;<  ~  bind:m  (over:io (rf 0 / %'auto-billing.json') [[/ %json] cfg-doc])
  ;<  ~  bind:m  (over:io (rf 0 / %'auto-billing-state.json') [[/ %json] st-doc])
  ;<  ~  bind:m  (note 'set-auto-billing' & '' '' --0)
  (pure:m &)
++  do-auto-billing-begin
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  kr=@t  (gs:arm jon 'kind')
  =/  kind=auto-charge-kind:arm  ?:(=('replenish' kr) %replenish %auto-topup)
  =/  amt=@ud  (gn:arm jon 'amount')
  =/  idem=@t  (gs:arm jon 'idem')
  =/  vendor=@t  (gs:arm jon 'vendor')
  ?:  =('' idem)  (pure:m |)
  ;<  stj=json  bind:m  (read-json (rf 0 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  ;<  now=@da  bind:m  get-time:io
  =/  next=auto-billing-state:arm
    (apply-auto-billing-begin:arm st kind amt idem vendor now)
  ;<  ~  bind:m  (over:io (rf 0 / %'auto-billing-state.json') [[/ %json] (en-auto-billing-state:arm next)])
  (pure:m &)
++  do-auto-billing-skip
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  reason=@t  (gs:arm jon 'reason')
  =/  nxt=(unit @da)  (gt:arm jon 'next_at')
  ?~  nxt  (pure:m |)
  ;<  stj=json  bind:m  (read-json (rf 0 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  ;<  now=@da  bind:m  get-time:io
  =/  next=auto-billing-state:arm
    (apply-auto-billing-skip:arm st reason u.nxt now)
  ;<  ~  bind:m  (over:io (rf 0 / %'auto-billing-state.json') [[/ %json] (en-auto-billing-state:arm next)])
  (pure:m &)
++  do-auto-billing-pause
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  reason=@t
    =/  r=@t  (trim-cord:arm (gs:arm jon 'reason'))
    ?:(=('' r) 'paused by owner' r)
  ;<  stj=json  bind:m  (read-json (rf 0 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  =/  next=auto-billing-state:arm  (apply-auto-billing-pause:arm st reason)
  =/  doc=json  (en-auto-billing-state:arm next)
  ?:  =(stj doc)  (note-then-no 'auto-billing-pause' 'unchanged' '')
  ;<  ~  bind:m  (over:io (rf 0 / %'auto-billing-state.json') [[/ %json] doc])
  ;<  ~  bind:m  (note 'auto-billing-pause' & reason '' --0)
  (pure:m &)
++  do-auto-billing-resume
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  stj=json  bind:m  (read-json (rf 0 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  =/  next=auto-billing-state:arm  (apply-auto-billing-resume:arm st)
  =/  doc=json  (en-auto-billing-state:arm next)
  ?:  =(stj doc)  (note-then-no 'auto-billing-resume' 'unchanged' '')
  ;<  ~  bind:m  (over:io (rf 0 / %'auto-billing-state.json') [[/ %json] doc])
  ;<  ~  bind:m  (note 'auto-billing-resume' & 'resumed' '' --0)
  (pure:m &)
++  do-auto-billing-finish
  |=  jon=json
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  =/  kr=@t  (gs:arm jon 'kind')
  =/  kind=auto-charge-kind:arm  ?:(=('replenish' kr) %replenish %auto-topup)
  =/  amt=@ud  (gn:arm jon 'amount')
  =/  idem=@t  (gs:arm jon 'idem')
  =/  vendor=@t  (gs:arm jon 'vendor')
  =/  ot=@t  (gs:arm jon 'outcome')
  =/  out=stored-card-outcome:arm
    ?:  =('paid' ot)       [%paid (gs:arm jon 'charge_id') (gn:arm jon 'credited')]
    ?:  =('pending' ot)    [%pending (gs:arm jon 'msg')]
    ?:  =('action' ot)     [%action (gs:arm jon 'url') (gs:arm jon 'msg')]
    ?:  =('fallback' ot)   [%fallback (gs:arm jon 'msg')]
    [%refused (gn:arm jon 'status') (gs:arm jon 'msg') (gb:arm jon 'ambiguous')]
  ;<  cfgj=json  bind:m  (read-json (rf 0 / %'auto-billing.json'))
  =/  cfg=auto-billing-config:arm  (de-auto-billing-config-stored:arm cfgj)
  ;<  stj=json  bind:m  (read-json (rf 0 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  ;<  now=@da  bind:m  get-time:io
  =/  next=auto-billing-state:arm
    (apply-auto-billing-result:arm cfg st kind amt idem vendor out now)
  ;<  ~  bind:m  (over:io (rf 0 / %'auto-billing-state.json') [[/ %json] (en-auto-billing-state:arm next)])
  (pure:m &)
++  outcome-to-op
  |=  [kind=auto-charge-kind:arm amt=@ud idem=@t vendor=@t out=stored-card-outcome:arm]
  ^-  json
  =/  base=(list [@t json])
    :~  ['op' s+'auto-billing-finish']
        ['kind' s+`@t`kind]
        ['amount' (en-num:arm amt)]
        ['idem' s+idem]
        ['vendor' s+vendor]
    ==
  =/  extra=(list [@t json])
    ?-    -.out
        %paid
      :~  ['outcome' s+'paid']
          ['charge_id' s+charge-id.out]
          ['credited' (en-num:arm credited.out)]
      ==
        %pending
      :~  ['outcome' s+'pending']
          ['msg' s+msg.out]
      ==
        %action
      :~  ['outcome' s+'action']
          ['url' s+url.out]
          ['msg' s+msg.out]
      ==
        %fallback
      :~  ['outcome' s+'fallback']
          ['msg' s+msg.out]
      ==
        %refused
      :~  ['outcome' s+'refused']
          ['status' (en-num:arm status.out)]
          ['msg' s+msg.out]
          ['ambiguous' b+ambiguous.out]
      ==
    ==
  (pairs:enjs:format (weld base extra))
++  en-outcome-json
  |=  out=stored-card-outcome:arm
  ^-  json
  ?-    -.out
      %paid
    %-  pairs:enjs:format
    :~  ['status' s+'paid']
        ['charge_id' s+charge-id.out]
        ['credited' (en-num:arm credited.out)]
        ['ambiguous' b+|]
    ==
      %pending
    %-  pairs:enjs:format
    :~  ['status' s+'pending']
        ['message' s+msg.out]
        ['ambiguous' b+&]
    ==
      %action
    %-  pairs:enjs:format
    :~  ['status' s+'requires_action']
        ['url' s+url.out]
        ['message' s+msg.out]
        ['ambiguous' b+&]
    ==
      %fallback
    %-  pairs:enjs:format
    :~  ['status' s+'fallback']
        ['message' s+msg.out]
        ['ambiguous' b+|]
    ==
      %refused
    %-  pairs:enjs:format
    :~  ['status' s+'refused']
        ['code' (en-num:arm status.out)]
        ['message' s+msg.out]
        ['ambiguous' b+ambiguous.out]
    ==
  ==
::  +execute-auto-billing: evaluate and optionally run at most one
::  automated top-up or scheduled replenishment charge. Shared between
::  tick.sig (up=0) and POST /api/auto-billing/run (up=1), serialized by
::  the same /topup-lock.json and rolling 24h /topup-budget.json used by
::  manual stored-card top-ups.
::
++  execute-auto-billing
  |=  [up=@ud dry-run=?]
  =/  m  (fiber:fiber:nexus ,json)
  ^-  form:m
  ;<  cfgj=json  bind:m  (read-json (rf up / %'auto-billing.json'))
  =/  cfg=auto-billing-config:arm  (de-auto-billing-config-stored:arm cfgj)
  ;<  stj=json  bind:m  (read-json (rf up / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  ;<  vj=json  bind:m  (read-json (rf up / %'vendor.json'))
  =/  vtxt=@t  (resolve-vendor-cord:arm vj)
  ;<  free=?  bind:m  (free-here up)
  ;<  view=json  bind:m  (read-json (rf up / %'view.json'))
  ;<  hbj=json  bind:m  (read-json (rf up / %'host-billing.json'))
  =/  hb=host-billing:arm  (de-host-billing-stored:arm hbj)
  ;<  s=settings:arm  bind:m  (settings-of up)
  ;<  now=@da  bind:m  get-time:io
  =/  dec=auto-decision:arm
    (eval-auto-billing:arm cfg st vtxt free view hb ?=(%stub mode.s) now)
  ?:  dry-run
    %-  pure:m
    %-  pairs:enjs:format
    :~  ['ran' b+|]
        ['dry_run' b+&]
        ['decision' (en-auto-decision:arm dec)]
        ['state' (en-auto-billing-state:arm st)]
    ==
  ?-    -.dec
      %none
    %-  pure:m
    %-  pairs:enjs:format
    :~  ['ran' b+|]
        ['decision' (en-auto-decision:arm dec)]
        ['state' (en-auto-billing-state:arm st)]
    ==
      %stale-pending
    ;<  ~  bind:m
      (poke-writer up (pairs:enjs:format ~[['op' s+'auto-billing-pause'] ['reason' s+reason.dec]]))
    =/  st-paused=auto-billing-state:arm
      (apply-auto-billing-pause:arm st reason.dec)
    %-  pure:m
    %-  pairs:enjs:format
    :~  ['ran' b+|]
        ['paused' b+&]
        ['decision' (en-auto-decision:arm dec)]
        ['state' (en-auto-billing-state:arm st-paused)]
    ==
      %skip-replenish
    ;<  ~  bind:m
      %+  poke-writer  up
      %-  pairs:enjs:format
      :~  ['op' s+'auto-billing-skip']
          ['reason' s+reason.dec]
          ['next_at' (en-time:arm next-at.dec)]
      ==
    =/  st-next=auto-billing-state:arm
      (apply-auto-billing-skip:arm st reason.dec next-at.dec now)
    %-  pure:m
    %-  pairs:enjs:format
    :~  ['ran' b+&]
        ['skipped' b+&]
        ['decision' (en-auto-decision:arm dec)]
        ['state' (en-auto-billing-state:arm st-next)]
    ==
      %charge
    ;<  lock-n=@t  bind:m  fresh-nonce
    ;<  lock-got=(each ~ [code=@ud why=@t])  bind:m
      (acquire-topup-lock-at up lock-n amount.dec idem.dec)
    ?:  ?=(%| -.lock-got)
      %-  pure:m
      %-  pairs:enjs:format
      :~  ['ran' b+|]
          ['blocked' b+&]
          ['code' (en-num:arm code.p.lock-got)]
          ['error' s+why.p.lock-got]
          ['decision' (en-auto-decision:arm dec)]
          ['state' (en-auto-billing-state:arm st)]
      ==
    ::  double-checked lock: re-read state and config after lock grant
    ;<  cfgj2=json  bind:m  (read-json (rf up / %'auto-billing.json'))
    =/  cfg2=auto-billing-config:arm  (de-auto-billing-config-stored:arm cfgj2)
    ;<  stj2=json  bind:m  (read-json (rf up / %'auto-billing-state.json'))
    =/  st2=auto-billing-state:arm  (de-auto-billing-state:arm stj2)
    ;<  vj2=json  bind:m  (read-json (rf up / %'vendor.json'))
    =/  vtxt2=@t  (resolve-vendor-cord:arm vj2)
    ;<  free2=?  bind:m  (free-here up)
    ;<  view2=json  bind:m  (read-json (rf up / %'view.json'))
    ;<  hbj2=json  bind:m  (read-json (rf up / %'host-billing.json'))
    =/  hb2=host-billing:arm  (de-host-billing-stored:arm hbj2)
    ;<  s2=settings:arm  bind:m  (settings-of up)
    ;<  now2=@da  bind:m  get-time:io
    =/  dec2=auto-decision:arm
      (eval-auto-billing:arm cfg2 st2 vtxt2 free2 view2 hb2 ?=(%stub mode.s2) now2)
    ?.  ?&  ?=(%charge -.dec2)
            =(kind.dec2 kind.dec)
            =(amount.dec2 amount.dec)
            =(idem.dec2 idem.dec)
            =(vtxt2 vtxt)
        ==
      ;<  ~  bind:m  (release-topup-lock-at up lock-n idem.dec &)
      %-  pure:m
      %-  pairs:enjs:format
      :~  ['ran' b+|]
          ['decision' (en-auto-decision:arm dec2)]
          ['state' (en-auto-billing-state:arm st2)]
      ==
    ::  persist pending hold and confirm it landed before sending HTTP request
    ;<  ~  bind:m
      %+  poke-writer  up
      %-  pairs:enjs:format
      :~  ['op' s+'auto-billing-begin']
          ['kind' s+`@t`kind.dec2]
          ['amount' (en-num:arm amount.dec2)]
          ['idem' s+idem.dec2]
          ['vendor' s+vtxt2]
      ==
    ;<  held-ok=?  bind:m  (await-auto-pending up idem.dec2 20)
    ?.  held-ok
      ;<  ~  bind:m  (release-topup-lock-at up lock-n idem.dec &)
      %-  pure:m
      %-  pairs:enjs:format
      :~  ['ran' b+|]
          ['error' s+'could not persist pending hold before charging']
          ['decision' (en-auto-decision:arm dec2)]
          ['state' (en-auto-billing-state:arm st2)]
      ==
    ;<  our=@p  bind:m  get-our:io
    =/  payload=json
      (en-auto-stored-card-req:arm our vtxt2 kind.dec2 amount.dec2 idem.dec2)
    =/  heads=(list [@t @t])
      :~  ['authorization' (rap 3 'Bearer ' token.hb2 ~)]
          ['content-type' 'application/json']
          ['idempotency-key' idem.dec2]
      ==
    ;<  res=[status=@ud body=@t]  bind:m
      (fetch-for [%'POST' url.hb2 heads `(as-octs:mimes:html (en:json:html payload))] ~s30)
    =/  out=stored-card-outcome:arm
      (parse-stored-card-resp:arm status.res body.res amount.dec2)
    =/  rel-budget=?
      ?|  ?=(%fallback -.out)
          &(?=(%refused -.out) !ambiguous.out)
      ==
    ::  FIFO writer order: persist finish BEFORE releasing /topup-lock.json
    ::  so no waiting fiber can observe stale state after lock release
    ;<  ~  bind:m  (poke-writer up (outcome-to-op kind.dec2 amount.dec2 idem.dec2 vtxt2 out))
    ;<  ~  bind:m  (release-topup-lock-at up lock-n idem.dec2 rel-budget)
    =/  tag=@t  ?:(?=(%replenish kind.dec2) 'auto.replenish' 'auto.topup')
    =/  ok-flag=?  |(?=(%paid -.out) ?=(%pending -.out))
    =/  note-txt=@t
      ?-  -.out
        %paid      (clip-cord:arm (rap 3 (format-usd:arm (sun:si credited.out) |) ' ' charge-id.out ~) 200)
        %pending   'pending'
        %action    'requires_action'
        %fallback  (clip-cord:arm msg.out 200)
        %refused   (clip-cord:arm msg.out 200)
      ==
    ;<  ~  bind:m  (poke-note up tag ok-flag note-txt)
    ;<  ~  bind:m
      ?.  ok-flag  (pure:(fiber:fiber:nexus ,~) ~)
      (prod-client-at up (pairs:enjs:format ~[['peek' b+&]]))
    ;<  now3=@da  bind:m  get-time:io
    =/  st-beg=auto-billing-state:arm
      (apply-auto-billing-begin:arm st2 kind.dec2 amount.dec2 idem.dec2 vtxt2 now2)
    =/  st-done=auto-billing-state:arm
      (apply-auto-billing-result:arm cfg2 st-beg kind.dec2 amount.dec2 idem.dec2 vtxt2 out now3)
    %-  pure:m
    %-  pairs:enjs:format
    :~  ['ran' b+&]
        ['decision' (en-auto-decision:arm dec2)]
        ['result' (en-outcome-json out)]
        ['state' (en-auto-billing-state:arm st-done)]
    ==
  ==
++  await-auto-pending
  |=  [up=@ud idem=@t left=@ud]
  =/  m  (fiber:fiber:nexus ,?)
  ^-  form:m
  ;<  stj=json  bind:m  (read-json (rf up / %'auto-billing-state.json'))
  ?:  =(idem (gs:arm stj 'pending_idem'))  (pure:m &)
  ?:  =(0 left)  (pure:m |)
  ;<  ~  bind:m  (nap (div ~s1 10))
  (await-auto-pending up idem (dec left))
++  await-auto-config
  |=  [want=auto-billing-config:arm left=@ud]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  curj=json  bind:m  (read-json (rf 1 / %'auto-billing.json'))
  ?:  =(want (de-auto-billing-config-stored:arm curj))  (pure:m ~)
  ?:  =(0 left)  (pure:m ~)
  ;<  ~  bind:m  (nap (div ~s1 10))
  (await-auto-config want (dec left))
++  serve-auto-billing
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  cfgj=json  bind:m  (read-json (rf 1 / %'auto-billing.json'))
  =/  cfg=auto-billing-config:arm  (de-auto-billing-config-stored:arm cfgj)
  ;<  stj=json  bind:m  (read-json (rf 1 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  ;<  vj=json  bind:m  (read-json (rf 1 / %'vendor.json'))
  =/  vtxt=@t  (resolve-vendor-cord:arm vj)
  ;<  free=?  bind:m  (free-here 1)
  ;<  view=json  bind:m  (read-json (rf 1 / %'view.json'))
  ;<  hbj=json  bind:m  (read-json (rf 1 / %'host-billing.json'))
  =/  hb=host-billing:arm  (de-host-billing-stored:arm hbj)
  ;<  s=settings:arm  bind:m  (settings-of 1)
  ;<  now=@da  bind:m  get-time:io
  =/  dec=auto-decision:arm
    (eval-auto-billing:arm cfg st vtxt free view hb ?=(%stub mode.s) now)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['config' (en-auto-billing-config:arm cfg)]
      ['state' (en-auto-billing-state:arm st)]
      ['decision' (en-auto-decision:arm dec)]
      ['host_billing' (en-host-billing-summary:arm hb)]
      ['vendor' s+vtxt]
      ['default_vendor' s+default-vendor-cord:arm]
      ['vendor_is_default' b+(vendor-is-default:arm vj)]
  ==
++  serve-set-auto-billing
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  oldj=json  bind:m  (read-json (rf 1 / %'auto-billing.json'))
  =/  old=auto-billing-config:arm  (de-auto-billing-config-stored:arm oldj)
  =/  got  (de-auto-billing-config:arm jon old)
  ?:  ?=(%| -.got)  (send-err eyre-id 400 p.got)
  =/  charge-now=?  (gb:arm jon 'charge_now')
  =/  resume=?      (gb:arm jon 'resume')
  ;<  stj=json  bind:m  (read-json (rf 1 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  ;<  now=@da  bind:m  get-time:io
  =/  next-st=auto-billing-state:arm
    (apply-auto-billing-config:arm old p.got st charge-now resume now)
  ;<  ~  bind:m
    %+  poke-writer  1
    %-  pairs:enjs:format
    :~  ['op' s+'set-auto-billing']
        ['doc' jon]
        ['charge_now' b+charge-now]
        ['resume' b+resume]
    ==
  ;<  ~  bind:m  (await-auto-config p.got 15)
  ;<  saved-stj=json  bind:m  (read-json (rf 1 / %'auto-billing-state.json'))
  =/  saved-st=auto-billing-state:arm  (de-auto-billing-state:arm saved-stj)
  ;<  ~  bind:m
    ?.  |(enabled.topup.p.got enabled.replenish.p.got)  (pure:(fiber:fiber:nexus ,~) ~)
    (prod-tick-autobill 1)
  ;<  vj=json  bind:m  (read-json (rf 1 / %'vendor.json'))
  =/  vtxt=@t  (resolve-vendor-cord:arm vj)
  ;<  free=?  bind:m  (free-here 1)
  ;<  view=json  bind:m  (read-json (rf 1 / %'view.json'))
  ;<  hbj=json  bind:m  (read-json (rf 1 / %'host-billing.json'))
  =/  hb=host-billing:arm  (de-host-billing-stored:arm hbj)
  ;<  s=settings:arm  bind:m  (settings-of 1)
  =/  dec=auto-decision:arm
    (eval-auto-billing:arm p.got saved-st vtxt free view hb ?=(%stub mode.s) now)
  %^  send-json  eyre-id  200
  %-  pairs:enjs:format
  :~  ['ok' b+&]
      ['config' (en-auto-billing-config:arm p.got)]
      ['state' (en-auto-billing-state:arm saved-st)]
      ['decision' (en-auto-decision:arm dec)]
  ==
++  serve-pause-auto-billing
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  reason=@t
    =/  r=@t  (trim-cord:arm (gs:arm jon 'reason'))
    ?:(=('' r) 'paused by owner' r)
  ;<  stj=json  bind:m  (read-json (rf 1 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  =/  next=auto-billing-state:arm  (apply-auto-billing-pause:arm st reason)
  ;<  ~  bind:m
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'auto-billing-pause'] ['reason' s+reason]]))
  (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&] ['state' (en-auto-billing-state:arm next)]]))
++  serve-resume-auto-billing
  |=  eyre-id=@ta
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  ;<  stj=json  bind:m  (read-json (rf 1 / %'auto-billing-state.json'))
  =/  st=auto-billing-state:arm  (de-auto-billing-state:arm stj)
  =/  next=auto-billing-state:arm  (apply-auto-billing-resume:arm st)
  ;<  ~  bind:m
    (poke-writer 1 (pairs:enjs:format ~[['op' s+'auto-billing-resume']]))
  ::  prod client.sig to fetch a fresh vendor view before automated
  ::  billing evaluates again (absorb-view then prods tick.sig)
  ;<  ~  bind:m  (prod-client (pairs:enjs:format ~[['peek' b+&]]))
  (send-json eyre-id 200 (pairs:enjs:format ~[['ok' b+&] ['state' (en-auto-billing-state:arm next)]]))
++  serve-run-auto-billing
  |=  [eyre-id=@ta jon=json]
  =/  m  (fiber:fiber:nexus ,~)
  ^-  form:m
  =/  dry=?  (gb:arm jon 'dry_run')
  ;<  res=json  bind:m  (execute-auto-billing 1 dry)
  (send-json eyre-id 200 res)
--
