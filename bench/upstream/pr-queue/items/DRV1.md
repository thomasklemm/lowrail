---
id: DRV1
repo: sparklemotion/sqlite3-ruby
fork: thomasklemm/sqlite3-ruby
kind: perf
area: UTF-8 text parameter binding
reviewer: flavorjones
branch: thomasklemm/skip-utf8-bind-transcode
head: "07a367dddc91c774cdef3769dffc05e5c1aa2928"
base: main
built_on: "ab955107e4"
depends_on: []
evidence: [docs/upstream/data/driver-cpu]
impact: "Every UTF-8 SQLite text bind in Rails and direct-driver apps avoids a temporary String; a common 20-name lookup drops 162 to 142 objects and 0.82% interpreter query instructions. YJIT select_all drops 1.27% with passing A/A; the pluck instruction window rejects for compilation."
rank: 22
risky: true
state: merged
pr: 769
note: "2026-12-19 (follow-up, coordinator decision: flavorjones promised a review): rebased onto main ab955107e4 (13 commits), range-diff =, Astra approved; suite Ruby 4.0.9 green; pushed with lease from 64b0190a0a; exact-head CI 135/135. Combined follow-up comment for 769/770 posted on 769 after Astra approved a replacement that names the Windows timeout and main's identical scheduled-run failure: https://github.com/sparklemotion/sqlite3-ruby/pull/769#issuecomment-7865848927. 2026-11-20 (read-only check): every comment and review read. Comments: ours 11-06 (failures on main, will rebase once #773 is in) and flavorjones 11-13 13:05 UTC 'Thanks, I'll review!' (posted by his agent, after our 11-13 07:14 rebase onto d1d82840f3); no reviews, no inline comments, no review requests. The promised rebase is done. main has since moved by three Dependabot commits to 875f0c86d5; the PR is mergeable and clean with exact-head CI 135/135, so no rebase (no conflict). Nothing open on our side; awaiting flavorjones's review. 2026-11-18 (rules review): body cleaned per Leave out, thermos-sol body-only approve (a26f9b16), PATCHed live. 2026-11-18 (rules review, docs/upstream/rules-review-2026-11-18-ecosystem.md): body without the SQLite version and no-claim sentence, unposted; code unchanged. Restacked 2026-11-06 into one commit, 16c9550b68, on 48091f4694; force-pushed. C change identical to b2735e1a77, so measurements stand. Allocation test dropped (DECISIONS e7dccb6: behaviour only, no GC.stat); retained-text mutation test dropped as covered by SQLITE_TRANSIENT and not at risk from this branch. Kept invalid/truncated UTF-8 bound as TEXT with exact bytes (catches a scrub/validate regression the suite misses) and invalid US-ASCII still raising (catches the `!UTF8_P && !USASCII_P` mutant). Reasoning and measurements now in the commit message. Skeptic nits on the restack applied (f9005a2 history, system SQLite 3.40.1). Body unchanged. Earlier passes name old heads. Claude Code final review 2026-11-06: f1709a4f53 = 16c9550b68 with an identical tree; the commit message drops its measurement paragraph (numbers stay in the body and driver-cpu.md) and rewords the tests paragraph (\"a change to this branch\" read as a git branch). Body unchanged; no CHANGELOG entry (flavorjones adds them at merge, as on #758). 2026-11-13: rebased onto main d1d82840f3 (#773 merged) and force-pushed with a lease on f1709a4f53; range-diff identical, message unchanged, Thomas author/committer, no trailers. Suite 430 runs, 0 failures, 1 skip on Ruby 4.0.7. Exact-head CI 135/135 green (runs 43384286134, 43384285997), incl. test source (windows, 3.3, enable); sqlcipher (windows, mingw) is now sqlcipher (windows, ucrt) after #773 and passes. Title/body unchanged, no comment; mergeable, clean."
passes:
  - {reviewer: astra, orb: T-01a2746e-cdb3-7160-a432-f570c8b5f410, head: "07a367dddc91c774cdef3769dffc05e5c1aa2928", date: 2026-12-19, verdict: approve, open: "Rebase approved; main changed prepare, not bind_param or step; step-to-EOF identical to the old PR."}
  - {reviewer: skeptic, head: "b2735e1a77898954b21d1cd4f2f8b0dc518200bb", date: 2026-11-05, verdict: approve, open: "Publish the linked driver-cpu.md report before upstream use."}
  - {reviewer: sol, head: "b2735e1a77898954b21d1cd4f2f8b0dc518200bb", date: 2026-11-06, verdict: nits, open: "Add engine-independent invalid-UTF-8 and retained-binding tests; clarify String allocation and measurement scope."}
  - {reviewer: astra, head: "b2735e1a77898954b21d1cd4f2f8b0dc518200bb", date: 2026-11-06, verdict: nits, open: "No exactness finding; add behavioural coverage and clarify the body."}
  - {reviewer: skeptic, head: "c55ce350e32f4cf05ff7f7680120d011e84eba59", date: 2026-11-06, verdict: approve, open: "No must-fix; behavioural tests and body confirmed, public footer HTTP 200."}
  - {reviewer: sol, head: "c55ce350e32f4cf05ff7f7680120d011e84eba59", date: 2026-11-06, verdict: nits, open: "No code or body fixes; asked that new tests pass on main and HEAD, which the skeptic already ran."}
  - {reviewer: astra, head: "c55ce350e32f4cf05ff7f7680120d011e84eba59", date: 2026-11-06, verdict: approve, open: "No source/body fixes."}
  - {reviewer: claude-code, head: "f1709a4f539ddec0363b18daab0e0b057c0959b9", date: 2026-11-06, verdict: approve, open: "Reviewed 16c9550b68; message-only fix applied. Bind matrix (33 kinds of string incl. broken/frozen/shared/subclass UTF-8, US-ASCII, Latin-1, SJIS, UTF-16/32, UTF8-MAC, CESU-8, binary, Blob; with and without default_internal ISO-8859-1; positional and named) identical to main on Ruby 3.2.11/3.3.13/3.4.12/4.0.9 (system SQLite 3.40.1): bytes, types, errors, caller string unchanged. New tests pass on main and kill 4 mutants (&& !USASCII_P, scrub, raise on broken, blob for broken). Suite 430/880 green on 4.0.9. Exact-head CI 133 pass, 2 fail: sqlcipher mingw (target not found) and Windows 3.3 collation, both failing on upstream main schedule run 41797589777; earlier busy_timeout flake fails on main in 5+ runs. Nothing open."}
  - {reviewer: sol, head: "f1709a4f539ddec0363b18daab0e0b057c0959b9", date: 2026-11-06, verdict: approve, open: "Final confirm on restacked head; no findings."}
  - {reviewer: astra, head: "f1709a4f539ddec0363b18daab0e0b057c0959b9", date: 2026-11-06, verdict: approve, open: "Final confirm on restacked head; no findings."}
  - {reviewer: claude-code, head: "64b0190a0a5df7abc35368535aa791f192bc65b4", orb: T-01a1ded6-4813-7653-94e8-9b8375d70deb, date: 2026-11-15, verdict: nits, open: "Footer cleanup (DECISIONS 4eb18bee, Fixed parts): reviewed the old and new body word diff. Only the <sub> footer and Lowrail links are removed and, where useful, one how-found clause is added; numbers, tables, scripts and wording unchanged; no internal labels or private names. Clause backed by driver-cpu.md. Nit not applied (wording predates this cleanup): 'do not claim a request-level speedup' is on the DECISIONS leave-out list."}
  - {reviewer: thermos-sol, orb: "T-01a1ee72-6d4f-7377-b2ff-f1240d8bebeb", head: "64b0190a0a5df7abc35368535aa791f192bc65b4", date: 2026-11-18, verdict: approve, open: "body only; live/generated bodies, source, record and upstream template checked; both rubrics self-performed, no delegation. UTF-8 predicate, SQLite copy and invalid-encoding behavior agree with source; table agrees with driver record. No body correction needed; not a new code approval."}
---

# Avoid a redundant String when binding UTF-8 text

While measuring the CPU cost of Ruby's database drivers, I found that binding a UTF-8 string currently allocates a redundant String through `rb_str_encode`: the condition `!UTF8_P(value) || !USASCII_P(value)` is always true. A lookup such as `where(name: names).pluck(:id)` makes one unnecessary String for every name.

Pass UTF-8 strings straight to SQLite, which still takes its own copy. Other encodings keep their existing conversion, including errors for invalid US-ASCII strings.

Objects and Callgrind instructions per 20-name Active Record lookup, Ruby 4.0, no JIT:

| | Before | After |
|---|---:|---:|
| Objects | 162 | 142 |
| Instructions | 1,092,175 | 1,083,184 |
