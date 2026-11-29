"""Tabulates the fork Duel runs in duel/JIT/NAME-RUN-aN.summary.txt: python3 -I duel_table.py DIR [all]

Per JIT and benchmark: the CPU ratio to the base with its interval, per probe and attempt. Without "all",
only benchmarks where some run of some probe was not "same".
"""
import collections
import glob
import os
import re
import sys

root = sys.argv[1]
everything = len(sys.argv) > 2
line = re.compile(r'^\s+(.+?)\s+\d+\.\d+s n=\d+\s+cpu (\d\.\d+) \[(\d\.\d+), (\d\.\d+)\] (\w+)\s+allocations (\S+)')
for jit in ('interpreter', 'yjit', 'zjit'):
    cells = collections.defaultdict(dict)
    runs = []
    totals = {}
    for path in sorted(glob.glob(os.path.join(root, jit, '*.summary.txt'))):
        run = re.sub(r'-\d+-a(\d+)\.summary\.txt$', r' \1', os.path.basename(path))
        runs.append(run)
        for text in open(path):
            m = line.match(text)
            if m:
                cells[m.group(1)][run] = (m.group(2), m.group(5), m.group(6))
            m = re.search(r'(\d+) benchmarks in \d+s: (\d+) regressed, \d+ errors, (\d+) with', text)
            if m:
                totals[run] = f'{m.group(2)} regressed, {m.group(3)} unsettled of {m.group(1)}'
            m = re.search(r'ruby (\d\.\d+\.\d+)', text)
            if m:
                ruby = m.group(1)
    print(f'## {jit} (Ruby {ruby})')
    print('| Benchmark | ' + ' | '.join(runs) + ' | objects |')
    print('|---|' + '---:|' * (len(runs) + 1))
    for name in sorted(cells):
        row = cells[name]
        if not everything and all(v[1] == 'same' for v in row.values()):
            continue
        mark = {'same': '', 'faster': '', 'slower': ' slower', 'unsettled': ' ?'}
        objects = sorted({v[2] for k, v in row.items() if not k.startswith('aa')})
        print(f'| {name} | ' + ' | '.join(row[r][0] + mark.get(row[r][1], ' ' + row[r][1]) if r in row else '' for r in runs)
              + f' | {", ".join(objects)} |')
    print('| totals | ' + ' | '.join(totals.get(r, '') for r in runs) + ' | |')
    print()
