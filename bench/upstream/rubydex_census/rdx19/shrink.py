import sys,subprocess,re
# shrink.py N SEED KIND(lost|retarget): shrink every such edit case of probe-1119base/head by removing lines and blocks
src=open(__file__.replace('shrink','fuzz_edits')).read(); n,seed,kind=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]
g={}; sys.argv=['x','B','H',str(n),str(seed)]; exec(src.split("def run(b, cs):")[0],g); cases=g['cases']
H='/home/user/work/probe-1119'
def refs(b,cs):
    open('/tmp/sh.txt','w').write("".join(f"== {i}\n{c}" for i,c in enumerate(cs)))
    p=subprocess.run([H+b,'/tmp/sh.txt'],capture_output=True,text=True)
    if p.returncode: return None
    return [dict(re.match(r"  ref (.*) -> (.*)",l).groups() for l in c.splitlines() if l.startswith("  ref ")) for c in p.stdout.split("== ")[1:]]
def bad(c):
    b,h=refs('base',[c]),refs('head',[c])
    if not b or not h: return False
    b,h=b[0],h[0]
    return any(b[r]!='?' and (h[r]=='?' if kind=='lost' else h[r] not in ('?',b[r])) for r in b)
def variants(c):
    L=c.splitlines(True)
    for i,l in enumerate(L):
        if l.startswith(('--','!!')): continue
        ind=len(l)-len(l.lstrip())
        if re.match(r'\s*(module|class) ',l):
            e=next(j for j in range(i+1,len(L)) if L[j]==' '*ind+'end\n'); yield "".join(L[:i]+L[e+1:])
            if ' < ' in l: yield "".join(L[:i]+[l.split(' < ')[0]+'\n']+L[i+1:])
        elif l.strip()!='end': yield "".join(L[:i]+L[i+1:])
B,Hd=[],[]
for lo in range(0,n,100):
    x,y=refs('base',cases[lo:lo+100]),refs('head',cases[lo:lo+100])
    for k in range(100):
        if x and y and lo+k<n and x[k]==y[k]: continue
        c=cases[lo+k]
        if not bad(c): continue
        ch=True
        while ch:
            ch=False
            for v in variants(c):
                if bad(v): c=v; ch=True; break
        b,h=refs('base',[c])[0],refs('head',[c])[0]
        print('#',lo+k); print(c,end=''); [print('   ',r,'base',b[r],'head',h[r]) for r in b if b[r]!=h[r]]
