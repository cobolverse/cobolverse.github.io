// The keypunch: text in, holes out.

// IBM 029 code. Rows in order down the card: 12, 11, 0, 1 ... 9.
const ROW = { 12: 0, 11: 1, 0: 2, 1: 3, 2: 4, 3: 5, 4: 6, 5: 7, 6: 8, 7: 9, 8: 10, 9: 11 };
const PUNCHES = { '&': [12], '-': [11], '/': [0, 1], '.': [12, 8, 3], '<': [12, 8, 4], '(': [12, 8, 5], '+': [12, 8, 6], '|': [12, 8, 7],
  '!': [11, 8, 2], '$': [11, 8, 3], '*': [11, 8, 4], ')': [11, 8, 5], ';': [11, 8, 6], ',': [0, 8, 3], '%': [0, 8, 4], '_': [0, 8, 5],
  '>': [0, 8, 6], '?': [0, 8, 7], ':': [8, 2], '#': [8, 3], '@': [8, 4], "'": [8, 5], '=': [8, 6], '"': [8, 7], ' ': [] };
for (let d = 0; d < 10; d++) PUNCHES[d] = [d];
for (let i = 0; i < 9; i++) { PUNCHES['ABCDEFGHI'[i]] = [12, i + 1]; PUNCHES['JKLMNOPQR'[i]] = [11, i + 1]; if (i < 8) PUNCHES['STUVWXYZ'[i]] = [0, i + 2]; }

export function punch(ch) { return (PUNCHES[ch.toUpperCase()] ?? []).map(r => ROW[r]); }

// One byte per hole position, card after card: 80 wide, 12 tall each.
export function punchDeck(lines, cards) {
  const d = new Uint8Array(cards * 12 * 80);
  for (let c = 0; c < cards; c++) {
    const s = lines[c % Math.max(1, lines.length)] ?? '';
    for (let x = 0; x < Math.min(80, s.length); x++) for (const r of punch(s[x])) d[(c * 12 + r) * 80 + x] = 1;
  }
  return d;
}
