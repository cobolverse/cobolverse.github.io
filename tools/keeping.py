"""Is what you write kept? Reloads, links, broken programs, and the buttons at the top (serves dist/)."""
import os, threading, http.server, functools, sys
from playwright.sync_api import sync_playwright
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(H, directory='dist'))
threading.Thread(target=srv.serve_forever, daemon=True).start()
url = f'http://localhost:{srv.server_port}/'; shots = os.environ.get('SHOTS'); bad = 0
def check(name, ok, extra=''):
    global bad; bad += not ok; print('ok  ' if ok else 'FAIL', name, extra, flush=True)
with sync_playwright() as p:
    b = p.chromium.launch(executable_path=os.environ.get('CHROME', '/usr/bin/google-chrome'), args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox'])
    errs = []
    def person():
        c = b.new_context(viewport=dict(width=1000, height=740), reduced_motion='reduce'); c.grant_permissions(['clipboard-read', 'clipboard-write'], origin=url); c.set_default_timeout(60000)
        return c
    def visit(c, at=''):
        pg = c.new_page(); pg.on('pageerror', lambda e: errs.append(str(e)[:300])); pg.goto(url + at); pg.wait_for_selector('#tools:not([hidden])'); return pg
    area = lambda pg: pg.locator('#form textarea'); note = lambda pg: pg.locator('.note').inner_text()
    def scratch(pg):
        pg.evaluate("document.getElementById('scratch').click()"); pg.wait_for_selector('#form:not([hidden])'); pg.wait_for_function("document.querySelector('#form select').value === 'SCRATCH'")
    def write(pg, text): area(pg).fill(text); pg.wait_for_timeout(600)

    ada = person(); pg = visit(ada)
    check('two ways in, under the headline', pg.locator('h1 + .ways a').evaluate_all('a => a.map(x => new URL(x.href).pathname + new URL(x.href).hash)') == ['/cobolc/#doom', '/cobweb/'])
    scratch(pg); stock = area(pg).input_value(); mine = stock.replace('VALUE 7.', 'VALUE 5.'); write(pg, mine)
    pg.reload(); pg.wait_for_selector('#tools:not([hidden])'); scratch(pg); pg.wait_for_timeout(600)
    check('a program is still there after a reload', area(pg).input_value() == mine, note(pg))
    check('and it is the one running', pg.evaluate("() => !document.querySelector('.back').disabled") and 'compiled in' in note(pg))
    pg.click('.copy'); pg.wait_for_function("document.querySelector('.note').textContent.includes('copied')"); link = pg.evaluate('navigator.clipboard.readText()')
    check('Copy link copies a link', '#cob=SCRATCH.' in link, f'{len(link)} characters')
    if shots: pg.screenshot(path=f'{shots}/editor.png')

    bob = person(); pg = visit(bob); scratch(pg); his = stock.replace('VALUE 26.0', 'VALUE 9.0'); write(pg, his)
    pg.goto('about:blank'); pg.goto(link); pg.wait_for_selector('#form:not([hidden])'); pg.wait_for_timeout(800)
    check('the link opens the program', area(pg).input_value() == mine, pg.locator('#notice').inner_text())
    more = mine.replace('VALUE 0.7', 'VALUE 0.2'); write(pg, more); pg.reload(); pg.wait_for_selector('#form:not([hidden])'); pg.wait_for_timeout(800)
    check('changes to it survive a reload', area(pg).input_value() == more)
    pg.click('.back'); pg.wait_for_timeout(500)
    check('Put it back returns to your own', area(pg).input_value() == his and '#cob' not in pg.url)
    pg.click('.back'); pg.wait_for_timeout(500)
    check('and then to the original', area(pg).input_value() == stock and pg.locator('.back').is_disabled() and pg.evaluate('localStorage.length') == 0)
    pg.evaluate('h => { location.hash = h; }', link.split('#')[1]); pg.wait_for_timeout(1000)
    check('a link pasted over the open page works', area(pg).input_value() == mine)
    pg.evaluate("location.hash = '#cobolc'"); pg.wait_for_timeout(1000)
    check('going to another world keeps the program in the address', '#cob=' in pg.url)
    pg.goto('about:blank'); pg.goto(link[:-40]); pg.wait_for_selector('#notice:not([hidden])')
    check('half a link says so', 'cut off' in pg.locator('#notice').inner_text())

    eve = person(); pg = visit(eve); scratch(pg); write(pg, stock.replace('MOVE 0 TO', 'MVOE 0 TO')); pg.reload(); pg.wait_for_selector('#tools:not([hidden])'); scratch(pg); pg.wait_for_timeout(800)
    check('a broken program is kept too, with its error', 'MVOE' in area(pg).input_value() and 'Line' in note(pg), note(pg))
    pg.wait_for_selector('#screen.on'); check('and the page still draws', True)

    for w, h in [(1280, 800), (390, 844), (360, 640)]:
        pg = visit(person()); pg.set_viewport_size(dict(width=w, height=h)); pg.wait_for_selector('#screen.on'); pg.wait_for_timeout(1500)
        r = pg.evaluate("() => [document.documentElement.scrollWidth - innerWidth, document.querySelector('.ways').getBoundingClientRect().bottom <= innerHeight, document.querySelector('h1').getBoundingClientRect().top]")
        check(f'{w}x{h}: fits, with the buttons on the first screen', r[0] <= 0 and r[1] and r[2] > 60, str(r))
        if shots: pg.screenshot(path=f'{shots}/top-{w}.png')
        if shots and w != 360:
            pg.evaluate("document.getElementById('thanks').scrollIntoView()"); pg.wait_for_timeout(1500); pg.screenshot(path=f'{shots}/thanks-{w}.png')
    check('no errors', not errs, str(errs[:4])); b.close()
sys.exit(bad > 0)
