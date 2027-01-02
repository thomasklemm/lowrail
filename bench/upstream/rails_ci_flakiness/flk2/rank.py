import json,collections,re,glob,sys
F=[json.loads(l) for l in open('/tmp/bk/failures.jsonl')]
F=[f for f in F if not re.match(r'\d-\d-stable$',f['branch'])]
def suite(n): return re.sub(r'\s*\(\d[^)]*\)|\s*\[[^]]*\]','',n or '?').strip()
sib=collections.Counter()
for p in glob.glob('/tmp/bk/j/*.names'):
    b=int(p.split('/')[-1][:-6])
    for l in open(p):
        n,g,ok,st=(l.rstrip('\n').split('\t')+['']*4)[:4]
        if st=='finished': sib[(b,suite(n))]+=1
perjob=collections.Counter(f['id'] for f in F)
fj=collections.defaultdict(set)
for f in F: fj[(f['b'],suite(f['job']),f['test'])].add(f['job'])
R=collections.defaultdict(list)
for f in F:
    if f['test']=='(no test found)' or perjob[f['id']]>12: continue
    s=suite(f['job']); n=sib[(f['b'],s)]; k=len(fj[(f['b'],s,f['test'])])
    if n<=1 or k<n/2 or f['retried']: R[f['test']].append(dict(f,solo=n<=1,k=k,n=n))
out=[]
for t,L in R.items():
    bs=sorted({f['b'] for f in L}); br={f['branch'] for f in L}
    main=sum(1 for b in bs if any(f['b']==b and f['branch']=='main' for f in L))
    solo=all(f['solo'] for f in L)
    if solo and len(br)<2 and not main: continue
    red=len({f['b'] for f in L if f['state']=='failed'})
    out.append((len(br),len(bs),red,main,'solo' if solo else 'iso',min(f['date'] for f in L),max(f['date'] for f in L),','.join(sorted({suite(f['job']) for f in L}))[:50],t,bs[-1]))
out.sort(key=lambda r:(-r[0],-r[1]))
lo=int(sys.argv[1]) if len(sys.argv)>1 else 2
for r in out:
    if r[0]>=lo or r[3]: print(*r,sep='\t')
json.dump({t:L for t,L in R.items()},open('/tmp/bk/iso.json','w'))
