---
id: PCC1
repo: ruby/ruby
kind: perf
area: VM, protected method calls (vm_call_method)
reviewer: "ko1 or jhawthorn (call caches)"
branch: thomasklemm/protected-call-cache
head: "a3a8cd32b5625c5a4bdf867e6dd222ef95adfb0a"
base: master
built_on: "fb69fe293b0aeba0dc8f86a5b2ceb153ac4e5173"
depends_on: []
stacked_on:
alternative_of:
tracker: "Shopify/ruby#1109 (ZJIT side only)"
impact: "Every protected call with an explicit receiver in the interpreter and in ZJIT's dynamic sends (Ruby master fb69fe293b, Callgrind Ir per call, jit.sh, master twice as A/A, head a3a8cd32b5): no JIT, Hash#[] through a protected alias (OO1's _get) 499 -> 327, iseq method 457 -> 228, attr_reader 378 -> 174, attr_writer 490 -> 243 (public 263 / 166 / 109 / 177); master ZJIT's protected fallback 561 / 573 / 449 / 531 -> 389 / 342 / 242 / 282. YJIT unchanged (own guard). No slower input: three allowed caller classes rotating on one receiver class 791 -> 711 (ZJIT 650 -> 572). Census: every protected call site and receiver class in 8 apps saw one caller class. Request-level effect: docs/upstream/protected-calls-2026-12-01.md."
rank: 50
risky: true
state: held
pr:
evidence: ["bench/upstream/protected-calls/interp/README.md", "bench/upstream/protected-calls/interp/a3a8cd32b5.tsv", "bench/upstream/protected-calls/interp/fixed-4876416b0e.tsv", "docs/upstream/protected-calls-2026-12-01.md"]
note: "2026-12-01 (thermos-opus on 4876416b0e, changes): fixes adopted in a3a8cd32b5: Ruby::Box guard in vm_cc_new (box.rb: master denies a String caller whose box lacks the included module, 4876416b0e allowed it); ATTRSET branch keeps the fast path on a passed copy (attr_writer had been 540 Ir vs master 492); the reviewer's restructure (miss path runs only kind_of and RB_OBJ_WRITE of caller_klass, one vm_call_protected_on_stack helper, denials through vm_call_method_missing_body, HIT flag removed) for L3 -> L2 and the slowest input; comments and commit-message body as given, numbers paragraph added. Not taken: IMEMO_FL_USER7/8 defines (same bits), FCALL caches also 64 bytes, protected zsuper not kept. a3a8cd32b5: probe.rb and probe2.rb identical in 3 modes, box.rb and gc_reuse3.rb (0/30,000) as master, ractor identical, targeted test-all with test_box and test_settracefunc 1,416 / 0 failures, btest PASS, ruby/spec 6,491 / 0. Delta confirms asked from thermos-opus and opus. 2026-12-01 (opus on ba1e6a0290, changes): must-fix 1, no write barrier on the weak caller_klass store, so a minor GC freed a young caller class and an unrelated class reusing its slot passed the check (gc_reuse.rb, reproduced here 3/3 on ba1e6a0290, 0/3 on master and on the fix); RB_OBJ_WRITTEN adopted verbatim in 4876416b0e. Must-fix 2 (64-byte heap slot, not 56 bytes) adopted verbatim in the commit message. Must-fix 3: slowest-input numbers re-run (fixed-4876416b0e.tsv). Nits: (c) nested branches and call_ set before them adopted; (d) wording adopted; (b) not taken, since IMEMO_FL_USER7-9 are not defined and the FL_USER12-14 bits are the same; (a) leaf-builtin TracePoint difference only with core methods made protected, covered by the core-redefinition exemption, not taken. Fixed head: probe identical in 3 modes, ractor identical, targeted test-all 1,225 / 0 failures, btest 2,150 PASS. thermos-opus told about the new head. 2026-12-01 (reviewers): thermos-sol (GPT-6.1 Sol, thread T-01a2307c-4ddf-7783-8764-e3630e90308b) stopped on OpenAI's cyber-safety check before reviewing; per DECISIONS (Anthropic models where OpenAI's checks stop a review) the detailed pass runs as thermos-opus (T-01a2307e-ec12-75a4-80cd-371fde75b41e), briefed as a plain correctness and maintainability review against master; an opus review runs alongside (T-01a2307c-e26b-721d-a428-592dc16a0eb3). Stays held either way. 2026-12-01: research candidate from the protected-calls study, not opened. ruby/ruby needs Thomas to name the item and retell it (DECISIONS, Submission queue) and a ruby-bench effect for a new mechanism (Readability gate L2). Reviews: thermos-sol and opus on ba1e6a0290."
ownership: {date: 2026-12-01, checked: ["Shopify/ruby#1109 and what references it"], hits: ["tracker: Shopify/ruby#1109 (open): ZJIT: Support protected methods"]}
passes:
  - {reviewer: thermos-opus, head: "4876416b0eea2c9375f0faa7f4cabcb89fbceb91", orb: T-01a2307e-ec12-75a4-80cd-371fde75b41e, date: 2026-12-01, verdict: changes, open: "Write-barrier fix confirmed (gc_reuse3: 64/300,000 unrelated callers passed on ba1e6a0290, 0 on 4876416b0e); no other unbarriered VALUE store. Must-fixes: Ruby::Box exactness, protected attr_writer slower than master, L3 readability (restructure given), comments, commit message; all adopted in a3a8cd32b5 except the noted nits."}
  - {reviewer: opus, head: "ba1e6a0290b60439b74e3f7864f8ce31d16d26d4", orb: T-01a2307c-e26b-721d-a428-592dc16a0eb3, date: 2026-12-01, verdict: changes, open: "Must-fixes: write barrier on caller_klass (demonstrated GC slot-reuse difference), 64-byte heap slot wording, re-run slowest inputs; all adopted in 4876416b0e. Differential probe 1,487 cases x 3 modes (4,461 results per build): only difference the leaf-builtin TracePoint case with core methods made protected (nit). Slowest input three rotating callers +7.4% (ba1e6a0290), +9.8% with the fix; ZJIT +12.4% with the fix. Wins hold: get_prot 500 -> 313, kw_prot 615 -> 447, splat_prot 556 -> 436."}
---

# Keep the fast path of protected calls in their call cache

A protected method called with an explicit receiver (`other.secret`) passes only when the caller's `self` is a kind of the method's class. `vm_call_method` checks that and then runs the call on a stack copy of the call cache, because the cache is shared by all callers. The fast path set up for the call is thrown away each time, so every protected call redoes method dispatch and argument setup. That costs more than the check itself.

This keeps that fast path in a protected method's call cache, behind the same check, and remembers the class of the last caller `self` that passed so that callers of exactly that class skip the check. A class's ancestors only grow, so a class that passed keeps passing (nothing is remembered with Ruby::Box, where ancestors differ per box); anything that changes the method invalidates the cache as before. Call caches of protected methods move from the 40-byte to the 64-byte heap slot.

BENCHMARK_TABLE
