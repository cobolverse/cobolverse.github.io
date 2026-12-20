// The compiler agreement board: tonight's cross-tool run, from crustsmith.
// crustsmith's nightly workflow (.github/workflows/cross-tool.yml) writes
// agreement.json and its Pages site serves it next door, at
// /crustsmith/agreement.json, so this is a same-origin fetch. The page stays
// whole without it: the board just says where the numbers would come from.
// This file is the only part of the page that isn't COBOL. It draws a table.

const SRC = 'crustsmith/agreement.json';
const NIGHTS = 30;
const SVG = 'http://www.w3.org/2000/svg';

function el(tag, attrs = {}, ...kids) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k === 'class') e.className = v; else e.setAttribute(k, v);
  }
  for (const k of kids) if (k != null) e.append(k);
  return e;
}

function svg(tag, attrs = {}) {
  const e = document.createElementNS(SVG, tag);
  for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v);
  return e;
}

const pct = x => x == null ? '–' : `${(100 * x).toFixed(x === 1 ? 0 : 1)}%`;
const link = (href, text) => el('a', { href }, text);

function meter(x) {
  const m = el('div', { class: 'meter', role: 'img', 'aria-label': `${pct(x)} agree` });
  const bar = el('span');
  bar.style.width = `${Math.max(0, Math.min(1, x || 0)) * 100}%`;
  m.append(bar);
  return m;
}

// one compiler's agreement over the last NIGHTS nights, 0% to 100%
function spark(history, name) {
  const pts = history.slice(-NIGHTS)
    .map(h => ({ date: h.date, a: h.compilers?.[name]?.agreement }))
    .filter(p => p.a != null);
  const W = 120, H = 28, pad = 4;
  const s = svg('svg', { class: 'spark', width: W, height: H, viewBox: `0 0 ${W} ${H}`,
    role: 'img', 'aria-label': `Agreement on the last ${pts.length} nights` });
  if (!pts.length) return s;
  const x = i => pts.length === 1 ? W - pad : pad + (W - 2 * pad) * i / (pts.length - 1);
  const y = a => pad + (H - 2 * pad) * (1 - a);
  if (pts.length > 1) {
    s.append(svg('path', { d: pts.map((p, i) => `${i ? 'L' : 'M'}${x(i).toFixed(1)} ${y(p.a).toFixed(1)}`).join('') }));
  }
  pts.forEach((p, i) => {
    // a hit target bigger than the mark, with the night's number as its tooltip
    const hit = svg('circle', { class: 'hit', cx: x(i), cy: y(p.a), r: 7, tabindex: i === pts.length - 1 ? 0 : -1 });
    const t = svg('title'); t.textContent = `${p.date}: ${pct(p.a)}`; hit.append(t);
    s.append(hit);
    s.append(svg('circle', { cx: x(i), cy: y(p.a), r: i === pts.length - 1 ? 3 : 0 }));
  });
  return s;
}

function found(row) {
  if (!row.failures?.length) return row.agree === row.programs ? 'Nothing' : null;
  const ul = el('ul', { class: 'bugs' });
  for (const f of row.failures.slice(0, 3)) {
    const what = { DIFF: 'wrong output', MISMATCH: 'wrong output', CRASH: 'crash', BROKEN: 'build failure',
      CFAIL: 'compile failure', REJECT: 'refused', TIMEOUT: 'too slow' }[f.kind] || f.kind;
    const size = f.reduced_lines ? `, ${f.reduced_lines} lines` : '';
    ul.append(el('li', {}, f.issue ? link(f.issue, `${what}${size}`) : `${what}${size} (seed ${f.seed})`));
  }
  return ul;
}

function render(doc) {
  const box = document.getElementById('board');
  const rows = doc.compilers || [];
  const head = el('tr', {},
    el('th', { scope: 'col' }, 'Compiler'),
    el('th', { scope: 'col' }, 'Agrees'),
    el('th', { scope: 'col', class: 'n wide' }, 'Programs'),
    el('th', { scope: 'col', class: 'n' }, 'Wrong'),
    el('th', { scope: 'col', class: 'n wide' }, 'Refused'),
    el('th', { scope: 'col', class: 'wide' }, `Last ${NIGHTS} nights`),
    el('th', { scope: 'col' }, 'Found tonight'));
  const body = el('tbody');
  for (const r of rows) {
    const name = r.repo ? link(`https://github.com/${r.repo}`, r.label) : r.label;
    body.append(el('tr', {},
      el('th', { scope: 'row', class: 'name' }, name, el('span', { class: 'ref' }, `${r.fuzzer} vs ${r.reference}`)),
      el('td', { title: `${r.agree} of ${r.programs} programs` }, meter(r.agreement), pct(r.agreement)),
      el('td', { class: 'n wide' }, String(r.programs)),
      el('td', { class: 'n' }, String(r.wrong)),
      el('td', { class: 'n wide' }, String(r.rejected + (r.timeout || 0))),
      el('td', { class: 'wide' }, spark(doc.history || [], r.name)),
      el('td', {}, found(r))));
  }
  const table = el('table', {}, el('caption', { class: 'quiet' }, `Night of ${doc.date}`), el('thead', {}, head), body);
  table.querySelector('caption').style.cssText = 'caption-side: bottom; text-align: left; padding-top: .6rem';
  const seeds = rows[0]?.seeds;
  const stamp = el('p', { class: 'quiet stamp' },
    seeds ? `Seeds ${seeds[0]}–${seeds[1]}, every compiler at its current main. ` : '',
    doc.run ? link(doc.run, 'The run') : '', doc.run ? ', ' : '',
    link(SRC, 'the numbers'), ' and ',
    link('https://github.com/search?q=org%3Acobolverse+label%3Across-tool&type=issues', 'every issue it filed'), '.');
  box.replaceChildren(table, stamp);
}

fetch(SRC)
  .then(r => { if (!r.ok) throw new Error(r.status); return r.json(); })
  .then(render)
  .catch(() => {
    const box = document.getElementById('board');
    box.replaceChildren(el('p', { class: 'quiet' },
      'The first nightly run hasn’t published yet. When it has, its numbers appear here, from ',
      link(SRC, 'crustsmith/agreement.json'), '.'));
  });
