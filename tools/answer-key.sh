#!/bin/bash
# Render every world with GnuCOBOL, one pixel per CALL, into key/*.png.
# Slow on purpose: it is the reference. Needs gnucobol3, node and python3-pil.
#   tools/answer-key.sh [WORLD ...]
set -e
cd "$(dirname "$0")/.."
W=160 H=90 CLOCK=10 SEED=1959 T=${TMPDIR:-/tmp}/answer-key
mkdir -p "$T" key
export COB_CFLAGS="-O2 -w"
cobc -x -O2 -I cob/copy -o "$T/RENDER" tools/RENDER.cob 2>/dev/null
for w in ${@:-NAVE SERPENT SEA PATIO FERRO CRUST LOOM DANDELION STREAM}; do
  SCROLL=0; [ $w = DANDELION ] && SCROLL=0.5      # halfway through the recording
  node tools/deck.mjs "$T" $w
  cobc -m -O2 -I cob/copy -o "$T/$w.so" "cob/$w.cob" 2>/dev/null
  rm -f "$T/$w".*.txt
  t0=$(date +%s)
  (cd "$T" && seq 1 5 $H | xargs -P "$(nproc)" -I{} sh -c "./RENDER $w $W $H {} \$(({}+4)) $CLOCK $SCROLL $SEED > $w.\$(printf %03d {}).txt")
  t1=$(date +%s)
  python3 - "$T" "$w" $W $H $(((t1 - t0) * $(nproc))) $SCROLL <<'P'
import sys, glob, json, os
from PIL import Image
t, w, W, H, secs = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
px = [tuple(map(int, l.split())) for f in sorted(glob.glob(f'{t}/{w}.*.txt')) for l in open(f)]
assert len(px) == W * H, (w, len(px))
im = Image.new('RGB', (W, H)); im.putdata(px); im.save(f'key/{w}.png')
idx = json.load(open('key/key.json')) if os.path.exists('key/key.json') else {}
idx[w] = {'cpuSeconds': secs, 'scroll': float(sys.argv[6])}
json.dump(idx, open('key/key.json', 'w'), indent=1)
print(w, secs, 'CPU seconds')
P
done
