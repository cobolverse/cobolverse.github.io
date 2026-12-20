// The coding form: read the COBOL, change it, and watch the world change.
import { CobolError } from '../vendor/cobgl/src/cobgl.js';

const VERBS = /^(?:MOVE|COMPUTE|ADD|SUBTRACT|MULTIPLY|DIVIDE|IF|ELSE|END-IF|EVALUATE|WHEN|OTHER|END-EVALUATE|PERFORM|END-PERFORM|VARYING|FROM|BY|UNTIL|TIMES|SET|TO|TRUE|INTO|INITIALIZE|CONTINUE|EXIT|PARAGRAPH|CYCLE|GOBACK|COPY|REPLACING|FUNCTION|AND|OR|NOT|USING)$/;
const HEADS = /^(?:IDENTIFICATION|ENVIRONMENT|CONFIGURATION|DATA|PROCEDURE|WORKING-STORAGE|LOCAL-STORAGE|LINKAGE|DIVISION|SECTION|PROGRAM-ID|SOURCE-COMPUTER|OBJECT-COMPUTER)$/;
const esc = s => s.replace(/[&<>]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));

function ink(line, n) {
  const seq = line.slice(0, 6).trim() ? esc(line.slice(0, 6)) : `<i class="s">${String(n * 10).padStart(6, '0')}</i>`;
  const ind = line[6] ?? '', rest = line.slice(7, 72), past = line.slice(72);
  let body;
  if (ind === '*' || ind === '/') body = `<i class="c">${esc(rest)}</i>`;
  else body = rest.replace(/"[^"]*"|[A-Za-z0-9](?:[\w-]*[A-Za-z0-9])?(?:\.\d+)?|[&<>]/g, t => {
    if (/^\d+(\.\d+)?$/.test(t)) return `<i class="n">${t}</i>`;
    if (t[0] === '"') return `<i class="n">${esc(t)}</i>`;
    const u = t.toUpperCase();
    return HEADS.test(u) ? `<i class="h">${t}</i>` : VERBS.test(u) ? `<i class="v">${t}</i>` : esc(t);
  });
  return seq + (ind === '*' || ind === '/' ? `<i class="c">${ind}</i>` : esc(ind)) + body + (past ? `<i class="x">${esc(past)}</i>` : '');
}

export class CodingForm {
  constructor(root, { sources, onEdit, onPick }) {
    this.root = root; this.original = sources; this.text = { ...sources };
    const $ = s => root.querySelector(s);
    this.pick = $('select'); this.area = $('textarea'); this.ink = $('.ink'); this.sheet = $('.sheet'); this.note = $('.note');
    this.back = $('.back'); this.shader = $('.shader'); this.glsl = $('.glsl');
    this.onEdit = onEdit;
    this.area.addEventListener('input', () => { this.draw(); this.later(260); });
    this.pick.addEventListener('change', () => { this.pinned = true; this.show(this.pick.value); onPick?.(this.pick.value); });
    this.back.addEventListener('click', () => { this.area.value = this.original[this.name]; this.draw(); this.send(); });
    this.shader.addEventListener('click', () => this.flip(this.glsl.hidden));
    this.scrubbing();
  }
  flip(on) {
    this.glsl.hidden = !on; this.sheet.hidden = on;
    this.shader.textContent = on ? 'Show the COBOL' : 'Show what it compiles to';
    this.shader.setAttribute('aria-pressed', on);
    if (on) this.glsl.textContent = this.output ?? '';
  }
  show(name) {
    if (this.name === name) return;
    clearTimeout(this.timer);
    this.name = name; this.pick.value = name;
    this.area.value = this.text[name]; this.badLine = 0;
    this.draw(); this.sheet.scrollTop = 0;
    this.send(true);
  }
  later(ms) { clearTimeout(this.timer); this.timer = setTimeout(() => this.send(), ms); }
  send(fresh) {
    const src = this.area.value; this.text[this.name] = src;
    this.back.disabled = src === this.original[this.name];
    try {
      const r = this.onEdit(this.name, src, fresh);
      this.output = r.code; if (!this.glsl.hidden) this.glsl.textContent = r.code;
      this.badLine = 0;
      this.say(`${r.lines} lines, compiled in ${r.ms < 10 ? r.ms.toFixed(1) : Math.round(r.ms)} ms.`);
    } catch (e) {
      if (!(e instanceof CobolError)) throw e;
      const here = e.file === this.name;
      this.badLine = here ? e.line : 0;
      this.say(`${here ? '' : `Copybook ${e.file}, `}${here ? 'Line' : 'line'} ${e.line}${here ? ` (${String(e.line * 10).padStart(6, '0')})` : ''}: ${e.message}`, true);
    }
    this.draw();
  }
  say(text, bad) { this.note.textContent = text; this.note.classList.toggle('bad', !!bad); }
  draw() {
    const lines = this.area.value.split('\n');
    this.ink.innerHTML = lines.map((l, i) => `<span${i + 1 === this.badLine ? ' class="bad"' : ''}>${ink(l, i + 1) || ' '}\n</span>`).join('');
    this.area.style.height = this.ink.offsetHeight + 'px';
  }

  // Press a number and drag sideways to turn it like a dial.
  scrubbing() {
    const at = e => {
      const r = this.area.getBoundingClientRect(), cs = this.metrics ??= this.measure();
      const row = Math.floor((e.clientY - r.top - cs.padT) / cs.lh), col = Math.floor((e.clientX - r.left - cs.padL) / cs.cw);
      const line = this.area.value.split('\n')[row];
      if (!line || line[6] === '*' || col < 7) return null;
      for (const m of line.matchAll(/(?<![\w-])-?\d+(?:\.\d+)?(?![\w-])/g)) if (col >= m.index && col < m.index + m[0].length && m.index > 11) return { row, start: m.index, text: m[0] };
      return null;
    };
    let drag = null;
    this.area.addEventListener('pointermove', e => {
      if (!drag) { this.area.style.cursor = e.pointerType === 'mouse' && at(e) ? 'ew-resize' : ''; return; }
      const dx = e.clientX - drag.x;
      if (!drag.live && Math.abs(dx) < 4) return;
      drag.live = true;
      const places = (drag.text.split('.')[1] ?? '').length, unit = places ? 10 ** -Math.min(places, 3) : 1;
      const size = Math.abs(+drag.text) || unit * 10;
      let v = +drag.text + (places ? dx * Math.max(unit, size * 0.008) : Math.round(dx / 7));
      if (!drag.text.startsWith('-') && +drag.text >= 0) v = Math.max(0, v);
      const lines = drag.base.split('\n'), l = lines[drag.row];
      let s = v.toFixed(places); s = s.padEnd(drag.text.length);
      lines[drag.row] = l.slice(0, drag.start) + s.trimEnd() + l.slice(drag.start + drag.text.length);
      this.area.value = lines.join('\n'); this.draw(); this.later(60);
      e.preventDefault();
    });
    this.area.addEventListener('pointerdown', e => {
      const hit = e.pointerType === 'mouse' && e.button === 0 && at(e);
      if (hit) { drag = { ...hit, x: e.clientX, base: this.area.value }; this.area.setPointerCapture(e.pointerId); this.area.classList.add('dial'); }
    });
    const end = () => { drag = null; this.area.classList.remove('dial'); };
    this.area.addEventListener('pointerup', end); this.area.addEventListener('pointercancel', end);
    addEventListener('resize', () => { this.metrics = null; });
  }
  measure() {
    const cs = getComputedStyle(this.area), c = document.createElement('canvas').getContext('2d');
    c.font = `${cs.fontSize} ${cs.fontFamily}`;
    return { cw: c.measureText('0'.repeat(100)).width / 100, lh: parseFloat(cs.lineHeight), padL: parseFloat(cs.paddingLeft), padT: parseFloat(cs.paddingTop) };
  }
}
