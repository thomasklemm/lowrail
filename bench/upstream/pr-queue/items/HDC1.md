---
id: HDC1
repo: hashie/hashie
fork: thomasklemm/hashie
kind: feature
area: CI, Danger's pull request comment (.github/workflows/danger-comment.yml, CHANGELOG.md)
reviewer: dblock
branch: thomasklemm/danger-comment-empty
head: "fc32b9576053983142d5b91d48687599efd7442d"
merged_head: "fc32b9576053983142d5b91d48687599efd7442d"
base: master
built_on: "18fe7859f4"
tracker: [hashie/hashie#662]
depends_on: []
stacked_on:
alternative_of:
impact: "Avoids creating new Danger comments for empty reports on hashie PRs. Non-empty reports still create comments, and existing report comments are updated when findings clear. Uses danger-pr-comment v0.3.0's existing input, as requested by dblock on 2026-11-28."
evidence: [bench/upstream/hashie_duel/comment-settings]
rank: 2
risky: false
state: merged
pr: 664
note: "2026-11-29 (CHANGELOG rebase, pushed): after Astra and thermos-sol approved the exact candidate, fc32b95760 was force-pushed to the PR branch with a lease on df1ff06a85 (Thomas asked for the rebase; dblock had too). Before that, 2026-11-29, after HD3 merged (12:11 UTC) the CHANGELOG line conflicts and dblock asked for a rebase (12:12 UTC). script/pr-queue rebase refuses (the entry is not on top of its list), so rebased by hand on master 18fe7859f4: candidate fc32b95760 on the fork branch thomasklemm/danger-comment-empty-rebase, both CHANGELOG lines kept with HD3's first, the commit's own diff and message identical, author date kept. The PR branch is still at df1ff06a85 until both reviewers confirm the candidate. Earlier: 2026-11-29: new head df1ff06a85 after thermos-sol's changes verdict on 2960c2d702 (text only): title, commit message, CHANGELOG line, body and impact are its approved wording, which says the input stops creating comments for empty reports and no more; danger-comment.yml is unchanged against 2960c2d702. Astra had approved 2960c2d702. Earlier: 2026-11-29: asked for by dblock on HM5's PR (issuecomment-7243191677). Opens second: its CHANGELOG line assumes PR number 664. Danger Comment runs from master, so the PR itself still gets the old empty comment; the body says so."
ownership: {date: 2026-11-29, checked: ["hashie/hashie#662 and what references it"], hits: ["tracker: hashie/hashie#662 (merged): Read each value once in Hashie::Hash#to_hash","references hashie/hashie#662: hashie/hashie#663 (PR, open, thomasklemm): Comment with Duel's report on passing runs too"]}
passes:
  - {reviewer: astra, head: "2960c2d70225e1e986d7def1b154bf05dabc28cf", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: approve, open: "None. Real warning/error/empty reports and released script preserve findings and clear existing comments. Missing reports can leave old comments under either input; fork probe was not a true missing-changelog case. Primary evidence and limits in comment-settings/README.md."}
  - {reviewer: thermos-sol, head: "2960c2d70225e1e986d7def1b154bf05dabc28cf", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: changes, open: "Implementation approved under both rubrics, text changes required: title/CHANGELOG/impact must say creation is suppressed, not all empty comments; existing comments still update. Remove universal/future delivery promises from body/message. Exact replacements, real warning probe and primary evidence in comment-settings/README.md and thermos-sol-comment-settings.tar.gz."}
  - {reviewer: astra, head: "df1ff06a85a64a15f9b51e746a19057b8cb19265", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: approve, open: "None. Exact remote head and direct tree delta verified; workflow unchanged. All revised text approved unchanged against the released script and rerun differential. Default-branch timing is accurate; 664 remains the expected next number. Second-pass evidence retained in the record and archive."}
  - {reviewer: thermos-sol, head: "df1ff06a85a64a15f9b51e746a19057b8cb19265", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: approve, open: "None. Remote head verified; only the CHANGELOG wording and commit message differ from the first pass, with identical workflow. Title/body/message/CHANGELOG/impact exactly match the approved replacements. 664 is still the expected next number after HD3 at 663. Exact comparisons and rerun 36-case actual-script probe retained in the second-pass record and archive."}
  - {reviewer: astra, head: "fc32b9576053983142d5b91d48687599efd7442d", date: 2026-11-29, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: approve, open: "None. Exact replay on 18fe785: own patch unchanged, direct tree delta exactly HD3, CHANGELOG 663 before 664, message/author/date preserved, Thomas committer, valid signature, no trailers. Title/body unchanged; released Danger differential passes. Rebase evidence in comment-settings/README.md and astra-rebase-confirm.tar.gz."}
  - {reviewer: thermos-sol, head: "fc32b9576053983142d5b91d48687599efd7442d", date: 2026-11-29, orb: T-01a22631-66d1-7451-818c-5ab703764ee5, verdict: approve, open: "None. Exact review ref and parent verified; own patch preserved, old/new tree delta exactly equals merged HD3, 663 precedes 664, workflow/message/author-date preserved, Thomas committer, verified SSH signature and no trailers. Title/body/impact unchanged. PR still at df1ff06; evidence in the rebase-confirmation record and shared archive."}
---

# Don't create comments for empty Danger reports

Follow-up to [this comment](https://github.com/hashie/hashie/pull/662#issuecomment-7243191677) on #662. Danger Comment creates a "No issues found." comment for an empty report by default.

`comment-empty: false` stops creating comments for empty reports. Non-empty reports still get a comment, and existing report comments are still updated to "No issues found." when findings clear. The setting takes effect after merge because Danger Comment runs from master.
