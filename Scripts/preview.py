#!/usr/bin/env python3
"""Serve only the bundled preview on loopback and open it in the user's browser."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import threading
import webbrowser

preview = Path(__file__).resolve().parent.parent / 'Preview'
handler = partial(SimpleHTTPRequestHandler, directory=str(preview))
server = ThreadingHTTPServer(('127.0.0.1', 0), handler)
url = f'http://127.0.0.1:{server.server_port}/'
print(f'Snowglobe 玩法预览：{url}\n保持此窗口打开；按 Control-C 结束。', flush=True)
threading.Timer(0.7, lambda: webbrowser.open(url)).start()
try:
    server.serve_forever()
except KeyboardInterrupt:
    pass
finally:
    server.server_close()
