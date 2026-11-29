"""Tabulates out/local-bench.txt: per Ruby and JIT, objects and the median of three passes' best ns per call,
for the base (670), the reviewed head's library (671) and the end_with? fix (671a).
Usage: python3 -I local_table.py out/local-bench.txt"""
import collections
import re
import statistics
import sys

data = collections.defaultdict(lambda: collections.defaultdict(list))
objects = {}
key = None
for line in open(sys.argv[1]):
    m = re.match(r'## ruby (\S+) (\S+) pass \d tree (\S+)', line)
    if m:
        key = m.groups()
        continue
    m = re.match(r'(.+?)\s+(\d+\.\d+) objects\s+(\d+\.\d+) ns', line)
    if m and key:
        data[(key[0], key[1])][(m.group(1), key[2])].append(float(m.group(3)))
        objects[(key[0], key[1], m.group(1), key[2])] = m.group(2)
for (ruby, jit), cells in data.items():
    print(f'## Ruby {ruby}, {jit.lstrip("-")}')
    print('| Body | objects base → head (fix) | ns base | head | fix | head/base | fix/base |')
    print('|---|---|---:|---:|---:|---:|---:|')
    for label in dict.fromkeys(l for l, _ in cells):
        med = {t: statistics.median(cells[(label, t)]) for t in ('670', '671', '671a') if cells.get((label, t))}
        if len(med) < 3:
            continue
        o = [objects[(ruby, jit, label, t)] for t in ('670', '671', '671a')]
        print(f'| {label} | {o[0]} → {o[1]} ({o[2]}) | {med["670"]:.0f} | {med["671"]:.0f} | {med["671a"]:.0f} | '
              f'{med["671"] / med["670"]:.3f} | {med["671a"] / med["670"]:.3f} |')
    print()
