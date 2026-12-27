#!/usr/bin/env python3
"""SAHA Godot ağ testleri için sahte Firebase Realtime Database (yalnız yerel test).
REST: GET / PUT / PATCH / DELETE  <yol>.json ; akış: Accept: text/event-stream (put olayları);
koşullu yazma: X-Firebase-ETag: true ile okunan ETag, if-match ile PUT (uyuşmazsa 412).
Kullanım: python3 sahte_firebase.py PORT [tohum.json]"""
import hashlib, json, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, unquote, parse_qs

AGAC = {}
HESAP = {}
KILIT = threading.Condition()
TRN = [False]
SURUM = [0]
OLAYLAR = []   # (surum, yol_parcalari)

def parcala(yol):
    return [p for p in yol.strip('/').split('/') if p]

def al(parcalar):
    n = AGAC
    for p in parcalar:
        if not isinstance(n, dict) or p not in n: return None
        n = n[p]
    return n

def temizle(d):
    if isinstance(d, list) and TRN[0]: d = {str(i): v for i, v in enumerate(d)}   # turnuva: dizi elemanına yol ile yazılır (gerçek Firebase gibi)
    if isinstance(d, dict):
        r = {k: temizle(v) for k, v in d.items() if v is not None}
        r = {k: v for k, v in r.items() if v is not None and v != {}}
        return r if r else None
    return d

def sv(d, eski):   # sunucu değerleri: {".sv": "timestamp"} ve {".sv": {"increment": n}}
    if isinstance(d, dict):
        if '.sv' in d:
            return int(time.time() * 1000) if d['.sv'] == 'timestamp' else (eski if isinstance(eski, (int, float)) else 0) + d['.sv']['increment']
        return {k: sv(v, eski.get(k) if isinstance(eski, dict) else None) for k, v in d.items()}
    return d

def koy(parcalar, deger):
    global AGAC
    deger = sv(deger, al(parcalar)); TRN[0] = 'sahaTurnuva' in parcalar
    deger = temizle(deger)
    if not parcalar:
        AGAC = deger if isinstance(deger, dict) else {}
        return
    n = AGAC
    for p in parcalar[:-1]:
        if not isinstance(n.get(p), dict): n[p] = {}
        n = n[p]
    if deger is None: n.pop(parcalar[-1], None)
    else: n[parcalar[-1]] = deger

def etag(v):
    return hashlib.sha1(json.dumps(v, sort_keys=True).encode()).hexdigest()

def degisti(parcalar):
    SURUM[0] += 1
    OLAYLAR.append((SURUM[0], parcalar))
    del OLAYLAR[:-500]
    KILIT.notify_all()

class Islem(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, f, *a): print(f % a, flush=True)

    def _yol(self):
        y = unquote(urlparse(self.path).path)
        return parcala(y[:-5] if y.endswith('.json') else y)

    def _yanit(self, kod, govde, ek=None):
        b = json.dumps(govde).encode()
        self.send_response(kod)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(b)))
        for k, v in (ek or {}).items(): self.send_header(k, v)
        self.end_headers(); self.wfile.write(b)

    def _govde(self):
        n = int(self.headers.get('Content-Length') or 0)
        t = self.rfile.read(n).decode() if n else ''
        return json.loads(t) if t.strip() else None

    def do_GET(self):
        p = self._yol()
        if 'text/event-stream' in (self.headers.get('Accept') or ''):
            return self._akis(p)
        with KILIT:
            v = al(p)
        ek = {'ETag': etag(v)} if self.headers.get('X-Firebase-ETag') else None
        self._yanit(200, v, ek)

    def _akis(self, p):
        self.send_response(200)
        self.send_header('Content-Type', 'text/event-stream')
        self.send_header('Cache-Control', 'no-cache')
        self.send_header('Transfer-Encoding', 'chunked')   # gerçek Firebase akışı gibi
        self.end_headers()
        def gonder(olay, veri):
            b = ('event: %s\ndata: %s\n\n' % (olay, json.dumps(veri))).encode()
            self.wfile.write(b'%x\r\n' % len(b) + b + b'\r\n'); self.wfile.flush()
        try:
            with KILIT:
                gonder('put', {'path': '/', 'data': al(p)})
                son = SURUM[0]
            while True:
                with KILIT:
                    KILIT.wait(timeout=15)
                    yeni = [o for o in OLAYLAR if o[0] > son]
                    son = SURUM[0]
                    ilgili = False
                    for _, q in yeni:
                        k = min(len(q), len(p))
                        if q[:k] == p[:k]: ilgili = True; break
                    veri = al(p) if ilgili else None
                if ilgili: gonder('put', {'path': '/', 'data': veri})
                elif not yeni: gonder('keep-alive', None)
        except (BrokenPipeError, ConnectionResetError):
            return

    # Kimlik sunucusu taklidi (--kimlik=http://127.0.0.1:PORT/kimlik): hesaplar bellekte, Google belgesi "g:<posta>" metnidir
    def do_POST(self):
        y = urlparse(self.path).path; d = self._govde() or {}; H = HESAP
        def hata(k): self._yanit(400, {'error': {'code': 400, 'message': k}})
        def ver(u, **ek): self._yanit(200, {'localId': u, 'idToken': 'T' + u, 'refreshToken': 'R' + u, 'expiresIn': '3600', 'email': H[u].get('email', ''), **ek})
        def bul(k, v): return next((u for u, h in H.items() if v and h.get(k) == v), None)
        with KILIT:
            if y.endswith('/token'):
                u = d['refresh_token'][1:]
                if u not in H: return hata('USER_NOT_FOUND')
                return self._yanit(200, {'id_token': 'T' + u, 'refresh_token': 'R' + u, 'user_id': u, 'expires_in': '3600'})
            is_ = y.split(':')[-1]; tok = (d.get('idToken') or '')[1:]
            if is_ == 'signUp':
                if d.get('email') and bul('email', d['email']): return hata('EMAIL_EXISTS')
                u = 'u%d' % (len(H) + 1); H[u] = {'email': d.get('email', ''), 'pw': d.get('password', '')}; return ver(u)
            if is_ == 'signInWithPassword':
                u = bul('email', d['email'])
                return ver(u) if u and H[u]['pw'] == d['password'] else hata('INVALID_LOGIN_CREDENTIALS')
            if is_ == 'lookup':
                return self._yanit(200, {'users': [{'localId': tok, 'email': H[tok]['email'], 'providerUserInfo': [{'providerId': 'google.com'}] if H[tok].get('g') else []}]}) if tok in H else hata('USER_NOT_FOUND')
            if is_ == 'update': H[tok]['pw'] = d['password']; return ver(tok)
            if is_ == 'delete': H.pop(tok, None); return self._yanit(200, {})
            if is_ == 'signInWithIdp':
                g = parse_qs(d['postBody'])['id_token'][0]; u = bul('g', g)
                if d.get('idToken'):
                    if u and u != tok: return hata('FEDERATED_USER_ID_ALREADY_LINKED')
                    H[tok]['g'] = g; return ver(tok)
                if u: return ver(u, isNewUser=False)
                u = 'u%d' % (len(H) + 1); H[u] = {'email': g[2:], 'g': g}; return ver(u, isNewUser=True)
        hata('BILINMEYEN')

    def do_PUT(self):
        p = self._yol(); d = self._govde()
        with KILIT:
            im = self.headers.get('if-match')
            if im is not None and im != etag(al(p)):
                return self._yanit(412, al(p), {'ETag': etag(al(p))})
            koy(p, d); degisti(p)
        self._yanit(200, d)

    def do_PATCH(self):
        p = self._yol(); d = self._govde() or {}
        if p == ['test']: print('GOVDE', json.dumps(d, ensure_ascii=False)[:700], flush=True)
        with KILIT:
            for k, v in d.items(): koy(p + parcala(k), v)
            degisti(p)
        self._yanit(200, d)

    def do_DELETE(self):
        p = self._yol()
        with KILIT:
            koy(p, None); degisti(p)
        self._yanit(200, None)

if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    if len(sys.argv) > 2:
        AGAC = json.load(open(sys.argv[2])); HESAP.update(AGAC.pop('_hesap', {}))
    print('sahte firebase :%d' % port, flush=True)
    ThreadingHTTPServer(('127.0.0.1', port), Islem).serve_forever()
