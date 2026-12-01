#!/usr/bin/env python3
"""Pull every PR and issue by thomasklemm since 2026-10-19 with the details the inventory needs.

Usage: python3 scripts/fetch.py OUTDIR
Writes OUTDIR/search.json (raw search nodes), OUTDIR/prs.json and OUTDIR/issues.json (details per item),
OUTDIR/base-ci.json (CI on each base branch head of open PRs) and OUTDIR/meta.json (queries and time).
"""
import json, subprocess, sys, datetime, os

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
SINCE = "2026-10-19"


def gql(query, **vars):
    cmd = ["gh", "api", "graphql", "-f", f"query={query}"]
    for k, v in vars.items():
        cmd += ["-F" if isinstance(v, int) else "-f", f"{k}={v}"]
    for attempt in range(4):
        p = subprocess.run(cmd, capture_output=True, text=True)
        if p.returncode == 0:
            data = json.loads(p.stdout)
            if "errors" not in data:
                return data["data"]
            err = data["errors"]
        else:
            err = p.stderr
        print("retry", attempt, str(err)[:300], file=sys.stderr)
    raise SystemExit(f"graphql failed: {err}")


SEARCH = """query($q: String!, $c: String) { search(query: $q, type: ISSUE, first: 100, after: $c) {
  issueCount pageInfo { hasNextPage endCursor }
  nodes { __typename
    ... on PullRequest { id repository { nameWithOwner } number title url state isDraft createdAt mergedAt closedAt }
    ... on Issue { id repository { nameWithOwner } number title url state stateReason createdAt closedAt } } } }"""


def search(q):
    nodes, cursor = [], None
    while True:
        d = gql(SEARCH, q=q, **({"c": cursor} if cursor else {}))["search"]
        nodes += d["nodes"]
        if not d["pageInfo"]["hasNextPage"]:
            return nodes, d["issueCount"]
        cursor = d["pageInfo"]["endCursor"]


queries = {
    "prs": f"author:thomasklemm is:pr created:>={SINCE} -user:thomasklemm -org:argos-ri",
    "issues": f"author:thomasklemm is:issue created:>={SINCE} -user:thomasklemm -org:argos-ri",
}
found = {}
for kind, q in queries.items():
    nodes, count = search(q)
    assert len(nodes) == count, (kind, len(nodes), count)
    found[kind] = nodes

COMMENT = "author { login } createdAt url body"
PR_FIELDS = f"""
  id repository {{ nameWithOwner }} number title url state isDraft createdAt updatedAt mergedAt closedAt
  mergedBy {{ login }} mergeable mergeStateStatus reviewDecision maintainerCanModify
  headRefName headRefOid baseRefName baseRefOid headRepository {{ nameWithOwner }}
  mergeCommit {{ oid }}
  timelineItems(last: 60, itemTypes: [CLOSED_EVENT, REOPENED_EVENT, READY_FOR_REVIEW_EVENT, CONVERT_TO_DRAFT_EVENT,
                                       HEAD_REF_FORCE_PUSHED_EVENT, MERGED_EVENT]) {{ nodes {{ __typename
    ... on ClosedEvent {{ actor {{ login }} createdAt stateReason }}
    ... on ReopenedEvent {{ actor {{ login }} createdAt }}
    ... on ReadyForReviewEvent {{ actor {{ login }} createdAt }}
    ... on ConvertToDraftEvent {{ actor {{ login }} createdAt }}
    ... on HeadRefForcePushedEvent {{ actor {{ login }} createdAt afterCommit {{ oid }} beforeCommit {{ oid }} }}
    ... on MergedEvent {{ actor {{ login }} createdAt }} }} }}
  commits(last: 100) {{ totalCount nodes {{ commit {{ oid messageHeadline authoredDate committedDate
    parents {{ totalCount }}
    author {{ name email user {{ login }} }} committer {{ name email user {{ login }} }}
    statusCheckRollup {{ state contexts(first: 100) {{ nodes {{ __typename
      ... on CheckRun {{ name conclusion status detailsUrl }}
      ... on StatusContext {{ context state targetUrl }} }} }} }} }} }} }}
  comments(last: 100) {{ totalCount nodes {{ {COMMENT} }} }}
  reviews(last: 100) {{ totalCount nodes {{ author {{ login }} state submittedAt url body }} }}
  reviewThreads(first: 100) {{ nodes {{ isResolved isOutdated path
    comments(first: 50) {{ nodes {{ {COMMENT} }} }} }} }}
"""
ISSUE_FIELDS = f"""
  id repository {{ nameWithOwner }} number title url state stateReason createdAt updatedAt closedAt
  timelineItems(last: 30, itemTypes: [CLOSED_EVENT, REOPENED_EVENT]) {{ nodes {{ __typename
    ... on ClosedEvent {{ actor {{ login }} createdAt stateReason closer {{ __typename
      ... on PullRequest {{ url }} ... on Commit {{ oid url }} }} }}
    ... on ReopenedEvent {{ actor {{ login }} createdAt }} }} }}
  comments(last: 100) {{ totalCount nodes {{ {COMMENT} }} }}
"""


def details(nodes, fields, batch):
    out = []
    for i in range(0, len(nodes), batch):
        chunk = nodes[i:i + batch]
        q = "query {" + " ".join(
            f'n{j}: node(id: "{n["id"]}") {{ ... on PullRequest {{ {fields} }} ... on Issue {{ {fields} }} }}'
            if False else
            f'n{j}: node(id: "{n["id"]}") {{ ... on {"PullRequest" if n["__typename"] == "PullRequest" else "Issue"} {{ {fields} }} }}'
            for j, n in enumerate(chunk)) + "}"
        d = gql(q)
        out += [d[f"n{j}"] for j in range(len(chunk))]
        print(f"{len(out)}/{len(nodes)}", file=sys.stderr)
    return out


prs = details(found["prs"], PR_FIELDS, 5)
issues = details(found["issues"], ISSUE_FIELDS, 20)

# CI on the current head of each open PR's base branch, to tell our failures from the base's.
bases = sorted({(p["repository"]["nameWithOwner"], p["baseRefName"]) for p in prs if p["state"] == "OPEN"})
base_ci = {}
for repo, ref in bases:
    owner, name = repo.split("/")
    d = gql("""query($o: String!, $n: String!, $r: String!) { repository(owner: $o, name: $n) { ref(qualifiedName: $r) {
      target { ... on Commit { oid committedDate statusCheckRollup { state contexts(first: 100) { nodes { __typename
        ... on CheckRun { name conclusion status detailsUrl } ... on StatusContext { context state targetUrl } } } } } } } } }""",
            o=owner, n=name, r=ref)
    base_ci[f"{repo}:{ref}"] = (d["repository"]["ref"] or {}).get("target")

now = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")
json.dump({"read_at": now, "queries": queries, "since": SINCE,
           "counts": {k: len(v) for k, v in found.items()}}, open(f"{OUT}/meta.json", "w"), indent=1)
json.dump(found, open(f"{OUT}/search.json", "w"), indent=1)
json.dump(prs, open(f"{OUT}/prs.json", "w"), indent=1)
json.dump(issues, open(f"{OUT}/issues.json", "w"), indent=1)
json.dump(base_ci, open(f"{OUT}/base-ci.json", "w"), indent=1)
print(now, {k: len(v) for k, v in found.items()})
