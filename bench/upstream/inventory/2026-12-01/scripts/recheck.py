#!/usr/bin/env python3
"""Second read of mergeability and every CI check for the open PRs in DIR/prs.json (GraphQL reports UNKNOWN until
GitHub has computed it, and fetch.py reads only the first 100 checks). Usage: recheck.py DIR -> DIR/open-recheck.json"""
import json, subprocess, sys, datetime

DIR = sys.argv[1]
out = {"read_at": None, "prs": {}}
for p in json.load(open(f"{DIR}/prs.json")):
    if p["state"] != "OPEN":
        continue
    repo, n = p["repository"]["nameWithOwner"], p["number"]
    r = subprocess.run(["gh", "pr", "view", str(n), "-R", repo, "--json",
                        "mergeable,mergeStateStatus,headRefOid,isDraft,statusCheckRollup"], capture_output=True, text=True, check=True)
    d = json.loads(r.stdout)
    checks = [{"name": c.get("name") or c.get("context"), "workflow": c.get("workflowName"),
               "result": c.get("conclusion") or c.get("state"), "status": c.get("status"),
               "url": c.get("detailsUrl") or c.get("targetUrl")} for c in d["statusCheckRollup"]]
    out["prs"][f"{repo}#{n}"] = {"mergeable": d["mergeable"], "merge_state": d["mergeStateStatus"],
                                 "head": d["headRefOid"], "draft": d["isDraft"], "checks": checks}
    print(repo, n, d["mergeable"], file=sys.stderr)
out["read_at"] = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")
json.dump(out, open(f"{DIR}/open-recheck.json", "w"), indent=1)
