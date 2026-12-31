# Passe les ordres de l'essai à la page et ses réponses à l'essai.
import json, threading
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
ordre, etat, verrou = {'n': 0, 'c': ''}, {}, threading.Lock()
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def rendre(self, x):
        b = json.dumps(x).encode(); self.send_response(200)
        for k, v in {'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': '*', 'Cache-Control': 'no-store', 'Content-Length': str(len(b))}.items(): self.send_header(k, v)
        self.end_headers(); self.wfile.write(b)
    def do_OPTIONS(self): self.rendre({})
    def do_GET(self): self.rendre(ordre if self.path == '/ordre' else etat)
    def do_POST(self):
        t = self.rfile.read(int(self.headers.get('Content-Length') or 0)).decode()
        with verrou:
            if self.path == '/donner': ordre.update(n=ordre['n'] + 1, c=t); return self.rendre({'n': ordre['n']})
            etat.clear(); etat.update(json.loads(t)); self.rendre({})
ThreadingHTTPServer.request_queue_size = 128; ThreadingHTTPServer(('127.0.0.1', 8899), H).serve_forever()
