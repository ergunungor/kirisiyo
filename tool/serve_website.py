"""website/ klasörünü yerelde sunar; Firebase gibi bilinmeyen yolları index.html'e yönlendirir."""
import http.server
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'website')


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def send_head(self):
        if not os.path.exists(self.translate_path(self.path)):
            self.path = '/index.html'
        return super().send_head()

    def end_headers(self):
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()


http.server.ThreadingHTTPServer(('127.0.0.1', 8090), Handler).serve_forever()
