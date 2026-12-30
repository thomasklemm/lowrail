import re
def rd(v):
    d = {}
    for l in open(f'runs/signatures-{v}.txt'):
        k, _, s = l.rstrip('\n').partition(' | '); d[k] = s
    return d
def cap(x):
    m = re.match(r'(\d+)\+(\d+)(\*?) ?(.*)', x)
    return int(m[1]), int(m[1]) + int(m[2]), bool(m[3]), set(re.findall(r'(\w+)[?:]', m[4])), '**' in m[4], set(re.findall(r'(\w+):', m[4]))
s, b = rd('stable'), rd('base')
names = {re.split('[#.]', k)[-1] for k in b}
narrow = []
for k in s:
    if k in b and s[k] != b[k]:
        a, c = cap(s[k]), cap(b[k])
        if c[0] > a[0] or (c[1] < a[1] and not c[2]) or (a[2] and not c[2]) or (a[3] - c[3] and not c[4]) or (a[4] and not c[4]) or c[5] - a[5]:
            narrow.append(f'{k}  {s[k]} -> {b[k]}')
print('narrowed', len(narrow)); print('\n'.join(narrow))
gone = [k for k in s if k not in b and re.split('[#.]', k)[-1] not in names]
print('name gone everywhere', len(gone)); print('\n'.join(gone))
