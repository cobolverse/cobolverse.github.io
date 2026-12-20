"""Does it do what it says? Edits, dials, seeds, names, sound and the no-GPU fallback."""
import os, threading, http.server, functools, sys
from playwright.sync_api import sync_playwright
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(H, directory='dist'))
threading.Thread(target=srv.serve_forever, daemon=True).start()
url = f'http://127.0.0.1:{srv.server_port}/'
bad = 0
def check(name, ok, extra=''):
    global bad; bad += not ok; print('ok  ' if ok else 'FAIL', name, extra)
GL = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox', '--autoplay-policy=no-user-gesture-required']
sys.excepthook = lambda t, e, tb: print('STOPPED', t.__name__, str(e)[:300], 'line', [f.lineno for f in __import__('traceback').extract_tb(tb) if 'behaviour' in f.filename])
with sync_playwright() as p:
    b = p.chromium.launch(executable_path=os.environ.get('CHROME', '/usr/bin/google-chrome'), args=GL)
    def page(motion='reduce', path='', **kw):
        pg = b.new_page(viewport=dict(width=1000, height=740), reduced_motion=motion, **kw); pg.errs = []; pg.set_default_timeout(90000)
        pg.on('console', lambda m: pg.errs.append(m.text[:300]) if m.type == 'error' else None)
        pg.on('pageerror', lambda e: pg.errs.append(str(e)[:500]))
        pg.goto(url + path); return pg
    pg = page(); pg.wait_for_selector('#screen.on', timeout=120000)
    def until(js, arg=None):
        try: pg.wait_for_function(js, arg=arg, timeout=25000)
        except Exception: pass
    said = lambda t: until("t => document.querySelector('.note').textContent.includes(t)", t)
    note = lambda: pg.locator('.note').inner_text()
    go = lambda id, part: pg.evaluate('([id, part]) => { const s = document.getElementById(id); scrollTo(0, s.offsetTop + part * (s.offsetHeight - innerHeight)); }', [id, part])
    pg.wait_for_timeout(6000)
    a = pg.screenshot(); pg.fill('#name', 'ada lovelace'); pg.click('#punch button'); pg.wait_for_timeout(1500)
    check('punching a name changes the window', pg.screenshot() != a, pg.url.split('/')[-1]); pg.screenshot(path='/tmp/t/b_name.png')
    pg.click('#read'); pg.wait_for_timeout(1500)
    ta = pg.locator('#form textarea'); check('form opens on the current world', pg.locator('#form select').input_value() == 'NAVE', note())
    a = pg.screenshot(clip=dict(x=0, y=0, width=500, height=420))
    src = ta.input_value(); ta.fill(src.replace('78 REEL-R               VALUE 1.75.', '78 REEL-R               VALUE 1.15.').replace('78 GREAT-TALL           VALUE 6.6.', '78 GREAT-TALL           VALUE 4.6.')); pg.wait_for_timeout(3500)
    check('an edit recompiles and redraws', pg.screenshot(clip=dict(x=0, y=0, width=500, height=420)) != a, note()); pg.screenshot(path='/tmp/t/b_edit.png')
    ta.fill(src.replace('PERFORM MAKE-DITHER', 'PERFORM MAKE-TEA')); said('MAKE-TEA')
    check('a missing paragraph is an error with a line', 'MAKE-TEA' in note() and 'Line' in note(), note())
    ta.fill(src.replace('05 HOLE              COMP-1', '05 HOLE              PIC X(4)')); said('PIC X'); check('PIC X is refused', 'PIC X' in note(), note())
    pg.click('.back'); pg.wait_for_timeout(2500); check('put it back', ta.input_value() == src and pg.locator('.back').is_disabled(), note())
    # dial: line 18 is "78 BAY VALUE 6.5."
    pg.evaluate("document.querySelector('.sheet').scrollTop = 0"); pg.wait_for_timeout(300); box = ta.bounding_box(); row = [i for i, l in enumerate(src.split('\n')) if '78 OUTER-WALL' in l][0]; line = src.split('\n')[row]; col = line.index('9.7') + 1
    x, y = box['x'] + 12 + col * 7.8 + 3, box['y'] + 4 + row * 19 + 9
    pg.mouse.move(x, y); pg.mouse.down(); pg.mouse.move(x - 20, y, steps=5); pg.mouse.move(x - 25, y); pg.mouse.up(); until("() => !document.querySelector('.back').disabled")
    check('dragging a number turns it', ta.input_value().split('\n')[row] != line, ta.input_value().split('\n')[row].strip()); pg.click('.back')
    pg.click('.shader'); check('shows the GLSL', '#version 300 es' in pg.locator('.glsl').inner_text()); pg.click('.shader')
    for o in ['CHANGE', 'SHRINK', 'BLUR', 'GRADE', 'VERTEX', 'ORGAN']:
        pg.select_option('#form select', o); pg.wait_for_timeout(250); t = ta.input_value(); ta.fill(t + '\n'); until("() => !document.querySelector('.back').disabled")
        check(f'{o} opens and recompiles', 'compiled in' in note(), note()); pg.click('.back')
    pg.click('#form .shut')
    pg.click('#organ'); until("() => document.getElementById('organ').textContent.startsWith('Stop')"); check('organ plays', pg.locator('#organ').inner_text() == 'Stop the organ', pg.locator('#organ').inner_text()); pg.click('#organ')
    go('crustsmith', .26); pg.wait_for_timeout(3000); a = pg.screenshot(); pg.click('#next-seed'); pg.wait_for_timeout(1500)
    check('next seed, next planet', pg.screenshot() != a, pg.url.split('/')[-1])
    # the recording, forwards and backwards
    at = lambda: pg.locator('#trace').inner_text().replace('\n', ' / ')
    go('cobrewind', 23.5 / 30); until("() => document.querySelector('#trace .at').textContent.startsWith('Step 24')"); pg.wait_for_timeout(1500); t = at(); late = pg.screenshot()
    check('step 24 is where the total goes wrong', 'SUBTRACT 25' in t and '564.99 to 539.99' in t, t)
    go('cobrewind', 9.5 / 30); until("() => document.querySelector('#trace .at').textContent.startsWith('Step 10')"); pg.wait_for_timeout(1500); early = pg.screenshot()
    check('scrolling up runs it backwards', '0.00 to 120.50' in at() and early != late, at())
    go('cobrewind', 23.5 / 30); until("() => document.querySelector('#trace .at').textContent.startsWith('Step 24')"); pg.wait_for_timeout(1500); check('and the same step is the same words', at() == t)
    # the loom weaves its own source, and gives way to a program of yours
    go('cobgl', .1); pg.wait_for_timeout(2500); cloth = pg.screenshot(clip=dict(x=0, y=400, width=500, height=300)); pg.click('#read'); pg.wait_for_timeout(2500)
    check('the loom opens', pg.locator('#form select').input_value() == 'LOOM', note())
    a = pg.screenshot(clip=dict(x=0, y=400, width=500, height=300)); src = ta.input_value(); ta.fill(src.replace('COMPUTE', 'QXZJKVW')); pg.wait_for_timeout(2500)
    check('a word changed in the source is a change in the cloth', pg.screenshot(clip=dict(x=0, y=400, width=500, height=300)) != a, note()); pg.click('.back'); pg.wait_for_timeout(2000); pg.click('#form .shut')
    pg.click('#scratch'); until("() => document.getElementById('scratch').textContent.startsWith('Back')"); pg.wait_for_timeout(2500)
    check('write your own opens SCRATCH', pg.locator('#form select').input_value() == 'SCRATCH', note()); a = pg.screenshot(clip=dict(x=0, y=0, width=500, height=420))
    ta.fill(ta.input_value().replace('VALUE 7.', 'VALUE 5.')); pg.wait_for_timeout(2500); check('and draws what you write', pg.screenshot(clip=dict(x=0, y=0, width=500, height=420)) != a, note()); pg.screenshot(path='/tmp/t/b_scratch.png')
    pg.click('#form .shut'); pg.click('#scratch'); pg.mouse.move(5, 5); pg.evaluate('document.activeElement.blur()'); pg.wait_for_timeout(3000); check('back to the loom, as it was', pg.screenshot(clip=dict(x=0, y=400, width=500, height=300)) == cloth and pg.locator('#scratch').inner_text() == 'Write your own')
    pg.evaluate("document.getElementById('answer').scrollIntoView()"); pg.wait_for_timeout(2500)
    for w in ['SERPENT', 'PATIO', 'FERRO', 'CRUST', 'LOOM', 'DANDELION', 'SEA', 'STREAM', 'NAVE']:
        try: pg.evaluate("document.getElementById('verdict').textContent = ''"); pg.click(f'[data-key={w}]'); until("() => /agree/.test(document.getElementById('verdict').textContent)"); t = pg.locator('#verdict').inner_text(); check(f'answer key {w}', float(t.split('%')[0]) > 97, t)
        except Exception as e: check(f'answer key {w}', False, str(e)[:120])
    check('no errors', not pg.errs, str(pg.errs[:4])); pg.close()
    pg = page('no-preference', '?punch=HELLO&seed=42'); pg.wait_for_selector('#screen.on', timeout=120000)
    for i in range(40): pg.mouse.wheel(0, 300); pg.wait_for_timeout(120)
    check('moves without errors', not pg.errs, str(pg.errs[:4])); pg.close(); b.close()
    b = p.chromium.launch(executable_path=os.environ.get('CHROME', '/usr/bin/google-chrome'), args=['--disable-gpu', '--disable-3d-apis', '--no-sandbox'])
    pg = page('no-preference'); pg.wait_for_timeout(2500)
    check('without WebGL it shows stills and says so', 'no WebGL 2' in pg.locator('#notice').inner_text() and 'NAVE.jpg' in pg.evaluate("getComputedStyle(document.getElementById('still')).backgroundImage"), pg.locator('#notice').inner_text())
    pg.evaluate('scrollTo(0, 5 * innerHeight)'); pg.wait_for_timeout(600); check('and the stills follow the page', 'SEA.jpg' in pg.evaluate("getComputedStyle(document.getElementById('still')).backgroundImage")); pg.screenshot(path='/tmp/t/b_still.png')
    check('no errors', not pg.errs, str(pg.errs[:4])); b.close()
sys.exit(bad > 0)
