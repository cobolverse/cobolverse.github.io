"""Record cobrewind's ledger example and keep every step, for the dandelion to replay.

  COBREWIND_COBOL2RUST=../cobol2rust/cobol2rust.py python3 tools/trace.py ../cobrewind
"""
import json, re, subprocess, sys, os
PAGE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(sys.argv[1])
SRC, OUT = 'examples/ledger.cbl', PAGE + '/key/ledger.json'
run = lambda *a, say=None: subprocess.run(['python3', 'cobrewind.py', *a], input=say, capture_output=True, text=True, check=True).stdout
run('record', SRC)
n = int(re.search(r'(\d+) steps recorded', run('repl', SRC, say='q\n'))[1])
says = run('repl', SRC, say=''.join(f'goto {i}\np WS-TOTAL\n' for i in range(n)) + 'q\n').split('(rewind) ')[1:]
steps = []
for i in range(n):
    at, total = says[2 * i].strip().splitlines()[-1], says[2 * i + 1].strip().strip('"')
    m = re.match(r'\[(\d+)\] \S+?:(\d+)\s+(.*)', at)
    end = re.match(r'step (\d+)/\d+: .*next: <(.*)>', at)
    assert int((m or end)[1]) == i, (i, at)
    steps.append([int(m[2]), m[3].rstrip('.'), total] if m else [None, end[2], total])
json.dump({'program': 'LEDGER', 'watch': 'WS-TOTAL', 'steps': steps}, open(OUT, 'w'), indent=0)
print(n, 'steps'); print(*steps, sep='\n')
