import { Stage } from './stage.js';
import { CodingForm } from './form.js';
import { Organ } from './organ.js';
import { compile } from '../vendor/cobgl/src/cobgl.js';
import { punch } from './keypunch.js';
import { cleanTitle } from './punchtype.js';
import { isLink, fromLink } from './keep.js';

const PROGRAMS = ['NAVE', 'SERPENT', 'SEA', 'PATIO', 'FERRO', 'CRUST', 'LOOM', 'DANDELION', 'STREAM', 'SCRATCH', 'CHANGE', 'SHRINK', 'BLUR', 'GRADE', 'VERTEX', 'ORGAN', 'SONG'];
const BOOKS = ['FRAME', 'SPACE', 'OPTICS', 'PICTURE'];
// One entry per section, in page order. shift: where the subject sits, so the
// words have room: [sideways on a wide screen, upwards on a tall one].
const WORLDS = [
  { id: 'cobolverse', program: 'NAVE', name: 'COBOLVERSE', glow: 0.40, shift: [0.16, 0.46], mood: 0 },
  { id: 'ourobol', program: 'SERPENT', name: 'OUROBOL', glow: 0.30, shift: [0.42, 0.42], mood: -2 },
  { id: 'cobolc', program: 'SEA', name: 'COBOLC', glow: 0.40, shift: [0.10, 0.45], mood: 5 },
  { id: 'cobolpp', program: 'PATIO', name: 'COBOL++', glow: 0.30, shift: [0.22, 0.42], mood: 2 },
  { id: 'ferrobol', program: 'FERRO', name: 'FERROBOL', glow: 0.35, shift: [0.36, 0.50], mood: -5 },
  { id: 'crustsmith', program: 'CRUST', name: 'CRUSTSMITH', glow: 0.35, shift: [0.46, 0.50], mood: 3 },
  { id: 'cobgl', program: 'LOOM', name: 'COBGL', glow: 0.35, shift: [0.18, 0.30], mood: -3 },
  { id: 'cobrewind', program: 'DANDELION', name: 'COBREWIND', glow: 0.40, shift: [0.40, 0.42], mood: 4, steps: 30 },
  { id: 'kafkafh', program: 'STREAM', name: 'KAFKAFH', glow: 0.40, shift: [0, 0.10], mood: 7 },
  { id: 'stop-run', program: 'NAVE', name: 'STOP RUN', glow: 0.40, shift: [0, 0.10], mood: -4, night: 1, title: 'STOP RUN.' },
];

const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const params = new URLSearchParams(location.search);
const calm = matchMedia('(prefers-reduced-motion: reduce)');
const canvas = $('#screen'), still = $('#still');
const sections = WORLDS.map(w => document.getElementById(w.id));
let title = cleanTitle(params.get('punch') ?? '') || 'COBOLVERSE';
let seed = clamp(parseInt(params.get('seed'), 10) || 1959, 1, 9999);
let held = calm.matches, stage = null, form = null, organ = null, tune = null, current = 0, sources, books;

/* ------------------------------------------------- the deck at the top */
for (const [i, a] of $$('#deck a').entries()) {
  const name = WORLDS[i].name.padEnd(12), holes = [];
  [...name].forEach((c, x) => punch(c).forEach(r => holes.push(`<rect x="${4 + x * 4}" y="${3 + r * 1.75}" width="2" height="1.2"/>`)));
  a.innerHTML = `<svg viewBox="0 0 54 26" aria-hidden="true"><path d="M6 0H54V26H0V6Z"/>${holes.join('')}</svg><span>${a.textContent}</span>`;
}

/* ---------------------------------------------- the way on, then gone */
// The first screen looks finished, so it says there is more below. Once you start, you know.
const onward = $('.onward');
const fade = () => { const o = clamp(1 - scrollY / (innerHeight * 0.25)); onward.style.opacity = o.toFixed(3); onward.style.visibility = o ? '' : 'hidden'; };
addEventListener('scroll', fade, { passive: true }); fade();

/* ------------------------------------------------------- where are we? */
let tops = [], heights = [], vh = innerHeight, eased = scrollY;
function survey() {
  vh = innerHeight;
  tops = sections.map(s => s.getBoundingClientRect().top + scrollY);
  heights = sections.map(s => s.offsetHeight);
}
function place(y) {
  let i = tops.findLastIndex(t => t <= y + 1); if (i < 0) i = 0;
  const p = clamp((y - tops[i]) / Math.max(1, heights[i] - vh));
  const amount = i + 1 < tops.length ? clamp((y + vh - tops[i + 1]) / vh) : 0;
  return { i, p, amount };
}
function arrive(i) {
  current = i;
  $$('#deck a').forEach((a, k) => k === i ? a.setAttribute('aria-current', 'true') : a.removeAttribute('aria-current'));
  organ?.setMood(WORLDS[i].mood);
  if (form && !form.pinned && document.body.classList.contains('reading')) form.show(WORLDS[i].program);
  showStill(i);
}
function showStill(i) {
  const src = `img/${WORLDS[i].program}${WORLDS[i].night ? '-NIGHT' : ''}.jpg`;
  if (still.dataset.src !== src) { still.dataset.src = src; still.style.backgroundImage = `url(${src})`; }
}

/* --------------------------------------------------------------- frames */
const size = { scale: 0.6, ema: 16, n: 0, ceiling: 1, since: 0, dpr: 1 };
const pointer = { x: 0, y: 0, tx: 0, ty: 0 };
let shiftX = 0, clock = 10, last = 0, dirty = true, slow = 0;
for (const kind of ['pointermove', 'pointerdown']) addEventListener(kind, e => { pointer.tx = e.clientX / innerWidth * 2 - 1; pointer.ty = 1 - e.clientY / innerHeight * 2; }, { passive: true });

function fit() {
  // Past about 2.2 million pixels the last pass costs more than it shows.
  const w = canvas.clientWidth, h = canvas.clientHeight;
  size.dpr = Math.min(devicePixelRatio || 1, 2, Math.sqrt(2.2e6 / (w * h)));
  canvas.width = Math.round(w * size.dpr); canvas.height = Math.round(h * size.dpr);
  survey(); dirty = true;
}
function valuesFor(i, p) {
  const w = WORLDS[i], wide = canvas.width > canvas.height * 1.05;
  return {
    CLOCK: clock, SCROLL: calm.matches ? w.steps ? Math.floor(p * w.steps) / w.steps : 0.1 : p, 'POINTER-X': pointer.x, 'POINTER-Y': pointer.y, SEED: seed, NIGHT: w.night ?? 0,
    'SHIFT-X': wide ? w.shift[0] * (1 - shiftX) - 0.42 * shiftX : 0, 'SHIFT-Y': wide ? 0 : w.shift[1] + (document.body.classList.contains('reading') ? 0.55 : 0),
  };
}
function pace(dt, now) {
  // A driver that is linking shaders makes frames late for reasons that have
  // nothing to do with how many pixels there are.
  if (held || dt > 1000 || wake.busy) return;
  size.ema += (dt - size.ema) * 0.08;
  if (++size.n < 45) return;
  if (size.ema > 23 && size.scale > 0.28) { size.ceiling = size.scale; size.since = now; size.scale = Math.max(0.28, size.scale * 0.82); size.n = 0; }
  else if (size.ema < 17.6 && size.scale < Math.min(1, size.ceiling * 0.95)) { size.scale = Math.min(1, size.scale * 1.12); size.n = 0; }
  else if (size.ceiling < 1 && now - size.since > 12000) { size.ceiling = Math.min(1, size.ceiling * 1.2); size.since = now; }   // try again now and then
  else if (size.ema > 60 && ++slow > 40) { slow = 0; hold(true); tell('This is hard work for your GPU, so I’m holding it still. Press “Let it move” if you disagree.', 9000); }
}
function tick(now) {
  requestAnimationFrame(tick);
  if (!stage) return;
  const dt = Math.min(now - last, 1200); last = now;
  if (document.hidden) return;
  if (!held) clock += Math.min(dt, 100) / 1000;
  const y = scrollY;
  eased = calm.matches || Math.abs(y - eased) > vh * 2.5 ? y : eased + (y - eased) * (1 - Math.exp(-dt / 110));
  if (Math.abs(y - eased) < 0.4) eased = y;
  const k = 1 - Math.exp(-dt / 260), panel = document.body.classList.contains('reading') && innerWidth > 900 ? 1 : 0;
  const px = calm.matches ? 0 : pointer.tx, py = calm.matches ? 0 : pointer.ty;
  const moving = Math.abs(px - pointer.x) + Math.abs(py - pointer.y) > 0.002 || Math.abs(shiftX - panel) > 0.002 || eased !== tick.y;
  pointer.x += (px - pointer.x) * k; pointer.y += (py - pointer.y) * k;
  shiftX += (panel - shiftX) * k; if (Math.abs(panel - shiftX) < 0.002) shiftX = panel;      // land, don't hover
  tick.y = eased;

  const { i, p, amount } = place(eased);
  if ((amount > 0.5 ? i + 1 : i) !== current) arrive(amount > 0.5 ? i + 1 : i);
  for (const rec of stage.settle()) { dirty = true; linked(rec); }
  wake(i);
  // Held still, a view is drawn small while it changes and once more, sharp,
  // when it stops.
  const crisp = held && !moving;
  if (crisp && tick.crisp && !dirty) return;

  const want = WORLDS[i].title ?? (amount > 0 && WORLDS[i + 1]?.title) ?? false;
  const t = want || title;
  if (stage.title !== t) stage.setTitle(t);
  const scale = crisp ? 1 : size.scale;
  const w = Math.max(8, Math.round(canvas.width * scale / 8) * 8), h = Math.max(8, Math.round(canvas.height * scale / 8) * 8);
  const next = WORLDS[i + 1];
  const mix = (a, b) => a + (b - a) * amount;
  rest(i, eased); replay(i, p);
  const ok = stage.frame({
    world: WORLDS[i].program, next: next?.program, amount, w, h, values: valuesFor(i, p), nextValues: next && valuesFor(i + 1, 0),
    look: { glow: mix(WORLDS[i].glow, next?.glow ?? 0.4) },
  });
  canvas.classList.toggle('on', ok);
  if (ok) { dirty = false; tick.crisp = crisp; pace(dt, now); }
}
// Past the last window the lights go down, so there is something to read by.
const dim = $('#dim');
function rest(i, y) {
  const past = i === WORLDS.length - 1 ? (y - tops[i]) / vh : 0;
  dim.style.opacity = (0.84 * clamp(past * 1.5 - 0.35)).toFixed(3);
  document.body.classList.toggle('resting', past > 0.75);
}
// The dandelion is a recording of a real run. Say where in it we are.
const trace = $('#trace'), [traceAt, traceCode, traceWatch] = ['.at', 'code', '.watch'].map(s => $(s, trace));
let tape = null;
function replay(i, p) {
  if (!tape || !WORLDS[i].steps) return;
  const n = Math.min(tape.steps.length - 1, Math.floor(p * tape.steps.length));
  if (n === replay.n) return;
  const [line, code, was] = tape.steps[n], now = tape.steps[n + 1]?.[2] ?? was;
  replay.n = n;
  traceAt.textContent = `Step ${n + 1} of ${tape.steps.length}${line ? `, line ${line} of ${tape.program}` : ''}`;
  traceCode.textContent = code;
  traceWatch.textContent = was === now ? `${tape.watch} is ${now}` : `${tape.watch} goes from ${was} to ${now}`;
  trace.classList.toggle('changed', was !== now);
}
// Link the other worlds one at a time, nearest first.
function wake(i) {
  if (wake.busy) { const r = stage.programs.get(wake.busy); if (!stage.poll(r) && !r.failed) return; if ([WORLDS[i], WORLDS[i + 1]].some(w => w?.program === wake.busy)) dirty = true; wake.busy = null; }
  const todo = WORLDS.map((w, k) => [Math.abs(k - i - 0.25), w.program]).sort((a, b) => a[0] - b[0]).map(x => x[1]).find(n => !stage.programs.has(n));
  if (todo) { stage.build(todo, sources[todo]); wake.busy = todo; }
}
function linked(rec) {
  if (rec.name !== form?.name) return;
  if (rec.failed) form.say('That is good COBOL, but your GPU’s own compiler refused it. The last version is still running.', true);
  else form.say(`${rec.out.lines} lines, compiled in ${rec.out.ms.toFixed(1)} ms. Your GPU’s driver took ${Math.round(rec.linkMs)} ms more.`);
}
function tell(text, ms) { const n = $('#notice'); n.textContent = text; n.hidden = false; if (ms) setTimeout(() => { n.hidden = true; }, ms); }
function giveUp(why) {
  stage = null; canvas.classList.remove('on'); document.body.classList.add('stills');
  tell(why);
  const follow = () => { const { i, p, amount } = place(scrollY), k = amount > 0.5 ? i + 1 : i; if (k !== current) arrive(k); rest(i, scrollY); replay(i, p); };
  addEventListener('scroll', follow, { passive: true }); survey(); follow();
}

/* ------------------------------------------------------------- controls */
const holdButton = $('#hold');
function hold(on) { held = on; size.n = 0; holdButton.textContent = on ? 'Let it move' : 'Hold it still'; holdButton.setAttribute('aria-pressed', on); }
holdButton.addEventListener('click', () => hold(!held));
hold(held);

$('#organ').addEventListener('click', async e => {
  const b = e.currentTarget;
  if (!organ) return;
  try { if (organ.playing) organ.stop(); else await organ.start(); } catch { b.textContent = 'No sound here'; b.disabled = true; return; }
  b.textContent = organ.playing ? 'Stop the organ' : 'Play the organ'; b.setAttribute('aria-pressed', organ.playing);
});

// The tune: SONG.cob, the same worklet, its own score in the EDIT ME block.
$('#tune').addEventListener('click', async e => {
  const b = e.currentTarget;
  if (!tune) return;
  try { if (tune.playing) tune.stop(); else await tune.start(); } catch { b.textContent = 'No sound here'; b.disabled = true; return; }
  b.textContent = tune.playing ? 'Stop the tune' : 'Play the tune'; b.setAttribute('aria-pressed', tune.playing);
});

const readButton = $('#read'), panel = $('#form');
function read(on, program) {
  if (!form) return;
  panel.hidden = !on; document.body.classList.toggle('reading', on);
  readButton.setAttribute('aria-expanded', on); readButton.textContent = on ? 'Close the COBOL' : 'Edit the COBOL';
  if (on) { form.pinned = !!program; form.show(program ?? WORLDS[current].program); form.draw(); } else readButton.focus({ preventScroll: true });
}
readButton.addEventListener('click', () => read(panel.hidden));
$('.shut', panel).addEventListener('click', () => read(false));
addEventListener('keydown', e => { if (e.key === 'Escape' && !panel.hidden) read(false); });
// The loom can weave something else: a program small enough to take in at once.
const loom = WORLDS.find(w => w.program === 'LOOM'), scratchButton = $('#scratch');
async function scratch(on) {
  const name = on ? 'SCRATCH' : 'LOOM';
  scratchButton.textContent = on ? 'Back to the loom' : 'Write your own';
  if (on) read(true, 'SCRATCH'); else if (form.name === 'SCRATCH') read(false);
  if (!stage) return;
  // What you saved may not compile, or your GPU may refuse it. Then draw the one that does.
  if (!stage.programs.has(name)) try { stage.build(name, form.text[name]); } catch { stage.build(name, sources[name]); }
  const linking = async () => { while (stage && !stage.has(name) && !stage.programs.get(name).failed) await new Promise(r => setTimeout(r, 30)); };
  await linking();
  if (stage?.programs.get(name).failed) { stage.build(name, sources[name]); await linking(); }
  loom.program = name; dirty = true; showStill(current);
}
scratchButton.addEventListener('click', () => scratch(loom.program === 'LOOM'));
$$('[data-read]').forEach(b => b.addEventListener('click', () => read(true, b.dataset.read)));

// Somebody's program, from a link: go to where it draws, and open it.
async function openLink() {
  let it;
  try { it = await fromLink(location.hash); } catch { it = {}; }
  if (!Object.hasOwn(sources, it.name ?? '')) { tell('That link doesn’t have a whole program in it. Part of it may have been cut off.', 9000); return; }
  form.open(it.name, it.source);
  const at = it.name === 'SCRATCH' ? loom : WORLDS.find(w => w.program === it.name);
  if (at) document.getElementById(at.id).scrollIntoView();
  if (it.name === 'SCRATCH') scratch(true); else read(true, it.name);
  tell('This program came from a link. Change it as you like: what you had saved is safe, and “Put it back” returns to it.', 9000);
}
addEventListener('hashchange', () => { if (!form) return; if (isLink(location.hash)) openLink(); else if (form.linked) form.address().catch(() => {}); });

const share = (k, v, plain) => { const u = new URL(location); v === plain ? u.searchParams.delete(k) : u.searchParams.set(k, v); history.replaceState(null, '', u); };
const nameInput = $('#name');
if (title !== 'COBOLVERSE') nameInput.value = title;
$('#punch').addEventListener('submit', e => {
  e.preventDefault();
  title = cleanTitle(nameInput.value) || 'COBOLVERSE';
  share('punch', title, 'COBOLVERSE'); dirty = true; nameInput.blur();
});

const seedInput = $('#seed');
const plant = n => { seed = clamp(Math.round(n) || 1, 1, 9999); seedInput.value = seed; share('seed', seed, 1959); dirty = true; };
seedInput.value = seed;
seedInput.addEventListener('input', () => { if (seedInput.value) { seed = clamp(+seedInput.value || 1, 1, 9999); dirty = true; } });
seedInput.addEventListener('change', () => plant(+seedInput.value));
$('#next-seed').addEventListener('click', () => plant(seed % 9999 + 1));

/* ------------------------------------------------------ the answer key */
let keyTimes = {};
async function check(program) {
  const out = $('#verdict'), [cpu, gpu, diff] = $$('#answer canvas').map(c => c.getContext('2d', { willReadFrequently: true }));
  $$('#answer [data-key]').forEach(b => b.setAttribute('aria-pressed', b.dataset.key === program));
  const img = new Image(); img.src = `key/${program}.png`; await img.decode();
  const W = img.width, H = img.height;
  for (const c of [cpu, gpu, diff]) { c.canvas.width = W; c.canvas.height = H; }
  cpu.drawImage(img, 0, 0);
  const a = cpu.getImageData(0, 0, W, H).data;
  if (!stage) { out.textContent = 'This is GnuCOBOL’s picture. Yours needs WebGL 2, which this browser doesn’t have.'; return; }
  // Put the original programs back for a moment, or the comparison isn't fair.
  const changed = n => form.ran.has(n) && form.text[n] !== sources[n];
  const edited = changed(program) || (program === 'NAVE' || program === 'SEA') && changed('NAVE');
  if (edited) { out.textContent = 'You have edited this program. Put it back first, or you’d be marking your own homework.'; return; }
  while (!stage.has(program)) { out.textContent = `Waiting for your GPU’s driver to finish with ${program}.`; if (!stage.programs.has(program)) stage.build(program, sources[program]); await new Promise(r => setTimeout(r, 60)); }
  const keep = stage.title; stage.setTitle('COBOLVERSE');
  const t0 = performance.now(), b = stage.develop(program, W, H, { CLOCK: 10, SCROLL: keyTimes[program]?.scroll ?? 0, SEED: 1959 }), ms = performance.now() - t0;
  stage.setTitle(keep); dirty = true;
  const d = new Uint8ClampedArray(b.length); let same = 0, near = 0, far = 0;
  for (let i = 0; i < b.length; i += 4) {
    const e = Math.max(Math.abs(a[i] - b[i]), Math.abs(a[i + 1] - b[i + 1]), Math.abs(a[i + 2] - b[i + 2]));
    if (e === 0) same++; else if (e <= 2) near++; else far++;
    d[i] = d[i + 1] = d[i + 2] = e * 16; d[i + 3] = 255;
  }
  gpu.putImageData(new ImageData(b, W, H), 0, 0); diff.putImageData(new ImageData(d, W, H), 0, 0);
  const n = x => x.toLocaleString('en-US'), s = keyTimes[program]?.cpuSeconds, pct = x => x === W * H ? '100' : (Math.floor(1000 * x / (W * H)) / 10).toFixed(1);
  out.textContent = `${pct(same + near)}% of ${n(W * H)} pixels agree: ${n(same)} exactly and ${n(near)} to within 2 in 255. ${far ? `${n(far)} differ${far === 1 ? 's' : ''} by more, where something sharp like a coastline falls between one rounding and the next.` : 'None differ by more.'} ${s ? `GnuCOBOL needed ${s < 120 ? `${s} seconds` : `${Math.round(s / 60)} minutes`} of CPU time. Your GPU needed ${ms < 10 ? ms.toFixed(1) : Math.round(ms)} ms.` : ''}`;
}
$$('#answer [data-key]').forEach(b => b.addEventListener('click', () => check(b.dataset.key)));

/* ---------------------------------------------------------------- begin */
const text = u => fetch(u).then(r => { if (!r.ok) throw new Error(`${u}: ${r.status}`); return r.text(); });
const load = async (names, dir, ext) => Object.fromEntries(await Promise.all(names.map(async n => [n, await text(`${dir}/${n}.${ext}`)])));

async function begin() {
  survey(); arrive(place(scrollY).i);
  [sources, books, keyTimes, tape] = await Promise.all([load(PROGRAMS, 'cob', 'cob'), load(BOOKS, 'cob/copy', 'cpy'), fetch('key/key.json').then(r => r.json()).catch(() => ({})), fetch('key/ledger.json').then(r => r.json()).catch(() => null)]);
  trace.hidden = !tape; replay(WORLDS.findIndex(w => w.steps), 0);
  organ = new Organ(sources.ORGAN); organ.mood = WORLDS[current].mood;
  tune = new Organ(sources.SONG);
  let failed = null;
  try { stage = new Stage(canvas, { sources, books, title }); } catch (e) { if (!/^no-/.test(e.message)) throw e; failed = e; }
  form = new CodingForm(panel, {
    sources,
    onPick(name) {
      if (name !== 'SCRATCH') return;
      scratch(true); document.getElementById(loom.id).scrollIntoView();
    },
    onEdit(name, src, fresh) {
      if (name === 'SONG') return fresh ? tune.compile(src) : tune.replace(src);
      if (name === 'ORGAN') return fresh ? organ.compile(src) : organ.replace(src);
      if (fresh || !stage) return stage?.pending.get(name)?.out ?? stage?.programs.get(name)?.out ?? compile(src, { books, file: name });
      // These two are drawn from their own text, so they change even if it doesn't compile.
      if (name === 'NAVE' || name === 'LOOM') { stage.setDeck(src, name); dirty = true; }
      if (name === 'VERTEX') return compile(src, { books, file: name });
      return stage.build(name, src).out;
    },
  });
  $('#tools').hidden = false;
  const linked = isLink(location.hash);
  if (failed) { if (linked) openLink(); giveUp('This browser has no WebGL 2, so these are stills. The COBOL is the same.'); return; }
  canvas.addEventListener('webglcontextlost', e => { e.preventDefault(); giveUp('The GPU went away. Reload the page to call it back.'); });
  stage.setDeck(sources.LOOM, 'LOOM');
  fit(); addEventListener('resize', fit);
  new ResizeObserver(survey).observe(document.body);
  eased = scrollY; last = performance.now(); requestAnimationFrame(tick);
  const counter = $('#calls');
  setInterval(() => { if (stage) counter.textContent = stage.calls.toLocaleString('en-US'); }, 120);
  const io = new IntersectionObserver(es => { if (es.some(e => e.isIntersecting)) { io.disconnect(); check('NAVE'); } }, { rootMargin: '200px' });
  io.observe($('#answer'));
  if (linked) openLink();
}
begin();
