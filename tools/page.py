"""Screenshots of the real page: python3 tools/page.py outprefix WxH name=scrollVh ... (reduced motion, so frames hold still)"""
import os, sys, threading, http.server, functools, json
from playwright.sync_api import sync_playwright
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(H, directory='dist'))
threading.Thread(target=srv.serve_forever, daemon=True).start()
pre, size, *shots = sys.argv[1:]; w, h = map(int, size.split('x'))
with sync_playwright() as p:
    b = p.chromium.launch(executable_path=os.environ.get('CHROME', '/usr/bin/google-chrome'), args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox'])
    pg = b.new_page(viewport=dict(width=w, height=h), reduced_motion='reduce')
    pg.on('console', lambda m: print('console:', m.type, m.text[:600]) if m.type in ('error', 'warning') and 'GPU stall' not in m.text and 'GroupMarker' not in m.text else None)
    pg.on('pageerror', lambda e: print('pageerror:', str(e)[:900]))
    pg.goto(f'http://127.0.0.1:{srv.server_port}/')
    pg.wait_for_selector('#screen.on', timeout=120000)
    for s in shots:
        name, at, *js = s.split('=', 2)
        pg.evaluate('y => scrollTo(0, y * innerHeight)', float(at))
        if js: pg.evaluate(js[0])
        pg.wait_for_timeout(2600)
        pg.screenshot(path=f'{pre}{name}.png')
    print('overflow-x', pg.evaluate('document.documentElement.scrollWidth - innerWidth'), 'height', pg.evaluate('document.documentElement.scrollHeight/innerHeight'))
    b.close()
