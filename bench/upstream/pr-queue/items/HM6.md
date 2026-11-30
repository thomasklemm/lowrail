---
id: HM6
repo: hashie/hashie
fork: thomasklemm/hashie
kind: fix
area: Mash method name suffixes (Mash#_method_name_and_suffix, Mash#_method_suffix)
reviewer: dblock
branch: thomasklemm/mash-suffix-boundary
head: "23d9a8e7cfc025bbaa2c70e5bacb4000770bf144"
base: master
built_on: "32fdb4f25f"
introduced_by: 671
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "Mash no longer reads a `_` suffix from the last byte of a Shift_JIS, Big5 or GBK character: since 671 (unreleased, master is 6.1.0) a name ending in such a character answered respond_to? with true and returned the value of the key before it; 6.0.0 answers false and nil. Cost in Duel on Ruby 4.0.10 against master: respond_to? 1.030 to 1.038 under the interpreter, 1.050 to 1.058 under YJIT and 1.044 to 1.075 under ZJIT (where A/A reads 1.008 to 1.042, so the ZJIT job failed in two of three attempts); the three other benchmarks that call suffixed methods 1.012 to 1.040. Against the commit before 671 the same check measured 0.81 to 0.89 on those four."
evidence: [bench/upstream/hashie_perf/suffix-boundary, bench/upstream/hashie_perf/suffix-boundary/duel, bench/upstream/hashie_perf/suffix-boundary/out/sweep, bench/upstream/hashie_perf/review-671]
rank: 1
risky: true
state: in-review
pr:
note: "2026-11-30, coordinator: apply both of Astra's must-fixes and review again. New head 23d9a8e7cf (674) with spare heads 9901e3b9a9 (675) and 27c267292c (676) on the fork branches; they differ from 83aa1ae250, 5717557285 and ddfe16df1a in the comment above SUFFIXES_BY_BYTE only, now one line (in the words of the comment it replaces, since hashie's spellcheck cop rejects Astra's multibyte). The body's last paragraph is Astra's replacement word for word. Suite 1,095 examples, 0 failures and rubocop clean on the new head. Back to Astra for confirmation and to thermos-sol, which had not answered on the old head. Before that: 2026-11-30, Astra: changes on 83aa1ae250 and both spare heads, two must-fixes, both confirmed here: (1) the three-line comment above SUFFIXES_BY_BYTE is inaccurate for a name without a suffix and restates the table; replace it with one line. (2) The body's and the record's ranges left out measurements Duel repeated, because they were read from sorted summaries: respond_to? is 1.030 to 1.058 under the interpreter and YJIT and 1.044 to 1.075 under ZJIT. Impact and record corrected. No runtime difference found. The body below and the head are still the reviewed ones and need Astra's replacement paragraph and a new head; stopped for the coordinator, as told to if a reviewer blocks. thermos-sol has not answered yet. Before that: 2026-11-30, decision (coordinator): option 1, open the head and state the cost in the body in proportion. Unheld; body rewritten for that, head unchanged. To thermos-sol and Astra on 83aa1ae250 (674) and the spare heads 5717557285 (675) and ddfe16df1a (676, fork branches thomasklemm/mash-suffix-boundary-675 and -676); opens with both approvals after rechecking the number and hashie master. Before that, 2026-11-30, second round: the two cheaper guards the coordinator asked for are exact in the same sweep and both cost more than the head. h (name.encoding == US_ASCII or UTF_8, else end_with?) is red under YJIT in 2 of 2 attempts (respond_to? 1.092 and 1.089, suffix reads 1.072 and 1.058) and under ZJIT in 1 of 2 (1.113). i (end_with?(*ALLOWED_SUFFIXES) decides, the table picks the suffix) is red under all three, 14 benchmarks 6 to 36% slower than master. The fresh A/A probe was green in all nine jobs; over both rounds ZJIT A/A read respond_to? between 1.008 and 1.042. The head stays the cheapest exact check measured. Still held: the fallback is to open the head and state the ZJIT cost in the body, which the coordinator decides with Thomas. Heads held/HM6-h and held/HM6-i are in the bundle. Before that, 2026-11-30 HELD by the coordinator's rule: the variant must be exact and green under all three Perf jobs, and none is. The head (`ascii_only? || end_with?`) is exact (0 differing rows against the commit before 671 outside UTF-16/32 on Ruby 3.0.7, 3.4.7, 4.0.10, master and JRuby 10.1.3.0) and green under the interpreter and YJIT in 3 of 3 Duel attempts, but red under ZJIT in 2 of 3: respond_to? 1.071 [1.062, 1.081] and 1.065 [1.054, 1.077] against hashie's 1.05 limit, then 1.044 unsettled; the same benchmark read 1.042 in one of three ZJIT A/A attempts. The `_`-only variants d, e, f and g are red under YJIT or ZJIT in at least one attempt. Not sent to thermos-sol or Astra; the body below is a draft no reviewer has seen. Unblocks with Thomas's call: open as it is and name the ZJIT cost in the body, try a cheaper guard first (a check on name.encoding, or end_with?(*ALLOWED_SUFFIXES) with the table only picking the suffix; neither is measured), or file an issue instead. CHANGELOG number 674 was the next free one at 07:38 UTC; spare heads 675 5717557285 and 676 ddfe16df1a. All heads are in bench/upstream/hashie_perf/suffix-boundary/candidates.bundle (held/HM6, held/HM6-675, held/HM6-676, held/HM6-d to -g); the fork branch stays until the call."
ownership: {date: 2026-11-30, checked: ["open PRs cross-referencing #671","open PRs naming _method_name_and_suffix, _method_suffix that change .spellcheck.txt, CHANGELOG.md, lib/hashie/mash.rb"], hits: []}
passes:
  - {reviewer: astra, head: "83aa1ae250fe022160782753197f053b39a7139f", date: 2026-11-30, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: changes, open: "Two corrections: replace the inaccurate/restating three-line table comment with the one-line boundary explanation; include Duel retry readings in body/impact (interpreter/YJIT 3-6%, ZJIT 4-8%) and state two failed ZJIT attempts. Exact replacements and primary logs in suffix-boundary/astra/README.md. No in-scope runtime counterexample: 185400 encoding cases, public matrices on CRuby 3.0.7/4.0.9/master and JRuby 10.1.3.0, targeted specs 258/0; master fails the new spec. Number 674 must still be next free at opening."}
  - {reviewer: astra, head: "5717557285aa409d9eb13ac754cfbf3815a3fb37", date: 2026-11-30, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: changes, open: "Same two comment/measurement-text corrections as 83aa1ae250; exact replacements and evidence in suffix-boundary/astra/README.md. Fresh branch/full-file comparison confirms only CHANGELOG number/link 674 to 675 differs, with identical parent and commit message. Runtime verdict transfers to these identical code/spec blobs. Number 675 must be next free at opening; not an approval of the current head/body."}
  - {reviewer: astra, head: "ddfe16df1a3d569c35ec2073de37195f182472e3", date: 2026-11-30, orb: T-01a22631-74dc-7570-9aeb-54fb782fa174, verdict: changes, open: "Same two comment/measurement-text corrections as 83aa1ae250; exact replacements and evidence in suffix-boundary/astra/README.md. Fresh branch/full-file comparison confirms only CHANGELOG number/link 674 to 676 differs, with identical parent and commit message. Runtime verdict transfers to these identical code/spec blobs. Number 676 must be next free at opening; not an approval of the current head/body."}
---

# Fix Mash reading a `_` suffix from the last byte of a character

Since #671 Mash finds a method name's suffix from its last byte. In Shift_JIS, Big5 and GBK the second byte of a character can be 0x5F, the byte of `_`, so a name that ends in such a character is read as a key with the `_` suffix:

```ruby
mash = Hashie::Mash.new('得'.encode('Windows-31J') => 'key')
name = '得点'.encode('Windows-31J') # 点 is the bytes 93 5F

mash.respond_to?(name) # => true, false in 6.0.0
mash.public_send(name) # => "key", nil in 6.0.0
```

A name that isn't ASCII is now also checked with `end_with?`, which respects the character boundary. #671 isn't released, so this would be good to have before 6.1.0.

The check has a small cost. In Duel on Ruby 4.0 against master, `respond_to?` measured 3 to 6% more CPU under the interpreter and YJIT, and the three other suffix-call benchmarks 1 to 4%. These benchmarks were faster than before #671 in the earlier comparison. Under ZJIT `respond_to?` measured 4 to 8% more, versus 1 to 4% on identical code. The ZJIT job failed in two of three attempts.
