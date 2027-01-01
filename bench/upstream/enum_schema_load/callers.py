# Public models that declare an enum with an Array and read its mapping outside a lambda, method or block.
import json, re, subprocess, sys, base64
from concurrent.futures import ThreadPoolExecutor
seen = {}
def api(*a):
    r = subprocess.run(["gh", "api", *a], capture_output=True, text=True)
    return json.loads(r.stdout) if r.returncode == 0 else None
import time
for q in ['"inclusion: { in: " ".keys }" enum language:ruby path:app/models', '".keys }" "enum" "inclusion" "%i[" language:ruby path:app/models']:
    for page in range(1, 6):
        d = api("-X", "GET", "search/code", "-f", "q=" + q, "-f", "per_page=100", "-F", f"page={page}")
        if not d: print("search failed", q, page, file=sys.stderr); time.sleep(20); continue
        for i in d["items"]: seen[(i["repository"]["full_name"], i["path"])] = i["url"]
        time.sleep(7)
def check(kv):
    (repo, path), url = kv
    d = api(url)
    if not d or "content" not in d: return None
    src = base64.b64decode(d["content"]).decode("utf8", "replace")
    out = []
    arr = re.findall(r'^\s*enum[ (]:?(\w+)(?:,|:)\s*(?:\[|%[iwIW])', src, re.M)
    for name in arr:
        for n, line in enumerate(src.splitlines(), 1):
            if re.search(r'^\s*(validates|validates_inclusion_of)\b', line) and re.search(r'\b%s\w*\.(keys|values)' % re.escape(name[:-1]), line) and not re.search(r'->|proc|lambda', line):
                out.append(f"{repo} {path}:{n} {line.strip()}  [{re.search('ref=(.*)', url).group(1)[:10]}]")
    return len(arr) > 0, out
with ThreadPoolExecutor(8) as ex: res = [r for r in ex.map(check, seen.items()) if r]
print(len(seen), "files searched;", len(res), "read;", sum(a for a, _ in res), "declare an enum with an Array;", sum(bool(o) for _, o in res), "read its mapping in a validation")
for _, o in res:
    for l in o: print(l)
