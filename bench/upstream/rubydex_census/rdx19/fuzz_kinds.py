import random, re, subprocess, sys, itertools
# fuzz.py BASEBIN HEADBIN N SEED
base, head, n, seed = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
R = random.Random(seed); N = list("ABCDE")
MODS, CLS = "AB", "CDE"
def path(k): return "::".join(R.choice(N) for _ in range(k))
def body(d):
    out = []
    for _ in range(R.randint(1, 3)):
        r = R.random()
        if r < .4 and d < 3: out += block(d + 1)
        elif r < .55: out.append(f"{R.choice(N)} = {R.choice(['1', path(R.randint(1, 2))])}" if MODE else f"{R.choice('XYZ')} = 1")
        elif r < .65 and d: out.append(f"include {R.choice(MODS)}")
        else: out.append(path(R.randint(1, 3)) + R.choice(["", "::X", "::Y"]))
    return out
def block(d):
    p = path(R.choice([1, 1, 2, 3])); k = "module" if p[-1] in MODS else "class"
    sup = f" < ::{R.choice([c for c in CLS if c > p[-1]])}" if k == "class" and p[-1] < "E" and R.random() < .4 else ""
    return [f"{k} {p}{sup}"] + ["  " + l for l in body(d)] + ["end"]
MODE = 0
cases = []
for i in range(n):
    MODE = 0
    files = ["\n".join(block(0)) + "\n" for _ in range(R.randint(2, 4))]
    perms = list(itertools.permutations(range(len(files)))); R.shuffle(perms)
    for p in perms[:3]:
        cases.append((i, "".join(f"-- {pos}_f{f}.rb\n{files[f]}" for pos, f in enumerate(p))))
open("/tmp/fuzzk.txt", "w").write("".join(f"== {i}\n{b}" for i, b in cases))
def run(b):
    t = subprocess.run([b, "/tmp/fuzzk.txt", "full"], capture_output=True, text=True); assert t.returncode == 0, t.stderr[-800:]
    return [c.split("\n", 1)[1] for c in re.sub(r"file:///\d_", "", t.stdout).split("== ")[1:]]
b, h = run(base), run(head)
st = dict(same=0, newly=0, retarget=0, lost=0, decl=0, base_order=0, head_order=0, head_only_order=0); ex = {}
def refs(t): return dict(re.match(r"  ref (.*) -> (.*)", l).groups() for l in t.splitlines() if l.startswith("  ref "))
groups = {}
for j, (i, src) in enumerate(cases):
    rb, rh = refs(b[j]), refs(h[j]); k = "same"
    if b[j] != h[j]:
        k = "decl"
        for r in rb:
            if rb[r] == "?" and rh[r] != "?": k = "newly" if k == "decl" else k
            elif rb[r] != "?" and rh[r] == "?": k = "lost"
            elif rb[r] != rh[r]: k = "retarget"
    st[k] += 1; ex.setdefault(k, (j, src))
    groups.setdefault(i, []).append((sorted(b[j].splitlines()), sorted(h[j].splitlines())))
for i, g in groups.items():
    bo = any(x[0] != g[0][0] for x in g); ho = any(x[1] != g[0][1] for x in g)
    st["base_order"] += bo; st["head_order"] += ho; st["head_only_order"] += ho and not bo
    if ho and not bo: ex.setdefault("head_only", (i, ""))
print(len(cases), "cases", len(groups), "programs", st)
for k in ("lost", "retarget", "decl", "head_only"):
    if k in ex:
        j, src = ex[k]; print("##", k, j); print(src)
        if k != "head_only": print("\n".join(f"- {l}" for l in b[j].splitlines() if l not in h[j].splitlines())); print("\n".join(f"+ {l}" for l in h[j].splitlines() if l not in b[j].splitlines()))
