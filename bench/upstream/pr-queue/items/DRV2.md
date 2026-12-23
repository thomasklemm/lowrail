---
id: DRV2
repo: sparklemotion/sqlite3-ruby
fork: thomasklemm/sqlite3-ruby
kind: perf
area: Multi-column result rows
reviewer: tenderlove
branch: thomasklemm/fill-multicolumn-rows
head: "633f2ca175b3948cd76f9e99075d17fa3fdae75c"
base: main
built_on: "ab955107e4"
depends_on: []
evidence: [docs/upstream/data/driver-cpu]
impact: "Every multi-column SQLite result row, including default Rails record loads. A complete 1,000-row seven-column model load (to_a, lazy attributes) uses 2.69% fewer YJIT instructions and 1.27% fewer interpreter instructions, with passing A/A and unchanged objects. Native row memory matches main on Ruby 3.2/3.3/3.4; no whole-request saving is established."
rank: 23
risky: true
state: closed
pr: 770
note: "2026-12-19 (follow-up, coordinator decision: flavorjones promised a review): rebased onto main ab955107e4 (13 commits), range-diff =, Astra approved; suite Ruby 4.0.9 green; pushed with lease from 979b9f6b99; exact-head CI 134/135, only failure x64-mingw-ucrt 4.0 test_exit_while_a_ractor_callback_blocks (60s timeout), which also failed in main's scheduled run on ab955107 (run 49750947599). Combined follow-up comment for 769/770 posted on 769 after Astra approved a replacement that names the Windows timeout and main's identical scheduled-run failure: https://github.com/sparklemotion/sqlite3-ruby/pull/769#issuecomment-7865848927. 2026-11-20 (read-only check): every comment and review read. Comments: ours 11-06 (failures on main, will rebase once #773 is in) and flavorjones 11-12 15:08 UTC 'Thanks, I'll review!'; he merged #773 at 16:00 and rebased this branch himself at 16:03 (1c803f55c7); our later pushes 16cc8f7b7a (11-14) and 979b9f6b99 (11-15) are the current head. No reviews, no inline comments, no review requests. main has since moved by three Dependabot commits to 875f0c86d5; mergeable and clean, exact-head CI 135/135, so no rebase. Nothing open on our side; awaiting review. 2026-11-18 (rules review): body cleaned per Leave out, thermos-sol body-only approve (a26f9b16), PATCHed live. 2026-11-18 (rules review, docs/upstream/rules-review-2026-11-18-ecosystem.md): body without the SQLite version and no-claim sentence, unposted; code unchanged. 2026-11-15 (red-PR sweep): the x86_64-linux-musl 3.4 failure on 16cc8f7b7a was a Ruby 3.4.12 segfault in TracePoint#enable inside a Ractor (test_trace_point_that_blocks_in_ractor_callbacks), a flake: the same tree passed on 1c803f55c7 and in 8/8 local runs on Ruby 4.0.7 (full suite 428 runs, 0 failures). No write access to rerun, so re-committed the same tree and message (new committer date) as 979b9f6b99 and force-pushed with a lease; exact-head CI 135/135, mergeable. Restacked to one commit; claude-code approved c69e94955e. 6c212edd9c only rewords the GC sentence in the commit message (Astra), tree identical to c69e94955e. 2026-11-12 16:03 UTC: flavorjones rebased it onto main d1d82840f3 after merging #773 (force-push from 6c212edd9c; committer Mike Dalessio, author Thomas); range-diff identical, message unchanged. Exact-head CI 135/135 green (run 43254550410); mergeable, clean. 2026-11-14 07:59 UTC: removed the `rb_ary_resize` code comment (DECISIONS: no unnecessary code comments; the commit message already gives the reason) and force-pushed 16cc8f7b7a with a lease on 1c803f55c7. Range-diff shows only that line; message byte-identical; Thomas author and committer, no trailers. TruffleRuby still gets a correctly sized row: `list` is `rb_ary_new2(length)`, TruffleRuby's `rb_ary_new_capa` returns `[]`, and its `RARRAY_ASET` is `rb_ary_store`, so filling i = 0..length-1 in order appends each cell. Suite 428 runs, 0 failures, 1 skip on Ruby 4.0.7. Exact-head CI 134/135 (runs 43573776201, 43573776313): x86_64-linux-musl 3.4 segfaulted in TracePoint#enable inside a Ractor (test_trace_point_that_blocks_in_ractor_callbacks); the build is the same as 1c803f55c7, which passed, and musl Ractor tests failed on main before (x86-linux-musl 4.0, run 41797589777). Needs a maintainer rerun (we have no write access). Title/body unchanged, no comment."
passes:
  - {reviewer: astra, orb: T-01a2746e-cdb3-7160-a432-f570c8b5f410, head: "633f2ca175b3948cd76f9e99075d17fa3fdae75c", date: 2026-12-19, verdict: approve, open: "Rebase approved; main changed prepare, not bind_param or step; step-to-EOF identical to the old PR."}
  - {reviewer: skeptic, head: "36d6e1a3bf8142b267cd1c1e405313ab4bbb8c0b", date: 2026-11-05, verdict: approve, open: "Publish the linked driver-cpu.md report before upstream use."}
  - {reviewer: sol, head: "36d6e1a3bf8142b267cd1c1e405313ab4bbb8c0b", date: 2026-11-06, verdict: nits, open: "Clarify seven-column query wording, SQLite version and the measured single-column scope."}
  - {reviewer: astra, head: "36d6e1a3bf8142b267cd1c1e405313ab4bbb8c0b", date: 2026-11-06, verdict: changes, open: "Ruby 3.2/3.3 rb_ary_resize grows exactly-sized buffers; initialize the length without growing capacity and remeasure."}
  - {reviewer: skeptic, head: "10b25aa99e9c1778a6bfc35f661d5ab6f28ec42e", date: 2026-11-06, verdict: approve, open: "Correctness/native memory and final whole-model measurements/body confirmed; supporting evidence exported before handoff."}
  - {reviewer: sol, head: "10b25aa99e9c1778a6bfc35f661d5ab6f28ec42e", date: 2026-11-06, verdict: nits, open: "Body said 20 rows; now 1,000 rows/7,000 stores. Keep the two branches."}
  - {reviewer: astra, head: "10b25aa99e9c1778a6bfc35f661d5ab6f28ec42e", date: 2026-11-06, verdict: changes, open: "TruffleRuby ignores rb_ary_new_capa capacity and its RARRAY_ASET calls rb_ary_store, so pre-sizing adds a store per row there; guard the init with #ifndef TRUFFLERUBY."}
  - {reviewer: skeptic, head: "61fd4988d615a292e566caa3f042d0f263802dfe", date: 2026-11-06, verdict: approve, open: "Guard restores TruffleRuby's original stores by source inspection; CRuby preprocessing independently byte-identical, measured prices/body unchanged. Both own suites pass; no TruffleRuby runtime executed."}
  - {reviewer: sol, head: "61fd4988d615a292e566caa3f042d0f263802dfe", date: 2026-11-06, verdict: approve, open: "TruffleRuby guard and body confirmed; no fixes."}
  - {reviewer: astra, head: "61fd4988d615a292e566caa3f042d0f263802dfe", date: 2026-11-06, verdict: approve, open: "TruffleRuby guard and body confirmed; no fixes."}
  - {reviewer: claude-code, head: "c69e94955e44c8b86a75cd6119a4566dcef90570", date: 2026-11-06, verdict: approve, open: "Reviewed 09e416bb44; comment/message fix applied. Rows of 1-90, 100, 127-129, 255, 256, 500, 1000, 2000 mixed-type columns identical to main on Ruby 3.2.11/3.3.13/3.4.12/4.0.9 incl. values, encodings, frozenness and ObjectSpace.memsize_of; a 150-column row built under GC.stress survives GC.compact and verify_internal_consistency. rb_ary_resize mutant reproduces 3 cols 192 vs 40 B and 2000 cols 24,040 vs 16,040 B on 3.2/3.3, equal on 3.4+, so the comment is earned. TruffleRuby RARRAY_ASET is rb_ary_store (truffleruby 979bbdf rarray.h:404); CI truffleruby and valgrind pass. Suite green on 4.0.9 and 3.3. Exact-head CI 134 pass, 1 fail: sqlcipher mingw (fails on upstream main). Nothing open."}
  - {reviewer: sol, head: "c69e94955e44c8b86a75cd6119a4566dcef90570", date: 2026-11-06, verdict: changes, open: "The no-numbers point came from the coordinator prompt, not a rule; shape-justifying versions and bytes kept. No code finding."}
  - {reviewer: astra, head: "c69e94955e44c8b86a75cd6119a4566dcef90570", date: 2026-11-06, verdict: changes, open: 'Same prompt-induced numbers point; no new test needed (existing suite covers multi-column rows). GC wording fixed in 6c212edd9c.'}
  - {reviewer: claude-code, head: "6c212edd9c751fdb9e4b4173ef373e8fadd0ef6b", date: 2026-11-06, verdict: approve, open: "Message-only change: tree 6488869689 identical to c69e94955e, same parent 48091f4694. GC sentence accurate (rb_ary_store pre-fills nil; cells 0..i-1 written when cell i converts); all lines <= 72, author/committer Thomas Klemm <github@tklemm.eu>, no trailers. PR body and title match DRV2.md; still draft at this head. Nothing open."}
  - {reviewer: sol, head: "6c212edd9c751fdb9e4b4173ef373e8fadd0ef6b", date: 2026-11-06, verdict: approve, open: "Commit message confirm; no findings."}
  - {reviewer: astra, head: "6c212edd9c751fdb9e4b4173ef373e8fadd0ef6b", date: 2026-11-06, verdict: approve, open: "Commit message confirm; no findings."}
  - {reviewer: claude-code, head: "16cc8f7b7ac6fc9bb4272df07693437dad41aaec", orb: T-01a1ded6-4813-7653-94e8-9b8375d70deb, date: 2026-11-15, verdict: approve, open: "Footer cleanup (DECISIONS 4eb18bee, Fixed parts): reviewed the old and new body word diff. Only the <sub> footer and Lowrail links are removed and, where useful, one how-found clause is added; numbers, tables, scripts and wording unchanged; no internal labels or private names. Added clause backed by driver-cpu.md."}
  - {reviewer: thermos-sol, orb: "T-01a1ee72-6d4f-7377-b2ff-f1240d8bebeb", head: "979b9f6b9914ea61c3f4f5b3b06b264c7f9e760c", date: 2026-11-18, verdict: approve, open: "body only; live/generated bodies, source, record and upstream template checked; both rubrics self-performed, no delegation. Known-size row fill, single-column path and frozen results agree with source; full-model table agrees with driver record. No body correction needed; not a new code approval."}
---

# Fill multi-column statement rows at their known size

While measuring the CPU cost of Ruby's database drivers, I found that each cell in a SQLite row goes through `rb_ary_store`, although the final column count is already known. Fetching 1,000 seven-column rows repeats that work 7,000 times.

Set a multi-column row's length once without growing its capacity, then fill its cells. Single-column rows keep their existing path. Values and frozen result rows stay the same.

Callgrind instructions per 1,000-row, seven-column Active Record load (`to_a`), Ruby 4.0:

| Mode | Before | After |
|---|---:|---:|
| Interpreter | 27,190,830 | 26,834,750 |
| YJIT | 13,019,464 | 12,667,677 |
