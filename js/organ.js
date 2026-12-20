// The organ: ORGAN.cob, compiled to JavaScript, CALLed once per sample inside
// an AudioWorklet.
import { compile } from '../vendor/cobgl/src/cobgl.js';

const WORKLET = `
class Cobol extends AudioWorkletProcessor {
  constructor(o) {
    super();
    this.mood = 0; this.gain = 0; this.want = 1;
    this.load(o.processorOptions.code);
    this.port.onmessage = ({ data }) => {
      if (data.code) this.load(data.code);
      if ('mood' in data) this.mood = data.mood;
      if ('want' in data) this.want = data.want;
    };
  }
  load(code) { const p = new Function(code)(); p.L.RATE = sampleRate; this.program = p; }
  process(_, [[l, r]]) {
    const { L, RUN } = this.program;
    if (this.want === 0 && this.gain < 0.0005) { l.fill(0); r?.fill(0); return true; }
    L.MOOD = this.mood;
    for (let i = 0; i < l.length; i++) {
      RUN();
      this.gain += (this.want - this.gain) * 0.00004;
      l[i] = L.LEFT_EAR * this.gain; if (r) r[i] = L.RIGHT_EAR * this.gain;
      this.calls++;
    }
    return true;
  }
}
registerProcessor('cobol', Cobol);`;

export class Organ {
  constructor(source) { this.source = source; this.playing = false; this.mood = 0; }
  compile(source) { return compile(source, { target: 'js', file: 'ORGAN' }); }
  async start() {
    if (!this.ctx) {
      const { code } = this.compile(this.source);
      this.ctx = new AudioContext({ latencyHint: 'playback' });
      const url = URL.createObjectURL(new Blob([WORKLET], { type: 'text/javascript' }));
      await this.ctx.audioWorklet.addModule(url);
      URL.revokeObjectURL(url);
      this.node = new AudioWorkletNode(this.ctx, 'cobol', { numberOfInputs: 0, outputChannelCount: [2], processorOptions: { code } });
      this.node.connect(this.ctx.destination);
    }
    clearTimeout(this.rest);
    await this.ctx.resume();
    this.node.port.postMessage({ want: 1, mood: this.mood });
    this.playing = true;
  }
  stop() {
    this.node?.port.postMessage({ want: 0 });
    this.playing = false;
    this.rest = setTimeout(() => this.ctx.suspend(), 1600);
  }
  setMood(m) { if (m === this.mood) return; this.mood = m; this.node?.port.postMessage({ mood: m }); }
  replace(source) { const r = this.compile(source); this.source = source; this.node?.port.postMessage({ code: r.code }); return r; }
}
