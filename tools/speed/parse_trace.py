"""Reads trace files and prints the median and spread of each step.
Usage: parse_trace.py <launch-times.txt> <trace1> [<trace2> ...]
launch-times.txt: one line per run, the epoch milliseconds when it was started,
in the same order as the traces."""
import re
import statistics
import sys

launch = [int(x) for x in open(sys.argv[1]).read().split()]
rows = {}
for i, f in enumerate(sys.argv[2:]):
    try:
        lines = open(f).read().splitlines()
    except FileNotFoundError:
        continue
    t0 = None
    for l in lines:
        m = re.match(r'STARTUP (\d+)ms (.*) at=(\d+)', l)
        if not m:
            continue
        ms, name, at = int(m[1]), m[2], int(m[3])
        t = re.match(r'script: (.*) took (\d+) ms$', name)
        if t:
            rows.setdefault('click to usable: ' + t[1], []).append(int(t[2]))
            continue
        if name == 'main':
            t0 = at
            rows.setdefault('before first Dart code (process start to main)', []).append(at - launch[i])
        rows.setdefault(name, []).append(ms)
        if name == 'first frame with the notebook':
            rows.setdefault('TOTAL open to first page', []).append(at - launch[i])
if not rows:
    print('no trace was written (the app did not start or did not reach the first page)')
for k, v in rows.items():
    v.sort()
    print(f'{k}: median {statistics.median(v):.0f} ms, min {v[0]} max {v[-1]} (n={len(v)})')
