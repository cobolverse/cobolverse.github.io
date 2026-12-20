// Punch DECK.DAT and TITLE.DAT for tools/RENDER.cob.  node tools/deck.mjs outdir [WORLD] [title]
// The loom weaves its own source. Every other world that wants a card gets the cathedral's.
import fs from 'node:fs';
import { punchDeck } from '../js/keypunch.js';
import { punchTitle } from '../js/punchtype.js';
const [out, world, title = 'COBOLVERSE'] = process.argv.slice(2);
const src = fs.readFileSync(new URL(`../cob/${world === 'LOOM' ? 'LOOM' : 'NAVE'}.cob`, import.meta.url), 'utf8');
const lines = src.split('\n').filter(l => l.trim()), n = Math.min(lines.length, 1024);
const rows = d => Array.from({ length: d.length / 80 }, (_, i) => [...d.subarray(i * 80, i * 80 + 80)].join('')).join('\n') + '\n';
fs.writeFileSync(out + '/DECK.DAT', rows(punchDeck(lines, n)));
fs.writeFileSync(out + '/TITLE.DAT', rows(punchTitle(title)));
