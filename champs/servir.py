# Rend la page des champs et écrit ce qu'elle mesure.
import os
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
ICI = os.path.dirname(os.path.abspath(__file__))
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def fin(self, b): self.send_response(200); self.send_header('Content-Type', 'text/html; charset=utf-8'); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self): self.fin(open(ICI + '/page.html', 'rb').read() if self.path == '/' else b'')
    def do_POST(self): open('sortie/mesures.txt', 'wb').write(self.rfile.read(int(self.headers['Content-Length']))); self.fin(b'ok')
ThreadingHTTPServer(('127.0.0.1', 8081), H).serve_forever()
