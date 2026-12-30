"""RUBY19681 rerun: functions whose exclusive Ir inside ZJIT compilation differs most between arms.
  python3 -I cg-diff.py CG_DIR TARGET"""
import collections,re,sys
def load(p):
    names={'fl':{},'fn':{}};c=collections.Counter();skip=False;fl=fn=None
    for line in open(p,errors='replace'):
        m=re.match(r'(fl|fi|fe|cfi|cfl|fn|cfn)=\((\d+)\)(?: (.*))?',line)
        if m:
            t='fn' if m[1].endswith('fn') else 'fl'
            if m[3]: names[t][m[2]]=m[3].strip()
            if m[1] in('fl','fi','fe'): fl=names['fl'][m[2]]
            if m[1]=='fn': fn=names['fn'][m[2]]
        elif line.startswith('calls='): skip=True
        elif re.match(r'[+*\-\d]',line):
            if skip: skip=False
            else: c[fn]+=int(line.split()[1])
    return c
t=sys.argv[2]
d={a:load(f'{sys.argv[1]}/{t}-{a}.cg') for a in('master','aa','head')}
for x in('aa','head'):
    print(t,x,'minus master')
    for k,v in sorted(((k,d[x][k]-d['master'][k]) for k in set(d[x])|set(d['master'])),key=lambda z:-abs(z[1]))[:16]: print(f'  {v/1e6:8.1f}M  {k[:110]}')
