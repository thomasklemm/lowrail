import re,collections
def load(n):
    d={}
    for l in open('/tmp/brk.'+n):
        m=re.match(r'(.*?): (records .*|[A-Z].*)$',l.strip())
        if not m: continue
        lab=re.sub(r' \((.*?)\)(?= before save)','',m[1]); v=m[2]
        f=re.match(r'records (\[.*?\]) rows (\d+) save_queries (\d+) read_queries (\d+) again (\d+)',v)
        d[lab]=f.groups() if f else (v,)
    return d
b,m,x=load('rails-base'),load('jobbase'),load('thrfix')
print(len(b),b.keys()==x.keys()==m.keys())
names=['records','rows','save_q','read_q','again_q']
for title,t in (('main',m),('fix',x)):
    c=collections.defaultdict(list)
    for k in b:
        if b[k]!=t[k]:
            diff=tuple(f'{names[i]} {b[k][i]}->{t[k][i]}' for i in range(min(len(b[k]),len(t[k]))) if b[k][i]!=t[k][i])
            c[diff].append(k)
    print('=====',title,'vs 8.1:',sum(map(len,c.values())))
    for d,ks in sorted(c.items(),key=lambda z:-len(z[1])): print(len(ks),d,'|',' ;; '.join(ks[:3])[:260])
c=collections.Counter()
for k in m:
    if m[k]!=x[k]: c[tuple(f'{names[i]} {m[k][i]}->{x[k][i]}' for i in range(5) if m[k][i]!=x[k][i])]+=1
print('===== fix vs main',sum(c.values())); [print(v,k) for k,v in c.most_common()]
