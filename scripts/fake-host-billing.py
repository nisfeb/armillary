#!/usr/bin/env python3
"""fake-host-billing.py PORT
Local stand-in for an Infinitum Systems stored-card billing endpoint.

Routes:
  POST /api/topup         charge endpoint (checks Bearer token + Idempotency-Key)
  POST /stub/mode         {"mode": "paid"|"pending"|"requires_action"|"402"|"409"|"401"|"500"|"slow-paid", "delay": 1.5, "token": "tok_hb_test"}
  GET  /stub/state        returns {"mode": ..., "calls": [...], "idems": {...}}
  POST /stub/reset        resets mode to "paid", clears calls and idempotency cache
"""
import json
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 3414

LOCK = threading.Lock()
STATE = {
    'mode': 'paid',
    'delay': 1.5,
    'token': 'tok_hb_test',
    'seq': 0,
    'calls': [],
    'idems': {},
}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass

    def _read_json(self):
        ln = int(self.headers.get('content-length') or 0)
        raw = self.rfile.read(ln) if ln > 0 else b''
        try:
            return json.loads(raw.decode('utf-8')) if raw else {}
        except Exception:
            return {}

    def _send(self, code, obj):
        body = json.dumps(obj).encode('utf-8')
        self.send_response(code)
        self.send_header('content-type', 'application/json')
        self.send_header('content-length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == '/stub/state':
            with LOCK:
                self._send(200, {
                    'mode': STATE['mode'],
                    'delay': STATE['delay'],
                    'calls': list(STATE['calls']),
                    'idems': dict(STATE['idems']),
                })
            return
        self._send(404, {'error': {'message': 'not found'}})

    def do_POST(self):
        body = self._read_json()
        if self.path == '/stub/reset':
            with LOCK:
                STATE['mode'] = 'paid'
                STATE['delay'] = 1.5
                STATE['token'] = 'tok_hb_test'
                STATE['seq'] = 0
                STATE['calls'] = []
                STATE['idems'] = {}
            self._send(200, {'ok': True})
            return

        if self.path == '/stub/mode':
            with LOCK:
                if 'mode' in body:
                    STATE['mode'] = str(body['mode'])
                if 'delay' in body:
                    STATE['delay'] = float(body['delay'])
                if 'token' in body:
                    STATE['token'] = str(body['token'])
            self._send(200, {'ok': True, 'mode': STATE['mode']})
            return

        if self.path == '/api/topup':
            auth = self.headers.get('authorization', '')
            idem = self.headers.get('idempotency-key', '') or str(body.get('idempotency_key', ''))
            with LOCK:
                mode = STATE['mode']
                delay = STATE['delay']
                expected_tok = STATE['token']
                STATE['calls'].append({
                    'auth': auth,
                    'idem': idem,
                    'body': body,
                    'mode': mode,
                })
                cached = STATE['idems'].get(idem) if idem else None

            if mode == 'slow-paid':
                time.sleep(delay)

            if auth != 'Bearer ' + expected_tok or mode == '401':
                self._send(401, {'error': {'message': 'invalid host billing token'}})
                return

            if cached is not None:
                self._send(cached['status'], cached['body'])
                return

            amt = int(body.get('amount_micro') or 0)
            if mode in ('paid', 'slow-paid'):
                with LOCK:
                    STATE['seq'] += 1
                    cid = 'ch_stub_%d' % STATE['seq']
                    resp = {'ok': True, 'status': 'paid', 'charge_id': cid, 'credited': amt}
                    if idem:
                        STATE['idems'][idem] = {'status': 200, 'body': resp}
                self._send(200, resp)
                return
            if mode == 'pending':
                resp = {'ok': True, 'status': 'pending', 'message': 'charge is processing'}
                with LOCK:
                    if idem:
                        STATE['idems'][idem] = {'status': 200, 'body': resp}
                self._send(200, resp)
                return
            if mode == 'requires_action':
                resp = {
                    'ok': False,
                    'status': 'requires_action',
                    'checkout_url': 'https://checkout.stripe.com/c/pay/cs_3ds_stub',
                    'message': '3DS confirmation required',
                }
                self._send(200, resp)
                return
            if mode == '402':
                self._send(402, {'error': {'message': 'insufficient funds'}})
                return
            if mode == '409':
                self._send(409, {'code': 'no_saved_card', 'message': 'no saved payment method'})
                return
            if mode == '500':
                self._send(500, {'error': {'message': 'upstream billing error'}, 'fallback': True})
                return
            self._send(500, {'error': {'message': 'unknown stub mode: ' + mode}})
            return

        self._send(404, {'error': {'message': 'not found'}})


if __name__ == '__main__':
    print(f'fake host billing on 127.0.0.1:{PORT}', flush=True)
    ThreadingHTTPServer(('127.0.0.1', PORT), Handler).serve_forever()
