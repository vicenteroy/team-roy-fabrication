# Sert l'application en ligne devant une base inventée. servir.py <port> [page.html] ; sans page : celle de app.roy-habitat.fr.
import json, re, sys, os, urllib.request
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
ICI, LIGNE = os.path.dirname(os.path.abspath(__file__)), 'https://app.roy-habitat.fr'
def lire(u): return urllib.request.urlopen(urllib.request.Request(u, headers={'User-Agent': 'essai-doigt'}), timeout=60)
page = open(sys.argv[2], encoding='utf-8').read() if len(sys.argv) > 2 else lire(LIGNE + '/').read().decode('utf-8')
def preparer(h):
    h, a = re.subn(r'<meta[^>]+Content-Security-Policy[^>]*>', '', h, flags=re.I)
    # Le module qui ouvre la vraie base s'en va entier ; faux.js et temoin.js prennent sa place.
    d = h.index('import { initializeApp'); i, j = h.rindex('<script', 0, d), h.index('</script>', d) + 9
    h = h[:i] + '<script src="/faux.js"></script><script src="/temoin.js"></script>' + h[j:]
    assert a == 1 and 'import { initializeApp' not in h, 'la page a changé de forme'
    # Une correction à éprouver avant sa mise en ligne : quelques lignes à remplacer, jamais la page.
    c = os.path.join(ICI, 'correctif.json')
    for x, y in (json.load(open(c, encoding='utf-8')) if os.path.exists(c) else []): n = h.count(x); h = h.replace(x, y) if n == 1 else h; print('correctif', 'posé' if n == 1 else 'NON posé (%d)' % n, flush=True)
    return h
HTML = preparer(page).encode()
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def rendre(self, c, t, b): self.send_response(c); self.send_header('Content-Type', t); self.send_header('Content-Length', str(len(b))); self.send_header('Cache-Control', 'no-store'); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        ch = self.path.split('?')[0]
        if ch == '/': return self.rendre(200, 'text/html; charset=utf-8', HTML)
        if ch in ('/faux.js', '/temoin.js'): return self.rendre(200, 'text/javascript; charset=utf-8', open(ICI + ch, 'rb').read())
        if ch == '/sw.js': return self.rendre(404, 'text/plain', b'')
        try: r = lire(LIGNE + ch); self.rendre(200, r.headers.get('Content-Type', 'application/octet-stream'), r.read())
        except Exception: self.rendre(404, 'text/plain', b'')
print('servi : %d octets' % len(HTML), flush=True); ThreadingHTTPServer(('127.0.0.1', int(sys.argv[1])), H).serve_forever()
