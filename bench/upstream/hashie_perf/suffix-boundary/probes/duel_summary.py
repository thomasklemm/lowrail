"""Per probe, Duel job and attempt: the job's outcome and the CPU ratios to master of the suffix benchmarks.

Usage: python3 -I duel_summary.py DIR
Reads the job logs in DIR/logs.tar.gz (JIT/NAME-RUN-aN.log) in the order Duel printed them, and each job's
conclusion from DIR/JIT/NAME-RUN-aN.json. The .summary.txt files are sorted, so they do not give that order.
A cell is the first measurement; when Duel measured the benchmark again, the range and count of all its
measurements follow in brackets. A trailing "?" is Duel's "unsettled", "!" its "slower" (hashie's limit: a 99%
interval above 1.05).
"""
import collections
import json
import os
import re
import sys
import tarfile

root = sys.argv[1]
line = re.compile(r'^\S+Z (!?)\s*(.+?)\s+\d+\.\d+s n=\d+\s+cpu (\d\.\d+) \[(\d\.\d+), (\d\.\d+)\] (\w+)')
BENCH = ['Mash: respond_to? a key, a suffix and a missing name', 'Mash: read keys with suffixes',
         'Mash: write new keys as methods', 'Mash: overwrite a key as a method', 'Mash.new: a nested JSON response']
MARK = {'same': '', 'faster': '', 'unsettled': ' ?', 'slower': ' !'}
order = ['aa', 'fix', 'd', 'e', 'f', 'g', 'aa2', 'h', 'i']

logs = collections.defaultdict(list)
with tarfile.open(os.path.join(root, 'logs.tar.gz')) as tar:
    for member in tar.getmembers():
        jit, name = member.name.split('/')
        logs[jit].append((name[:-len('.log')], tar.extractfile(member).read().decode('utf-8', 'replace')))

for jit in ('interpreter', 'yjit', 'zjit'):
    rows = collections.defaultdict(dict)
    jobs = {}
    runs = []
    for name, text in sorted(logs[jit], key=lambda item: (order.index(item[0].split('-')[0]), item[0])):
        run = name.split('-')[0] + ' ' + re.search(r'-a(\d+)$', name).group(1)
        runs.append(run)
        jobs[run] = json.load(open(os.path.join(root, jit, name + '.json')))['conclusion']
        seen = collections.defaultdict(list)
        for text_line in text.splitlines():
            m = line.match(text_line)
            if m:
                seen[m.group(2)].append((m.group(3), m.group(6)))
        other = 0
        for bench, measured in seen.items():
            if bench in BENCH:
                cell = measured[0][0] + MARK[measured[0][1]]
                if len(measured) > 1:
                    ratios = [ratio for ratio, _ in measured]
                    cell += ' [%s–%s, %d]' % (min(ratios), max(ratios), len(ratios))
                rows[bench][run] = cell
            elif any(verdict in ('unsettled', 'slower') for _, verdict in measured):
                other += 1
        rows['other benchmarks unsettled or slower'][run] = str(other)
    print('## ' + jit)
    print('| Benchmark | ' + ' | '.join(runs) + ' |')
    print('|---|' + '---:|' * len(runs))
    for bench in BENCH + ['other benchmarks unsettled or slower']:
        print('| ' + bench + ' | ' + ' | '.join(rows[bench].get(run, '') for run in runs) + ' |')
    print('| job | ' + ' | '.join({'success': 'green', 'failure': 'red'}.get(jobs[run], jobs[run]) for run in runs) + ' |')
    print()
