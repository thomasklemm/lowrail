import random, re, subprocess, sys
# fuzz_edits.py BASEBIN HEADBIN N SEED: index files, resolve, replace some files, resolve, maybe again.
# Compares refs of base and head, and each head result with a fresh graph of the final sources.
base, head, n, seed = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
R = random.Random(seed); N = list("ABCDE")
def path(k): return "::".join(R.choice(N) for _ in range(k))
def body(d):
    out = []
    for _ in range(R.randint(1, 3)):
        r = R.random()
        if r < .4 and d < 3: out += block(d + 1)
        elif r < .5: out.append(f"{R.choice('XYZ')} = 1")
        elif r < .58: out.append(f"{R.choice(N)} = {path(R.randint(1, 2))}")
        elif r < .66: out.append(f"include {path(R.randint(1, 2))}")
        else: out.append(path(R.randint(1, 3)) + R.choice(["", "::X", "::Y"]))
    return out
def block(d):
    k = R.choice(["module", "module", "class"]); sup = f" < {path(R.randint(1, 2))}" if k == "class" and R.random() < .4 else ""
    return [f"{k} {path(R.choice([1, 1, 2, 3]))}{sup}"] + ["  " + l for l in body(d)] + ["end"]
def src(): return "\n".join(block(0)) + "\n"
def sect(fs): return "".join(f"-- {k}\n{v}" for k, v in fs.items())
cases, fresh = [], []
for i in range(n):
    fs = {f"f{j}.rb": src() for j in range(R.randint(2, 4))}; t = sect(fs)
    for _ in range(R.randint(1, 2)):
        ch = {k: R.choice([src(), "\n"]) for k in R.sample(sorted(fs), R.randint(1, 2))}
        fs.update(ch); t += "!! resolve\n" + sect(ch)
    cases.append(t); fresh.append(sect(fs))
def run(b, cs):
    res = []
    def go(lo, hi):
        open("/tmp/fe.txt", "w").write("".join(f"== {k}\n{cs[k]}" for k in range(lo, hi)))
        p = subprocess.run([b, "/tmp/fe.txt", "full"], capture_output=True, text=True)
        if p.returncode == 0: res.extend(c.split("\n", 1)[1] for c in p.stdout.split("== ")[1:])
        elif hi - lo == 1: res.append("CRASH " + p.stderr[-200:])
        else: m = (lo + hi) // 2; go(lo, m); go(m, hi)
    go(0, len(cs)); return res
def refs(t): return dict(re.match(r"  ref (.*) -> (.*)", l).groups() for l in t.splitlines() if l.startswith("  ref "))
b, h, fb, fh = run(base, cases), run(head, cases), run(base, fresh), run(head, fresh)
st = dict(same=0, newly=0, lost=0, retarget=0, decl=0, crash_base=0, crash_head=0, base_ne_fresh=0, head_ne_fresh=0, head_only_ne_fresh=0); ex = {}
for i in range(n):
    st["crash_base"] += b[i].startswith("CRASH"); st["crash_head"] += h[i].startswith("CRASH")
    bn, hn = refs(b[i]) != refs(fb[i]), refs(h[i]) != refs(fh[i])
    st["base_ne_fresh"] += bn; st["head_ne_fresh"] += hn; st["head_only_ne_fresh"] += hn and not bn
    if hn and not bn: ex.setdefault("head_only_ne_fresh", i)
    k = "same"
    if b[i] != h[i]:
        rb, rh = refs(b[i]), refs(h[i]); kinds = {("newly" if rb[r] == "?" else "lost" if rh.get(r) == "?" else "retarget") for r in rb if rb[r] != rh.get(r)}
        k = next((x for x in ("lost", "retarget", "newly") if x in kinds), "decl")
    st[k] += 1; ex.setdefault(k, i)
print(n, st)
for k in ("lost", "retarget", "decl", "head_only_ne_fresh"):
    if k in ex:
        i = ex[k]; print("##", k, i); print(cases[i])
        for l, x, y in (("base->head", b[i], h[i]), ("head fresh->head edited", fh[i], h[i])):
            print(l); x, y = x.splitlines(), y.splitlines()
            print("\n".join([f"- {q}" for q in x if q not in y] + [f"+ {q}" for q in y if q not in x]))
