"""Summarise two sweep.rb outputs: python3 -I classify.py BASE HEAD [DIFF_OUT]

"meta" rows (the returned suffix's frozen state and encoding) are counted apart from behaviour rows.
DIFF_OUT gets every differing behaviour row outside UTF-16 and UTF-32, base then head.
"""
import collections
import re
import sys

OPS = re.compile(r' (prefix_method\?/stem|prefix_method\?|strict respond_to\?|strict send\(7\)|strict send|'
                 r'define send\(7\)|define send|keep send\(7\)|respond_to\?|send\(7\)|send|split|meta|suffix|\[\]=) ')
ERR = re.compile(r'([A-Z]\w*(?:::\w+)*(?:Error|Exception)): ')
rows = collections.Counter()
meta = collections.Counter()
beh = collections.Counter()
kinds = collections.Counter()
names = collections.defaultdict(set)
out = open(sys.argv[3], 'w') if len(sys.argv) > 3 else None
with open(sys.argv[1], errors='replace') as fa, open(sys.argv[2], errors='replace') as fb:
    for la, lb in zip(fa, fb):
        enc = la.split(' ', 1)[0]
        rows[enc] += 1
        if la == lb:
            continue
        m = OPS.search(la)
        op = m.group(1)
        if op == 'meta':
            meta[(la[m.end():].strip(), lb[OPS.search(lb).end():].strip())] += 1
            continue
        wide = enc.startswith(('UTF-16', 'UTF-32'))
        ea, eb = ERR.match(la[m.end():]), ERR.match(lb[OPS.search(lb).end():])
        kind = f"{'raises ' + ea.group(1) if ea else 'returns'} -> {'raises ' + eb.group(1) if eb else 'returns'}"
        beh[enc] += 1
        kinds[('UTF-16/32' if wide else 'other', op if not wide else '*', kind)] += 1
        names[enc].add(la.split(' ')[1])
        if out and not wide:
            out.write('-' + la + '+' + lb)
print(f'rows {sum(rows.values())}, encodings {len(rows) - ("other" in rows)}')
print(f'behaviour rows that differ: {sum(beh.values())}; meta rows that differ: {sum(meta.values())}')
groups = collections.defaultdict(list)
for enc in sorted(rows):
    groups[(beh[enc], len(names[enc]))].append(enc)
for (n, k), encs in sorted(groups.items()):
    print(f'  {n} rows over {k} names: {", ".join(encs)}')
print('kinds (group, operation, base -> head): rows')
for key, n in sorted(kinds.items()):
    print(f'  {key[0]} | {key[1]} | {key[2]}: {n}')
print('meta (base -> head): rows')
for (a, b), n in sorted(meta.items(), key=lambda kv: -kv[1])[:12]:
    print(f'  {a} -> {b}: {n}')
