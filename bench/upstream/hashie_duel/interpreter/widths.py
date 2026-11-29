#!/usr/bin/env python3
"""Widths of Duel's cpu intervals per job, from the summaries collect.sh saved: for each directory in RUNS (one
per job: interpreter, yjit, zjit) and each benchmark line of its PREFIX*.summary.txt files, the width of the
interval of the ratio. Prints per job the lines counted, the verdicts other than "same", and the median, the 90th
percentile and the widest interval; then per benchmark the median width in each job.
Usage: python3 -I widths.py RUNS [PREFIX]   (PREFIX selects runs, e.g. aa-)"""
import collections
import glob
import os
import re
import statistics
import sys

root = sys.argv[1]
prefix = sys.argv[2] if len(sys.argv) > 2 else ""
row = re.compile(r"^  (.+?)\s+[0-9.]+s n=\d+\s+cpu ([0-9.]+) \[([0-9.]+), ([0-9.]+)\] (\S+)")
jobs = sorted(d for d in os.listdir(root) if os.path.isdir(os.path.join(root, d)))
rows = collections.defaultdict(list)
runs = collections.Counter()
for job in jobs:
    for path in sorted(glob.glob(os.path.join(root, job, prefix + "*.summary.txt"))):
        runs[job] += 1
        for line in open(path):
            m = row.match(line)
            if m:
                rows[job].append((m.group(1), m.group(5), float(m.group(4)) - float(m.group(3))))


def pct(values, q):
    values = sorted(values)
    return values[min(len(values) - 1, int(q * len(values)))]


print(f"{'job':12} {'runs':>4} {'lines':>5} {'not same':>8} {'median':>7} {'p90':>7} {'widest':>7}  widest benchmark")
for job in jobs:
    widths = [w for _, _, w in rows[job]]
    widest = max(rows[job], key=lambda r: r[2])
    print(f"{job:12} {runs[job]:4} {len(widths):5} {sum(v != 'same' for _, v, _ in rows[job]):8} "
          f"{statistics.median(widths):7.4f} {pct(widths, 0.9):7.4f} {widest[2]:7.4f}  {widest[0]}")
print(f"\n{'median width per benchmark':52} " + " ".join(f"{job:>11}" for job in jobs))
names = sorted({name for job in jobs for name, _, _ in rows[job]})
for name in names:
    print(f"{name:52} " + " ".join(f"{statistics.median([w for n, _, w in rows[job] if n == name]):11.4f}" for job in jobs))
