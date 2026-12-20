// Render the organ to a WAV so it can be checked without speakers.  node tools/organ.mjs out.wav seconds mood
import fs from 'node:fs';
import { compile } from '../vendor/cobgl/src/cobgl.js';
const [out, secs = 40, mood = 0] = process.argv.slice(2), rate = 48000, n = rate * secs;
const r = compile(fs.readFileSync('cob/ORGAN.cob', 'utf8'), { target: 'js', file: 'ORGAN' });
const o = new Function(r.code)(); o.L.RATE = rate; o.L.MOOD = +mood;
const b = Buffer.alloc(44 + n * 4); let peak = 0, sum = 0; const t0 = performance.now();
for (let i = 0; i < n; i++) { o.RUN(); const l = o.L.LEFT_EAR, q = o.L.RIGHT_EAR; peak = Math.max(peak, Math.abs(l), Math.abs(q)); sum += l * l; b.writeInt16LE(Math.max(-1, Math.min(1, l)) * 32767 | 0, 44 + i * 4); b.writeInt16LE(Math.max(-1, Math.min(1, q)) * 32767 | 0, 46 + i * 4); }
b.write('RIFF', 0); b.writeUInt32LE(36 + n * 4, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(2, 22); b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate * 4, 28); b.writeUInt16LE(4, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 4, 40);
fs.writeFileSync(out, b);
console.log(`peak ${peak.toFixed(3)}, rms ${Math.sqrt(sum / n).toFixed(3)}, ${(secs * 1000 / (performance.now() - t0)).toFixed(1)}x real time`);
