"""Per probe, Duel job and attempt: the job's outcome and the first CPU ratio to master of the suffix benchmarks.

Usage: python3 -I duel_summary.py DIR
Reads DIR/JIT/NAME-RUN-aN.summary.txt and .json as collect.sh wrote them. A trailing "?" is Duel's "unsettled",
"!" its "slower" (hashie's limit: a 99% interval above 1.05). Lines Duel measured again are not repeated.
"""
import collections
import glob
import json
import os
import re
import sys

root = sys.argv[1]
line = re.compile(r'^(!?)\s*(.+?)\s+\d+\.\d+s n=\d+\s+cpu (\d\.\d+) \[(\d\.\d+), (\d\.\d+)\] (\w+)')
BENCH = ['Mash: respond_to? a key, a suffix and a missing name', 'Mash: read keys with suffixes',
         'Mash: write new keys as methods', 'Mash: overwrite a key as a method', 'Mash.new: a nested JSON response']
MARK = {'same': '', 'faster': '', 'unsettled': ' ?', 'slower': ' !'}
order = ['aa', 'fix', 'd', 'e', 'f', 'g', 'aa2', 'h', 'i']
for jit in ('interpreter', 'yjit', 'zjit'):
    rows = collections.defaultdict(dict)
    jobs = {}
    runs = []
    for path in sorted(glob.glob(os.path.join(root, jit, '*.summary.txt')),
                       key=lambda p: (order.index(os.path.basename(p).split('-')[0]), p)):
        name = os.path.basename(path)
        run = name.split('-')[0] + ' ' + re.search(r'-a(\d+)\.summary', name).group(1)
        runs.append(run)
        jobs[run] = json.load(open(path.replace('.summary.txt', '.json')))['conclusion']
        other = []
        for text in open(path):
            m = line.match(text)
            if not m:
                continue
            bench = m.group(2)
            if bench in BENCH:
                rows[bench].setdefault(run, m.group(3) + MARK[m.group(6)])
            elif m.group(6) in ('unsettled', 'slower') and bench not in other:
                other.append(bench)
        rows['other benchmarks unsettled or slower'][run] = str(len(other))
    print(f'## {jit}')
    print('| Benchmark | ' + ' | '.join(runs) + ' |')
    print('|---|' + '---:|' * len(runs))
    for bench in BENCH + ['other benchmarks unsettled or slower']:
        print(f'| {bench} | ' + ' | '.join(rows[bench].get(r, '') for r in runs) + ' |')
    print('| job | ' + ' | '.join('red' if jobs[r] == 'failure' else 'green' for r in runs) + ' |')
    print()
