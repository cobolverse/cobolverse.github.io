"""Render the stills used while a GPU is busy compiling, and the link preview."""
import json, subprocess, io, os
from PIL import Image
W = {'NAVE': (.16, .40, {}), 'SERPENT': (.42, .30, {}), 'SEA': (.10, .40, {}), 'PATIO': (.22, .30, {}), 'LOOM': (.18, .35, {}), 'DANDELION': (.40, .40, {'SCROLL': .2}), 'SCRATCH': (0, .35, {}), 'FERRO': (.36, .35, {}), 'CRUST': (.46, .35, {}), 'STREAM': (0, .40, {}), 'NAVE-NIGHT': (0, .40, {'NIGHT': 1})}
jobs = [dict(out=f'/tmp/poster-{n}.png', world=n.split('-')[0], w=1760, h=990, v={'CLOCK': 10, 'SEED': 1959, 'SHIFT-X': s, **v}, opt=dict(look=dict(glow=g), title='STOP RUN.' if n == 'NAVE-NIGHT' else 'COBOLVERSE')) for n, (s, g, v) in W.items()]
jobs.append(dict(out='/tmp/poster-og.png', world='NAVE', w=1200, h=630, v={'CLOCK': 10}, opt=dict(look=dict(glow=.4))))
print(subprocess.run(['python3', 'tools/shot.py', json.dumps(jobs)], capture_output=True, text=True).stdout)
for j in jobs:
    n = j['out'][12:-4]
    Image.open(j['out']).convert('RGB').save(f'img/{n}.jpg', quality=80, optimize=True, progressive=True)
