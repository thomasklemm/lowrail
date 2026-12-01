#!/usr/bin/env python3
"""Compare inventory.json with the ledger sections and the queue items. Usage: check_ledger.py DIR LEDGER ITEMS"""
import json, re, sys, glob

DIR, LEDGER, ITEMS = sys.argv[1:4]
recs = [r for r in json.load(open(f"{DIR}/inventory.json"))["records"] if not r["excluded"]]
text = open(LEDGER).read()
sections = {}
for m in re.finditer(r"^## (.+?)\n(.*?)(?=^## |\Z)", text, re.M | re.S):
    sections[m.group(1).strip()] = m.group(2)


def where(r):
    link = f"github.com/{r['repo']}/{'pull' if r['type'] == 'pr' else 'issues'}/{r['number']}"
    pat = re.compile(re.escape(link) + r"(?![0-9])", re.I)
    return [s for s, body in sections.items() if pat.search(body)]


want = {"merged": "Merged", "closed": "Closed", "open": "Open", "draft": "Open"}
print("== PRs missing from the ledger or in the wrong section")
for r in recs:
    if r["type"] != "pr":
        continue
    secs = where(r)
    sec_names = [s.split(" ")[0] for s in secs]
    target = want[r["status"]]
    if not secs:
        print(f"MISSING {r['repo']}#{r['number']} {r['status']} {r['title'][:60]}")
    elif target not in sec_names:
        print(f"SECTION {r['repo']}#{r['number']} {r['status']} in {secs}")
print("== issues missing")
for r in recs:
    if r["type"] == "issue" and not where(r):
        print(f"ISSUE {r['repo']}#{r['number']} {r['status']} {r['title'][:60]}")

print("== queue items vs GitHub")
by = {(r["repo"].lower(), r["number"]): r for r in recs if r["type"] == "pr"}
qmap = {"open": "ready", "draft": "draft", "merged": "merged", "closed": "closed"}
seen = set()
for path in sorted(glob.glob(f"{ITEMS}/*.md")):
    fm = open(path).read().split("---", 2)[1]
    get = lambda k: (m.group(1).strip().strip('"') if (m := re.search(rf"^{k}:[ \t]*(.*)$", fm, re.M)) else "")
    iid, repo, pr, state = get("id"), get("repo"), get("pr"), get("state")
    if not pr:
        if state in ("draft", "ready", "merged", "closed"):
            print(f"NOPR {iid} {repo} state={state}")
        continue
    r = by.get((repo.lower(), int(pr)))
    seen.add((repo.lower(), int(pr)))
    if not r:
        print(f"UNKNOWN {iid} {repo}#{pr} state={state}")
        continue
    gh = qmap[r["status"]]
    if state != gh and not (state == "superseded" and gh == "closed"):
        print(f"STATE {iid} {repo}#{pr}: item {state}, GitHub {gh}")
    if r["status"] in ("open", "draft") and get("head") and not r["head"].startswith(get("head")[:10]) and not get("head").startswith(r["head"][:len(get('head'))]):
        print(f"HEAD {iid} {repo}#{pr}: item {get('head')}, GitHub {r['head']}")
print("== PRs without a queue item")
for k, r in by.items():
    if k not in seen:
        print(f"NOITEM {r['repo']}#{r['number']} {r['status']} {r['created_at'][:10]}")
