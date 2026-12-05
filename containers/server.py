import http.server
import socketserver
import threading
import sys

class Handler8080(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(b"<html><body><h1>TP Iptables - Server Port 8080 (AUTHORIZED)</h1><p>Status: OK</p></body></html>")
    def log_message(self, format, *args):
        print(f"[Port 8080] {format % args}", flush=True)

class Handler9090(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(b"<html><body><h1>TP Iptables - Server Port 9090 (BLOCKED)</h1><p>Status: SHOULD NOT BE REACHABLE</p></body></html>")
    def log_message(self, format, *args):
        print(f"[Port 9090] {format % args}", flush=True)

def run_server(port, handler_class):
    with socketserver.TCPServer(("", port), handler_class) as httpd:
        print(f"Serving HTTP on port {port}...", flush=True)
        httpd.serve_forever()

if __name__ == "__main__":
    t1 = threading.Thread(target=run_server, args=(8080, Handler8080), daemon=True)
    t2 = threading.Thread(target=run_server, args=(9090, Handler9090), daemon=True)
    t1.start()
    t2.start()
    t1.join()
    t2.join()
