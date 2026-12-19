# Local test server for webapi retries.  Per-path request counters:
#   /ok      always 200
#   /alt     fails (502) on every even-numbered request
#   /mixed   fails (503) on requests 2, 3 and 4 (one whole poll after retries)
#   /down    always 503
#   /notfound always 404
#   /quit    stops the server
# Used by test_webapi_retry.do; not part of the package.
import http.server, json, os, sys, threading
count = {}
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _go(self):
        p = self.path.split("?")[0]
        if p == "/quit":
            self.send_response(200); self.end_headers(); self.wfile.write(b"{}")
            threading.Timer(0.2, lambda: os._exit(0)).start(); return
        count[p] = count.get(p, 0) + 1
        n = count[p]
        fail = {"/alt": n % 2 == 0, "/mixed": n in (2, 3, 4), "/down": True,
                "/notfound": False}.get(p, False)
        if p == "/notfound":
            self.send_response(404); self.end_headers(); self.wfile.write(b"nope"); return
        if fail:
            self.send_response(503 if p != "/alt" else 502); self.end_headers()
            self.wfile.write(b"<html>busy</html>"); return
        body = json.dumps({"path": p, "n": n}).encode()
        self.send_response(200); self.send_header("Content-Type", "application/json")
        self.end_headers(); self.wfile.write(body)
    do_GET = _go
    do_POST = _go
http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
