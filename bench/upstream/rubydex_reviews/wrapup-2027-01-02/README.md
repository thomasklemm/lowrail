# Rubydex wrap-up (2027-01-02)

What was still only in the orbs when the Rubydex coordinator and its reviewers were closed. The files are in
[lowrail-data](https://github.com/thomasklemm/lowrail-data) under this path ([data.tsv](../../../../data.tsv)); every
archive has its own README. Verdicts are in the `passes:` of the queue items.

| File | Contents |
| --- | --- |
| `astra-rdx13-rdx18.tar.xz` | GPT-6.3 Astra on RDX13 to RDX18: probes, patches, logs and a bundle of the 20 heads it reviewed |
| `astra-seven-prs.tar.xz` | GPT-6.3 Astra on the seven PRs open on 2026-12-29 |
| `neon-seven-prs.tar.xz` | Gemini 4 Neon on the same seven |
| `thermos-sol-issue-drafts.tar.xz`, `astra-issue-drafts.tar.xz` | Reviews of the alias-order and included-constant drafts, without the saved GitHub responses |
| `coordinator.tar.xz` | Neon's RDX17 and RDX18 fuzzers, reductions, patches and raw logs from the coordinator's orb |
| `corpus.tar.xz` | Graph dumps of the 20 census apps for RDX13, RDX14 and RDX15 |
| `commits.bundle` | Commits no remote has |

`commits.bundle` needs rubydex c7d71c9 and b5f102a2. Restore a branch with
`git fetch commits.bundle recreate-extended-singletons:recreate-extended-singletons`:

| Branch | Head | What |
| --- | --- | --- |
| `recreate-extended-singletons` | 03c58cd1f1 | RDX18, held |
| `singleton-ancestors-on-reopen` | e79f239746 | RDX17, held, on top of RDX16 |
| `relinearize-singletons`, `neon-descendants-dropped` | 2f06ca54f3, 88e8aa233b | dropped RDX17 versions |
| `rbs-class-aliases` | 8357966666 | the large RDX14, replaced by the slim one |
| `reopen-duplicate-references`, `self-constant-paths-next` | 4b3c9e750f, a1f8ded75b | earlier RDX9 and RDX4 heads |
| `combined` | 5260992b96 | the merged build of the November census |

New in these files: RBS reference offsets that start at the `::`
([plan](../../../../docs/upstream/rubydex-plan.md#next-finds-compare-with-cruby-2026-12-29), `1116:RBS` in Neon's
`probe_results.txt`), and an RDX18 follow-up patch Astra tried and dropped (`rev18-fix.patch`: more wrong empty
singletons, fails Clippy).

**Not saved:** the raw files of round 1 (Astra, thermos-sol), of the RDX6 review (both) and of thermos-sol's round 5.
Those threads were archived before this wrap-up, and an archived thread's files can't be downloaded. Their verdicts are
in the queue items.
