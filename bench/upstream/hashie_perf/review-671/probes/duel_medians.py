"""The median CPU ratio to the base (and the range) per probe over its Duel attempts, for the benchmarks
where the reviewed head was faster in every attempt under some JIT. Usage: python3 -I duel_medians.py DIR"""
import collections
import glob
import os
import re
import statistics
import sys

root = sys.argv[1]
line = re.compile(r'^\s+(.+?)\s+\d+\.\d+s n=\d+\s+cpu (\d\.\d+) \[(\d\.\d+), (\d\.\d+)\] (\w+)')
names = {'aa': 'A/A', 'head': 'head', 'fix': 'end_with?', 'fixb': 'ascii_only? or end_with?', 'fixd': 'end_with? for _ only'}
data = {}
for jit in ('interpreter', 'yjit', 'zjit'):
    cells = collections.defaultdict(lambda: collections.defaultdict(list))
    verdicts = collections.defaultdict(list)
    for path in sorted(glob.glob(os.path.join(root, jit, '*.summary.txt'))):
        probe = os.path.basename(path).split('-')[0]
        for text in open(path):
            m = line.match(text)
            if m:
                cells[m.group(1)][probe].append(float(m.group(2)))
                if probe == 'head':
                    verdicts[m.group(1)].append(m.group(5))
    data[jit] = (cells, verdicts)
keep = sorted({b for cells, verdicts in data.values() for b, v in verdicts.items() if all(x == 'faster' for x in v)})
for jit, (cells, _) in data.items():
    probes = [p for p in names if any(p in row for row in cells.values())]
    attempts = {p: max(len(row[p]) for row in cells.values()) for p in probes}
    print(f'## {jit}')
    print('| Benchmark | ' + ' | '.join(f'{names[p]} ({attempts[p]})' for p in probes) + ' |')
    print('|---|' + '---:|' * len(probes))
    for b in keep:
        row = cells[b]
        print(f'| {b} | ' + ' | '.join(f'{statistics.median(row[p]):.3f} [{min(row[p]):.3f}, {max(row[p]):.3f}]' for p in probes) + ' |')
    print()
