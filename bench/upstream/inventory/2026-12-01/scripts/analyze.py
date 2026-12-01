#!/usr/bin/env python3
"""Derive per-PR and per-issue inventory facts from fetch.py's raw data.

Usage: python3 scripts/analyze.py DIR ITEMS_DIR
Writes DIR/inventory.json (one record per PR and issue) and DIR/inventory.tsv, prints the totals.
"""
import json, sys, glob, re, collections

DIR, ITEMS = sys.argv[1], sys.argv[2]
ME = "thomasklemm"
BOTS = {"coderabbitai", "github-actions", "chatgpt-codex-connector", "copilot-pull-request-reviewer", "dependabot",
        "Copilot", "codecov", "rails-bot"}
# Left out on Thomas's instruction (removed pre-Lowrail PRs) and as separate projects (Roundhouse, see the ledger).
EXCLUDED_REPOS = {"roundhouse-rb/roundhouse"}

meta = json.load(open(f"{DIR}/meta.json"))
prs = json.load(open(f"{DIR}/prs.json"))
issues = json.load(open(f"{DIR}/issues.json"))
base_ci = json.load(open(f"{DIR}/base-ci.json"))
recheck = json.load(open(f"{DIR}/open-recheck.json"))
landed_notes = json.load(open(f"{DIR}/landed-notes.json"))["notes"]

items = {}
for path in glob.glob(f"{ITEMS}/*.md"):
    text = open(path).read()
    fm = text.split("---", 2)[1]
    get = lambda k: (m.group(1).strip().strip('"') if (m := re.search(rf"^{k}:[ \t]*(.*)$", fm, re.M)) else "")
    if get("pr"):
        items[(get("repo"), int(get("pr")))] = {"id": get("id"), "state": get("state"), "head": get("head")}


def human(login):
    return login and login != ME and login not in BOTS and not login.endswith("[bot]")


def ours(person):
    user = (person.get("user") or {}).get("login")
    # ampagent: our own early commits, made under the Amp agent's default identity.
    return user in (ME, "ampagent") or person.get("email") == "github@tklemm.eu" or person.get("name") in ("Thomas Klemm", "ampagent")


def failing(rollup):
    out = []
    for c in ((rollup or {}).get("contexts") or {}).get("nodes", []):
        if c["__typename"] == "CheckRun" and c.get("conclusion") in ("FAILURE", "TIMED_OUT", "STARTUP_FAILURE"):
            out.append(c["name"])
        elif c["__typename"] == "StatusContext" and c.get("state") in ("FAILURE", "ERROR"):
            out.append(c["context"])
    return sorted(set(out))


def status(p):
    if p.get("mergedAt"):
        return "merged"
    if p["state"] == "CLOSED":
        return "closed"
    return "draft" if p.get("isDraft") else "open"


records = []
for p in prs:
    repo = p["repository"]["nameWithOwner"]
    st = status(p)
    tl = p["timelineItems"]["nodes"]
    closes = [e for e in tl if e["__typename"] == "ClosedEvent"]
    commits = [n["commit"] for n in p["commits"]["nodes"]]
    foreign, base_merges = [], []
    for c in commits:
        merge = c["parents"]["totalCount"] > 1
        if ours(c["author"]) and (ours(c["committer"]) or c["committer"].get("email") == "noreply@github.com"):
            if merge:
                base_merges.append(c["oid"][:10])
            continue
        who = (c["author"].get("user") or {}).get("login") or c["author"]["name"]
        committer = (c["committer"].get("user") or {}).get("login") or c["committer"]["name"]
        (base_merges if merge else foreign).append(
            c["oid"][:10] if merge else f'{c["oid"][:10]} {who}/{committer}: {c["messageHeadline"][:70]}')
    pushes_by_others = [f'{e["createdAt"]} {(e["actor"] or {}).get("login")}' for e in tl
                        if e["__typename"] == "HeadRefForcePushedEvent" and (e["actor"] or {}).get("login") != ME]

    # Our last word: comment, review or thread reply (pushes don't answer a question).
    said = [c["createdAt"] for c in p["comments"]["nodes"] if (c["author"] or {}).get("login") == ME]
    said += [r["submittedAt"] for r in p["reviews"]["nodes"] if (r["author"] or {}).get("login") == ME and r["submittedAt"]]
    for t in p["reviewThreads"]["nodes"]:
        said += [c["createdAt"] for c in t["comments"]["nodes"] if (c["author"] or {}).get("login") == ME]
    last_said = max(said, default="")
    waiting = []
    for c in p["comments"]["nodes"]:
        login = (c["author"] or {}).get("login")
        if human(login) and c["createdAt"] > last_said:
            waiting.append({"kind": "comment", "by": login, "at": c["createdAt"], "url": c["url"], "body": c["body"][:400]})
    for r in p["reviews"]["nodes"]:
        login = (r["author"] or {}).get("login")
        if human(login) and r["submittedAt"] and r["submittedAt"] > last_said and (r["body"].strip() or r["state"] == "CHANGES_REQUESTED"):
            waiting.append({"kind": f"review {r['state']}", "by": login, "at": r["submittedAt"], "url": r["url"], "body": r["body"][:400]})
    for t in p["reviewThreads"]["nodes"]:
        cs = t["comments"]["nodes"]
        if cs and not t["isResolved"] and human((cs[-1]["author"] or {}).get("login")):
            waiting.append({"kind": "inline" + (" (outdated)" if t["isOutdated"] else ""), "by": cs[-1]["author"]["login"],
                            "at": cs[-1]["createdAt"], "url": cs[-1]["url"], "body": cs[-1]["body"][:400]})

    head = commits[-1] if commits else {}
    again = recheck["prs"].get(f"{repo}#{p['number']}")
    head_fail = sorted({c["name"] for c in again["checks"] if c["result"] in ("FAILURE", "ERROR", "TIMED_OUT", "STARTUP_FAILURE")}) if again else []
    base = base_ci.get(f'{repo}:{p["baseRefName"]}') or {}
    base_fail = failing(base.get("statusCheckRollup"))
    item = items.get((repo, p["number"]), {})
    records.append({
        "type": "pr", "repo": repo, "number": p["number"], "url": p["url"], "title": p["title"], "status": st,
        "created_at": p["createdAt"], "merged_at": p.get("mergedAt"), "merged_by": (p.get("mergedBy") or {}).get("login"),
        "closed_at": p.get("closedAt") if st == "closed" else None,
        "closed_by": ((closes[-1].get("actor") or {}).get("login") if closes else None) if st == "closed" else None,
        "head": p["headRefOid"][:10], "commits": p["commits"]["totalCount"],
        "foreign_commits": foreign, "base_merges": base_merges, "force_pushes_by_others": pushes_by_others,
        "reworked": bool(foreign or pushes_by_others),
        "landed": (landed_notes.get(f"{repo}#{p['number']}") or
                   ("changed by others, not audited" if foreign or pushes_by_others else "as our head")) if st == "merged"
                  else landed_notes.get(f"{repo}#{p['number']}"),
        "mergeable": again["mergeable"] if again else None,
        "merge_state": again["merge_state"] if again else None,
        "review_decision": p.get("reviewDecision"),
        "ci": (head.get("statusCheckRollup") or {}).get("state") if st in ("open", "draft") else None,
        "ci_failing": head_fail, "ci_failing_on_base_too": sorted(set(head_fail) & set(base_fail)),
        "ci_failing_only_here": sorted(set(head_fail) - set(base_fail)),
        "waiting_on_us": sorted(waiting, key=lambda w: w["at"]),
        "excluded": repo in EXCLUDED_REPOS,
        "queue_item": item.get("id"), "queue_state": item.get("state"), "queue_head": item.get("head"),
    })

for i in issues:
    tl = i["timelineItems"]["nodes"]
    closes = [e for e in tl if e["__typename"] == "ClosedEvent"]
    said = max([c["createdAt"] for c in i["comments"]["nodes"] if (c["author"] or {}).get("login") == ME], default=i["createdAt"])
    waiting = [{"kind": "comment", "by": c["author"]["login"], "at": c["createdAt"], "url": c["url"], "body": c["body"][:400]}
               for c in i["comments"]["nodes"] if human((c["author"] or {}).get("login")) and c["createdAt"] > said]
    records.append({
        "type": "issue", "repo": i["repository"]["nameWithOwner"], "number": i["number"], "url": i["url"],
        "title": i["title"], "status": i["state"].lower(), "state_reason": i.get("stateReason"),
        "created_at": i["createdAt"], "closed_at": i.get("closedAt"),
        "closed_by": (closes[-1].get("actor") or {}).get("login") if closes else None,
        "closed_with": ((closes[-1].get("closer") or {}).get("url") if closes else None),
        "waiting_on_us": waiting, "excluded": False,
    })

records.sort(key=lambda r: (r["type"], r["repo"].lower(), r["number"]))
json.dump({"read_at": meta["read_at"], "recheck_at": recheck["read_at"],
           "source": "prs.json, issues.json, base-ci.json from fetch.py; mergeable and CI of open PRs from open-recheck.json", "records": records},
          open(f"{DIR}/inventory.json", "w"), indent=1)
cols = ["type", "repo", "number", "status", "created_at", "merged_at", "merged_by", "closed_at", "closed_by", "landed",
        "mergeable", "ci_failing_only_here", "ci_failing_on_base_too", "queue_item", "queue_state", "excluded", "title"]
with open(f"{DIR}/inventory.tsv", "w") as f:
    f.write("\t".join(cols + ["waiting_on_us"]) + "\n")
    for r in records:
        f.write("\t".join("" if r.get(c) in (None, []) else (", ".join(r[c]) if isinstance(r[c], list) else str(r[c])) for c in cols) + f"\t{len(r['waiting_on_us'])}\n")

tot = collections.defaultdict(collections.Counter)
for r in records:
    if r["type"] == "pr" and not r["excluded"]:
        tot[r["repo"]][r["status"]] += 1
        tot["ALL"][r["status"]] += 1
for repo in sorted(tot, key=lambda k: (k == "ALL", -sum(tot[k].values()), k.lower())):
    c = tot[repo]
    print(f"{repo}\t{sum(c.values())}\t{c['merged']}\t{c['open']}\t{c['draft']}\t{c['closed']}")
