# Reads /tmp/bk logs; writes failures.jsonl: one line per failing test per job.
import json,re,glob,os
jobs={}
for f in glob.glob('/tmp/bk/j/*.jsonl'):
    for l in open(f):
        j=json.loads(l); jobs[(str(j['b']),j['id'])]=j
builds={}
for l in open('/tmp/bk/builds.tsv'):
    p=l.rstrip('\n').split('\t'); builds[p[0]]=p
head=re.compile(r'^\s*(?:\d+\) )?(Failure|Error):\s*$')
name=re.compile(r'([A-Z][\w:]*#test_.*?)(?: \[(.*?)\]:?|:)?\s*$')
seed=re.compile(r'(?:--seed |SEED=)(\d+)')
out=open('/tmp/bk/failures.jsonl','w'); n=0; nolog=0
for (b,i),j in jobs.items():
    f=f'/tmp/bk/logs/{b}-{i}.log'
    if not os.path.exists(f) or os.path.getsize(f)==0: nolog+=1; continue
    T=open(f,errors='replace').read(); T=re.sub(r'\x1b\[[0-9;?]*[A-Za-z]|\x1b_bk;t=\d*\x07|_bk;t=\d*|[\r\x07\x1b]','',T); L=T.split('\n'); s=None; got={}
    for k,l in enumerate(L):
        m=seed.search(l)
        if m: s=m.group(1)
        if head.match(l) and k+1<len(L):
            m=name.search(L[k+1])
            if m:
                msg=' '.join(x.strip() for x in L[k+2:k+6])[:300]
                got.setdefault(m.group(1).strip(),(s,m.group(2),msg))
    if not got: got={'(no test found)':(s,None,' | '.join(x.strip() for x in L[-8:])[:300])}
    B=builds.get(b,[b]+['?']*6)
    for t,(s,loc,msg) in got.items():
        out.write(json.dumps(dict(b=int(b),state=B[1],branch=B[2],pr=B[3],sha=B[4],date=B[5][:10],title=B[6],job=j['name'],group=j['group'],retried=j['retried'],id=i,test=t,seed=s,loc=loc,msg=msg))+'\n'); n+=1
print(n,'failures; jobs without log',nolog,'of',len(jobs))
