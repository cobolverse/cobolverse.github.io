"""Render each repository's GitHub social preview (1280x640) into img/social/<repo>.jpg.

The project's world (or the cathedral at night) behind it, its name and menu line, and its
card from data/projects.dat punched in IBM 029 code. Needs Pillow and fontTools (pip install
pillow fonttools brotli). Reads build/stats.dat for which repositories have Pages (make stats).
Upload each one at github.com/cobolverse/<repo>/settings, "Social preview": GitHub has no API for it.
  python3 tools/social.py            # every repository
  python3 tools/social.py cobls      # just one
"""
import base64, io, os, re, sys
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

W, H = 1280, 640
WORLD = {'cobolverse.github.io': 'NAVE', 'ourobol': 'SERPENT', 'cobolc': 'SEA', 'cobolpp': 'PATIO',
         'ferrobol': 'FERRO', 'crustsmith': 'CRUST', 'cobgl': 'LOOM', 'cobrewind': 'DANDELION', 'kafkafh': 'STREAM'}
ROWS = [12, 11, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
SPECIAL = {'&': [12], '-': [11], '/': [0, 1], '.': [12, 3, 8], ',': [0, 3, 8], ':': [2, 8],
           '+': [12, 6, 8], '(': [12, 5, 8], ')': [11, 5, 8]}


def font(path, size, cache={}):
    """The site's own woff2 type, unpacked once for Pillow."""
    if path not in cache:
        raw = open(path, 'rb').read()
        if path.endswith('.b64'):
            raw = base64.b64decode(raw)
        f = TTFont(io.BytesIO(raw)); f.flavor = None
        out = io.BytesIO(); f.save(out); cache[path] = out.getvalue()
    return ImageFont.truetype(io.BytesIO(cache[path]), size)


def punches(c):
    """IBM 029 keypunch code: zone punch (12, 11, 0) plus a digit punch."""
    if c == ' ': return []
    if c.isdigit(): return [int(c)]
    if 'A' <= c <= 'I': return [12, ord(c) - 64]
    if 'J' <= c <= 'R': return [11, ord(c) - 73]
    if 'S' <= c <= 'Z': return [0, ord(c) - 81]
    if c in SPECIAL: return SPECIAL[c]
    sys.exit(f'social: {c!r} has no 029 code. Keep the card column of data/projects.dat 029-safe.')


def card(text):
    cw, ch, s = 1180, 272, 2                      # drawn at twice the size, then shrunk
    im = Image.new('RGBA', (cw * s, ch * s)); d = ImageDraw.Draw(im)
    d.polygon([(34 * s, 0), (cw * s, 0), (cw * s, ch * s), (0, ch * s), (0, 34 * s)], fill=(238, 226, 196, 255))
    col = (cw - 40) * s / 80; x0 = 20 * s; top = 38 * s; rh = (ch * s - top - 12 * s) / 12
    digits = font('fonts/plex-mono-400.woff2', 9 * s); printed = font('fonts/plex-mono-400.woff2', 15 * s)
    for r, row in enumerate(ROWS[2:], 2):
        for c in range(80):
            d.text((x0 + col * (c + .5), top + rh * (r + .5)), str(row), font=digits, fill=(180, 120, 100, 200), anchor='mm')
    d.line([(x0, top - 4 * s), (cw * s - x0, top - 4 * s)], fill=(200, 150, 130, 160), width=s)
    for c, letter in enumerate(text[:80]):
        cx = x0 + col * (c + .5)
        d.text((cx, 20 * s), letter, font=printed, fill=(40, 34, 28, 255), anchor='mm')
        for p in punches(letter):                 # a hole is a hole: the world shows through
            cy = top + rh * (ROWS.index(p) + .5)
            d.rectangle([cx - col * .28, cy - rh * .36, cx + col * .28, cy + rh * .36], fill=(0, 0, 0, 0))
    return im.resize((cw, ch), Image.LANCZOS)


def render(repo, line, url, text, out):
    bg = Image.open(f'img/{WORLD.get(repo, "NAVE-NIGHT")}.jpg').convert('RGB')
    k = max(W / bg.width, H / bg.height); bg = bg.resize((int(bg.width * k) + 1, int(bg.height * k) + 1))
    x, y = (bg.width - W) // 2, (bg.height - H) // 2
    bg = ImageEnhance.Brightness(bg.crop((x, y, x + W, y + H))).enhance(.55)
    fade = Image.linear_gradient('L').rotate(90).resize((W, H)).point(lambda v: 90 + v * .6)
    im = Image.composite(bg, Image.new('RGB', (W, H), (8, 6, 14)), fade).convert('RGBA')
    d = ImageDraw.Draw(im)
    d.text((62, 40), 'COBOLVERSE', font=font('fonts/3270.woff2.b64', 40), fill=(244, 196, 96))
    name, size = ('cobolverse' if repo == 'cobolverse.github.io' else repo), 118
    while d.textlength(name, font=font('fonts/grenze-600.woff2', size)) > W - 124: size -= 4
    d.text((58, 70), name, font=font('fonts/grenze-600.woff2', size), fill=(255, 250, 240))
    d.text((64, 214), line, font=font('fonts/plex-mono-400.woff2', 32), fill=(236, 230, 220))
    d.text((W - 62, 48), url, font=font('fonts/plex-mono-400.woff2', 22), fill=(220, 200, 160), anchor='rm')
    c = card(text).rotate(1.2, resample=Image.BICUBIC, expand=True)
    shadow = Image.new('RGBA', c.size, (0, 0, 0, 160)); shadow.putalpha(c.split()[3].point(lambda v: v * .6))
    im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(8)), (56, 316)); im.alpha_composite(c, (46, 300))
    im.convert('RGB').save(out, quality=86, progressive=True)


def main():
    os.chdir(os.path.join(os.path.dirname(__file__), '..'))
    pages = {l.split('|')[0] for l in open('build/stats.dat') if l.rstrip('\n').endswith('|Y')}
    worlds = set(re.findall(r'<section id="([a-z0-9-]+)" class="world">', open('site/index.html.in').read()))
    jobs = [('cobolverse.github.io', 'COBOL compilers, tools and worlds', 'cobolverse.github.io',
             'COBOLVERSE. COMPILERS, TOOLS AND WORLDS, ALL IN COBOL.')]
    for l in open('data/projects.dat'):
        if l.startswith('*'): continue
        repo, owner, _, line, text, _ = [f.strip() for f in l.split('|')]
        if owner != 'cobolverse': continue
        url = f'cobolverse.github.io/{repo}' if repo in pages else \
              f'cobolverse.github.io/#{repo}' if repo in worlds else f'cobolverse.github.io/#job-{repo}'
        jobs.append((repo, line, url, text))
    os.makedirs('img/social', exist_ok=True)
    for repo, line, url, text in jobs:
        if len(sys.argv) > 1 and repo not in sys.argv[1:]: continue
        render(repo, line, url, text, f'img/social/{repo}.jpg'); print(f'img/social/{repo}.jpg')


main()
