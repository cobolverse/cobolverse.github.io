// The stage: everything WebGL. It compiles COBOL programs, hands them their
// LINKAGE SECTION, and runs them one after another. There is no GLSL in here.
import { compile } from '../vendor/cobgl/src/cobgl.js';
import { punchDeck, punch } from './keypunch.js';
import { punchTitle } from './punchtype.js';

const PUMP = ['VERTEX', 'SHRINK', 'BLUR', 'CHANGE', 'GRADE'];

export class Stage {
  constructor(canvas, { sources, books, title = 'COBOLVERSE' }) {
    const gl = canvas.getContext('webgl2', { alpha: false, antialias: false, depth: false, stencil: false, powerPreference: 'high-performance', preserveDrawingBuffer: false });
    if (!gl) throw new Error('no-webgl2');
    if (!gl.getExtension('EXT_color_buffer_float') && !gl.getExtension('EXT_color_buffer_half_float')) throw new Error('no-float-targets');
    this.gl = gl; this.canvas = canvas; this.sources = { ...sources }; this.books = books;
    this.parallel = gl.getExtension('KHR_parallel_shader_compile');
    this.programs = new Map(); this.pending = new Map(); this.targets = new Map();
    this.calls = 0;
    gl.bindVertexArray(gl.createVertexArray());
    gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1);
    this.titleTex = this.dataTexture(); this.nameTex = this.dataTexture(); this.decks = new Map();
    this.setTitle(title);
    this.setDeck(this.sources.NAVE ?? ' ');
    this.vs = this.shader(gl.VERTEX_SHADER, compile(this.sources.VERTEX, { books, file: 'VERTEX' }).code);
    for (const p of PUMP.slice(1)) this.build(p);
  }

  /* textures that hold punched cards */
  dataTexture() {
    const gl = this.gl, t = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, t);
    for (const p of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, p, gl.NEAREST);
    return t;
  }
  upload(tex, w, h, bytes) {
    const gl = this.gl;
    gl.bindTexture(gl.TEXTURE_2D, tex);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, w, h, 0, gl.RED, gl.UNSIGNED_BYTE, bytes.map(b => b ? 255 : 0));
  }
  setTitle(t) { this.title = t; this.upload(this.titleTex, 80, 12, punchTitle(t)); }
  // The cathedral and the loom are each made of their own source. Anyone else
  // who wants a card gets one of the cathedral's.
  deckFor(name) { return this.decks.get(name) ?? this.decks.get('NAVE'); }
  setDeck(source, name = 'NAVE') {
    // A texture 4096 high, which every phone has, holds 341 cards.
    const lines = source.split('\n').filter(l => l.trim()).map(l => l.slice(0, 80));
    const deck = this.decks.get(name) ?? { tex: this.dataTexture() };
    this.decks.set(name, deck);
    deck.size = Math.min(lines.length, 1024, Math.floor(this.gl.getParameter(this.gl.MAX_TEXTURE_SIZE) / 12));
    this.upload(deck.tex, 80, 12 * deck.size, punchDeck(lines, deck.size));
  }
  setName(name) {
    if (this.name === name) return;
    this.name = name;
    const card = new Uint8Array(960);
    for (let x = 0; x < 80; x++) for (const r of punch((name + ' ')[x % (name.length + 1)])) card[r * 80 + x] = 1;
    this.upload(this.nameTex, 80, 12, card);
  }

  /* programs */
  shader(type, code) { const s = this.gl.createShader(type); this.gl.shaderSource(s, code); this.gl.compileShader(s); return s; }
  // COBOL errors throw here, at once. GLSL links in the background, and a
  // program that replaces a running one waits in the wings until it has.
  build(name, source = this.sources[name]) {
    const gl = this.gl;
    const out = compile(source, { books: this.books, file: name });
    const p = gl.createProgram(), fs = this.shader(gl.FRAGMENT_SHADER, out.code);
    gl.attachShader(p, this.vs); gl.attachShader(p, fs); gl.linkProgram(p);
    const rec = { name, p, fs, out, source, ready: false, t0: performance.now() };
    if (this.programs.get(name)?.ready) { this.drop(this.pending.get(name)); this.pending.set(name, rec); } else this.programs.set(name, rec);
    return rec;
  }
  drop(rec) { if (rec) { this.gl.deleteProgram(rec.p); this.gl.deleteShader(rec.fs); } }
  // Bring on any replacement that has finished linking. Returns what changed.
  settle() {
    const done = [];
    for (const [name, rec] of this.pending) {
      if (this.poll(rec)) { this.drop(this.programs.get(name)); this.programs.set(name, rec); } else if (!rec.failed) continue;
      this.pending.delete(name); done.push(rec);
    }
    return done;
  }
  poll(rec) {
    const gl = this.gl;
    if (rec.ready || rec.failed) return rec.ready;
    if (this.parallel ? !gl.getProgramParameter(rec.p, this.parallel.COMPLETION_STATUS_KHR) : performance.now() - rec.t0 < 500) return false;      // asking early would block
    if (!gl.getProgramParameter(rec.p, gl.LINK_STATUS)) {
      rec.failed = gl.getShaderInfoLog(rec.fs) || gl.getProgramInfoLog(rec.p) || 'context lost';
      if (!gl.isContextLost()) console.error(`${rec.name}: the GPU's own compiler refused this program.\n${rec.failed}`);
      return false;
    }
    rec.u = new Map(rec.out.uniforms.map(u => [u.name, { loc: gl.getUniformLocation(rec.p, u.id), int: u.type === 'int' }]));
    rec.s = rec.out.samplers.map(s => ({ name: s.name, loc: gl.getUniformLocation(rec.p, s.id) }));
    rec.linkMs = performance.now() - rec.t0;
    gl.deleteShader(rec.fs);
    return rec.ready = true;
  }
  has(name) { const r = this.programs.get(name); return !!r && this.poll(r); }

  target(name, w, h) {
    const gl = this.gl; let t = this.targets.get(name);
    if (t && t.w === w && t.h === h) return t;
    if (t) { gl.deleteTexture(t.tex); gl.deleteFramebuffer(t.fb); }
    t = { w, h, tex: this.dataTexture(), fb: gl.createFramebuffer() };
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA16F, w, h, 0, gl.RGBA, gl.HALF_FLOAT, null);
    for (const p of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D, p, gl.CLAMP_TO_EDGE);
    gl.bindFramebuffer(gl.FRAMEBUFFER, t.fb);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t.tex, 0);
    this.targets.set(name, t);
    return t;
  }

  // CALL name USING values, pictures. One call per pixel of the target.
  call(name, to, values, pictures = {}) {
    const gl = this.gl, rec = this.programs.get(name);
    if (!rec || !this.poll(rec)) return false;
    const w = to ? to.w : this.canvas.width, h = to ? to.h : this.canvas.height;
    gl.bindFramebuffer(gl.FRAMEBUFFER, to ? to.fb : null);
    gl.viewport(0, 0, w, h);
    gl.useProgram(rec.p);
    const all = { 'DECK-SIZE': this.deckFor(name).size, 'SCREEN-W': w, 'SCREEN-H': h, ...values };
    for (const [n, u] of rec.u) u.int ? gl.uniform1i(u.loc, all[n] ?? 0) : gl.uniform1f(u.loc, all[n] ?? 0);
    const pics = { 'CARD-DECK': this.deckFor(name).tex, 'TITLE-CARD': this.titleTex, 'NAME-CARD': this.nameTex, ...pictures };
    rec.s.forEach((s, i) => { gl.activeTexture(gl.TEXTURE0 + i); gl.bindTexture(gl.TEXTURE_2D, pics[s.name]); gl.uniform1i(s.loc, i); });
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    this.calls += w * h + 3;
    return true;
  }

  // The raw colours of one world at one moment, top row first, squeezed into
  // 0..255 exactly the way tools/RENDER.cob does it.
  develop(world, w, h, values) {
    const gl = this.gl, t = this.target('KEY', w, h);
    if (!this.call(world, t, values)) return null;
    const px = new Float32Array(w * h * 4), out = new Uint8ClampedArray(w * h * 4);
    gl.readPixels(0, 0, w, h, gl.RGBA, gl.FLOAT, px);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = ((h - 1 - y) * w + x) * 4, o = (y * w + x) * 4;
      for (let c = 0; c < 3; c++) { const v = Math.max(0, px[i + c]); out[o + c] = Math.floor(255 * Math.sqrt(v / (1 + v)) + 0.5); }
      out[o + 3] = 255;
    }
    return out;
  }

  /* one frame: world (and maybe the next one) -> glow -> grade -> screen */
  frame({ world, next, amount = 0, w, h, values = {}, nextValues = values, look = {} }) {
    const a = this.target('A', w, h);
    if (!this.call(world, a, values)) return false;
    let pic = a;
    if (next && amount > 0 && this.has(next)) {
      const b = this.target('B', w, h), c = this.target('C', w, h);
      this.call(next, b, nextValues);
      this.setName(next);
      const tall = h > w, cw = tall ? 24 : 40;
      this.call('CHANGE', c, { ...values, AMOUNT: amount, 'CELLS-W': cw, 'CELLS-H': tall ? Math.round(cw * h / w / 2.3) : 12 }, { 'PIC-IN': a.tex, 'NEXT-IN': b.tex });
      pic = c;
    }
    const q = (n, d) => Math.max(1, Math.ceil(n / d));
    const g1 = this.target('G1', q(w, 4), q(h, 4)), g2 = this.target('G2', g1.w, g1.h);
    const h1 = this.target('H1', q(g1.w, 4), q(g1.h, 4)), h2 = this.target('H2', h1.w, h1.h);
    this.call('SHRINK', g1, { KNEE: look.knee ?? 0.8, 'IN-W': w, 'IN-H': h }, { 'PIC-IN': pic.tex });
    this.call('BLUR', g2, { 'STEP-X': 1 }, { 'PIC-IN': g1.tex });
    this.call('BLUR', g1, { 'STEP-Y': 1 }, { 'PIC-IN': g2.tex });
    this.call('SHRINK', h1, { KNEE: 0, 'IN-W': g1.w, 'IN-H': g1.h }, { 'PIC-IN': g1.tex });
    this.call('BLUR', h2, { 'STEP-X': 1 }, { 'PIC-IN': h1.tex });
    this.call('BLUR', h1, { 'STEP-Y': 1 }, { 'PIC-IN': h2.tex });
    this.call('GRADE', null, { ...values, 'IN-W': w, 'IN-H': h, 'GLOW-W': g1.w, 'GLOW-H': g1.h, 'HALO-W': h1.w, 'HALO-H': h1.h,
      EXPOSURE: look.exposure ?? 1, 'GLOW-AMOUNT': look.glow ?? 0.6, FADE: look.fade ?? 1 }, { 'PIC-IN': pic.tex, 'GLOW-IN': g1.tex, 'HALO-IN': h1.tex });
    return true;
  }
}
