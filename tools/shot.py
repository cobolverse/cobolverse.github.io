"""Render worlds in headless Chrome: python3 tools/shot.py out.png NAVE 960 540 '{"SCROLL":0}' ['{"next":"SEA"}'] ..."""
import sys, json, base64, threading, http.server, functools, time, os
from playwright.sync_api import sync_playwright
jobs = json.loads(sys.argv[1])
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(H, directory='.'))
threading.Thread(target=srv.serve_forever, daemon=True).start()
with sync_playwright() as p:
    b = p.chromium.launch(executable_path=os.environ.get('CHROME', '/usr/bin/google-chrome'), args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox'])
    pg = b.new_page()
    pg.on('console', lambda m: print('console:', m.text[:1500]) if m.type in ('error', 'warning') and 'GPU stall' not in m.text else None)
    pg.on('pageerror', lambda e: print('pageerror:', str(e)[:800]))
    pg.goto(f'http://127.0.0.1:{srv.server_port}/tools/bench.html'); pg.wait_for_function('window.ready')
    pg.set_default_timeout(600000)
    for j in jobs:
        r = pg.evaluate('([a,b,c,d,e]) => render(a,b,c,d,e)', [j['world'], j.get('w', 960), j.get('h', 540), j.get('v', {}), j.get('opt', {})])
        if 'raw' in r: open(j['out'], 'wb').write(bytes(r['raw'])); print(j['out'], 'raw'); continue
        if 'url' not in r: print(j['out'], r); continue
        open(j['out'], 'wb').write(base64.b64decode(r['url'].split(',')[1]))
        print(j['out'], f"compile {r['compile']:.0f} ms, draw {r['draw']:.0f} ms")
    b.close()
