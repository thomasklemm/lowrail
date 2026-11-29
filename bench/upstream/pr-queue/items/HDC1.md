---
id: HDC1
repo: hashie/hashie
fork: thomasklemm/hashie
kind: feature
area: CI, Danger's pull request comment (.github/workflows/danger-comment.yml, CHANGELOG.md)
reviewer: dblock
branch: thomasklemm/danger-comment-empty
head: "2960c2d70225e1e986d7def1b154bf05dabc28cf"
base: master
built_on: "f608fb1"
tracker: [hashie/hashie#662]
depends_on: []
stacked_on:
alternative_of:
impact: "hashie PRs no longer get a 'Danger Report: No issues found.' comment when Danger has nothing to say, which dblock asked for on HM5's PR (2026-11-28). danger-pr-comment v0.3.0 has the input (comment-empty: false); a comment is still created when Danger reports something, and it is updated to 'No issues found.' once that is fixed."
evidence: [bench/upstream/hashie_duel/comment-settings]
rank: 2
risky: false
state: built
pr:
note: "2026-11-29: asked for by dblock on HM5's PR (issuecomment-7243191677). Opens second: its CHANGELOG line assumes PR number 664. Danger Comment runs from master, so the PR itself still gets the old empty comment; the body says so."
ownership: {date: 2026-11-29, checked: ["hashie/hashie#662 and what references it"], hits: ["tracker: hashie/hashie#662 (merged): Read each value once in Hashie::Hash#to_hash"]}
passes:
  - {reviewer: astra, head: "2960c2d70225e1e986d7def1b154bf05dabc28cf", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: approve, open: "None. Real warning/error/empty reports and released script preserve findings and clear existing comments. Missing reports can leave old comments under either input; fork probe was not a true missing-changelog case. Primary evidence and limits in comment-settings/README.md."}
  - {reviewer: thermos-sol, head: "2960c2d70225e1e986d7def1b154bf05dabc28cf", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: changes, open: "Implementation approved under both rubrics, text changes required: title/CHANGELOG/impact must say creation is suppressed, not all empty comments; existing comments still update. Remove universal/future delivery promises from body/message. Exact replacements, real warning probe and primary evidence in comment-settings/README.md and thermos-sol-comment-settings.tar.gz."}
---

# Don't comment with an empty Danger report

Follow-up to [this comment](https://github.com/hashie/hashie/pull/662#issuecomment-7243191677) on #662. Danger Comment posts "No issues found." on every pull request that Danger has nothing to say about.

`comment-empty: false`, an input of danger-pr-comment's workflow, stops it creating those comments. It still comments when Danger reports something, and it updates that comment to "No issues found." once the problems are fixed. Danger Comment runs from master, so this pull request still gets the old comment.
