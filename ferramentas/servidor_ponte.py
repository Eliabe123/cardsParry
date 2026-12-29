# Ponte local com o Studio: GET serve .obra/partes_agora, POST grava em .obra/recebido/<caminho>.
import http.server, os, urllib.parse
PARTES, REC = 'C:/cardsParry/.obra/partes_agora', 'C:/cardsParry/.obra/recebido'
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s, *a, **k): super().__init__(*a, directory=PARTES, **k)
    def do_POST(s):
        rel = urllib.parse.unquote(s.path.lstrip('/'))
        p = os.path.normpath(os.path.join(REC, rel))
        if not p.startswith(os.path.normpath(REC) + os.sep): s.send_response(400); s.end_headers(); return
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, 'wb').write(s.rfile.read(int(s.headers['Content-Length'])))
        s.send_response(200); s.end_headers(); s.wfile.write(b'ok')
http.server.ThreadingHTTPServer(('127.0.0.1', 80), H).serve_forever()
