---
id: CME1
repo: ruby/ruby
kind: fix
area: "vm_args.c, vm_insnhelper.c: method entry freed when Ruby code during argument setup removes the method"
reviewer: ko1
branch: keep-cme-entry-alive
head: "fe0757ff1c5b7c4b0f16516d78b1817be06cfd26"
base: master
built_on: "941f90bf95"
introduced_by:
tracker: ["ruby/ruby#21106", "ruby/ruby#17880"]
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c1e1-6a12-7175-9e27-45e0eb367ffd
evidence: [bench/upstream/cme1]
impact: "A method removed by Ruby code that runs during its own argument setup (to_hash for **, a Warning.warn override for an ignored block, a c_call hook before an attr or Struct method) is called through a freed method entry: segfaults or garbage arity errors on master and released 4.1.0, RUBY_DEBUG assertion failures for every method kind. Contrived trigger, no known report; found while checking BP2, whose backport makes the iseq case reachable on 4.1."
rank:
risky: true
state: ready
pr: 21295
note: "2027-01-01: body PATCHed with Thomas's OK after an Opus check: the example can crash instead of crashes, and the allocation list names keyword lookup after a core == is redefined. Code rechecked on master af119e838b by Astra, no push needed. 2026-12-30: Thomas approved the follow-up; fe0757ff1c is pushed to the PR and the body sentence is replaced. Its PR CI was still running then. Earlier, after Neon's review of 6492f6ec4b (changes): follow-up fe0757ff1c on fork branch cme-review-followups-2, not in the PR. It keeps the entry before the ** keyword lookup when a core class redefines == (a redefined Symbol#eql? can then remove the method; master and the PR abort in debug builds), and builds the replacement cache with CLASS_OF(recv) in case another Ractor already set cc->klass to Qundef. Neon's allocation point stands but is the price of correctness: the first attempt 8a350164c1 swapped only under a c_call hook, and the Opus 5.6 review showed an attr writer runs Ruby code (chilled-string warning) before the c_return hook. So the PR body sentence \"Calls whose argument setup runs no Ruby code are unchanged\" needs replacing. Neon's test-gap point is mostly not real: ruby/spec covers the second commit. Refining the called method during argument setup still crashes, on master too: lead in bench/upstream/cme1/README.md. Whether the follow-up goes into the PR is Thomas's call. 2026-12-29, after opening: CI failed two ruby/spec examples (method_spec, unused block warns once per call site). Cause: the private cache made for the warning also received the fastpath, so the next call through the class cache warned again. Second commit 6492f6ec4b puts the original cache back after the warning unless it was invalidated. Both specs, test_method_cache and the warning repros pass in release and RUBY_DEBUG builds; our earlier checks had not run test-spec. 2026-12-29: second design, one commit 9a61b0d9e5 on master 941f90bf95, branch keep-cme-entry-alive (44 changed C lines; keep-cme-super-cc keeps the reviewed c83139a617). Before Ruby code can run during argument setup, the current call's cache is replaced with a new super-type cache, which removal doesn't invalidate and whose entry the GC marks. The first design (branch keep-cme-across-arg-setup, 5294ac893c: read the entry once and pass it to every handler, 186 changed C lines, 162 in vm_insnhelper.c) was dropped after the Opus 5.6 review found two reads it missed (setup_parameters_complex after the warning, VM_CALL_METHOD_ATTR in vm_eval.c after the c_call hook) and the smaller design; that reviewer wrote this design, so a fresh Opus 5.5 thread reviewed it (T-01a2c390-7c94-71df-ac52-0df55dbb0665): changes on c83139a617, because with a c_call hook on, send to an attr_writer dropped the write (VM_CALL_METHOD_ATTR swapped the local on-stack copy for send's cache). 9a61b0d9e5 adopts its guard, test lines and message replacements, and it approved that head in a delta pass; its body pass asked for one replacement sentence, adopted verbatim with its suggested safety sentence. The Neon review of the first design never ran (Gemini needs Amp open on Thomas's device). Record: bench/upstream/cme1/README.md. With this commit the held BP2 backport passes its repros in a RUBY_DEBUG build. Opening needs Thomas to name the item (ruby/ruby)."
ownership: {date: 2026-12-29, checked: ["ruby/ruby#21106 and what references it","ruby/ruby#17880 and what references it"], hits: ["tracker: ruby/ruby#21106 (merged): Memory leak of callcache in single Ractor mode","tracker: ruby/ruby#17880 (merged): Relax vm_cc_cme/vm_cc_call assertions under multi-ractor, extension-s…"]}
passes:
  - {reviewer: opus, orb: TU-035NJdsW6c3Sv9VPAYABFM, head: "6492f6ec4be7c927f796c365c3f74a3b44721b05", date: 2026-12-29, verdict: approve, open: "reviewed the change before the commit; only the comment wording changed after it. 19 removal, redefinition and compaction cases match master; JITs and Ractors read, not run"}
  - {reviewer: opus, orb: T-01a2c354-f255-765f-9880-34f48d32d7d5, head: "5294ac893c86e3699654a2aa999dc6ae97445053", date: 2026-12-29, verdict: changes, open: "first design missed vm_args.c:620 and vm_eval.c VM_CALL_METHOD_ATTR; test too slow at -O0; proposed the super-cache design, adopted as c83139a617"}
  - {reviewer: opus, orb: T-01a2c390-7c94-71df-ac52-0df55dbb0665, head: "c83139a6179cb90411b4f71cf76eb0b4c0f113d5", date: 2026-12-29, verdict: changes, open: "send/__send__ to an attr_writer under a c_call hook dropped the write; guard, test and message replacements adopted in 9a61b0d9e5, plus one reworded message sentence and the suggested comment"}
  - {reviewer: opus, orb: T-01a2c390-7c94-71df-ac52-0df55dbb0665, head: "9a61b0d9e5356193aeb07b921252bcf4a01dc22a", date: 2026-12-29, verdict: approve, open: "delta pass: code, test and commit message approved; item body not yet reviewed (text-only pass requested); nit: 'nothing references' could read 'nothing marks' in the message"}
  - {reviewer: opus, orb: T-01a2c390-7c94-71df-ac52-0df55dbb0665, head: "9a61b0d9e5356193aeb07b921252bcf4a01dc22a", date: 2026-12-29, verdict: approve, open: "text-only body pass: changes (warning trigger overclaimed as crashing in release); replacement sentence and the suggested safety sentence adopted verbatim, which keeps the verdict"}
  - {reviewer: opus, orb: T-01a2c42e-645a-754d-ab54-d120eb286b72, head: "8a350164c1d24a8e11118c2318b746d0e58e75b6", date: 2026-12-29, verdict: changes, open: "follow-up only: swapping only under c_call lets an attr writer's chilled-string or shape warning remove the method before the c_return hook reads the entry; dropped in fe0757ff1c, test case adopted verbatim"}
  - {reviewer: opus, orb: T-01a2c42e-645a-754d-ab54-d120eb286b72, head: "fe0757ff1c5b7c4b0f16516d78b1817be06cfd26", date: 2026-12-30, verdict: approve, open: "follow-up only, delta pass; CLASS_OF change untested except by forcing Qundef in gdb"}
  - {reviewer: thomas, head: "9a61b0d9e5356193aeb07b921252bcf4a01dc22a", date: 2026-12-29, verdict: approve, open: "saw the explanation, a diff excerpt and links to the commit and PR text; asked to open it on ruby/ruby"}
---

# Keep the method entry alive while arguments are set up

Setting up a call's arguments can run Ruby code, such as `to_hash` for a `**` argument. If that code removes the method being called and a GC runs, the method entry can be freed, but the call handlers still read it from the invalidated call cache:

```ruby
klass = Class.new { define_method(:foo, Kernel.instance_method(:object_id)) }
kw = Object.new
kw.define_singleton_method(:to_hash) do
  klass.remove_method(:foo)
  GC.start
  Array.new(100_000) { Object.new }
  {}
end
klass.new.foo(**kw)
```

On master and 4.1 this can segfault or raise an `ArgumentError` with a garbage arity. A `c_call` hook that removes an attr or Struct method can crash or return garbage the same way, and when a `Warning.warn` override removes the method while the ignored-block warning runs, the call reads the entry from the invalidated cache too.

This change gives the call a new call cache of type super just before such code runs. Removing the method doesn't invalidate that cache, and it keeps the method entry alive, so the call runs the method it started with. Plain calls run as before. The new cache costs one allocation for a `**` argument that isn't a Hash, for a `**` argument to a method with keyword parameters once `==` of a core class such as `Symbol` is redefined, for the first ignored-block warning at a call site, and for each attr or Struct call while a `c_call` or `c_return` hook is enabled.

## For Thomas

What breaks: a call looks up its method, then prepares the arguments. Preparing them can run Ruby code: `to_hash` on a `**` argument, a `Warning.warn` override for an ignored block, or a TracePoint before an attr or Struct method. If that code removes the very method being called, the call's cache is marked invalid, and an invalid cache no longer keeps the method's entry alive. A GC then frees it, and the call reads freed memory: a segfault, or a C method's arity read from garbage.

What changes: just before such Ruby code runs, the call swaps its cache for a fresh one of the kind `super` calls use. Those caches aren't registered with the class, so removing the method doesn't invalidate them, and the GC keeps their method entry alive. The swap only lasts for this one call; the call site keeps its own cache.

Why it is safe: in ordinary calls nothing runs Ruby code during argument setup, so nothing changes; plain calls run the same instructions as before. The swap costs one small allocation, only on the slow paths that run Ruby code anyway: a `**` argument that isn't a Hash, the first ignored-block warning, and attr or Struct calls while a C-call TracePoint is on. When the method is removed, the call runs the method it started with, as release builds already did for Ruby methods whenever the entry happened to survive, and as ko1 chose for another Ractor invalidating a cache mid-call (`ruby/ruby` 17880). Caches built on the C stack (`send`, `method_missing`, `Method#call`) were already safe: the GC's stack scan sees their pointer to the entry.

Reusing the `super` type: its only effect is that the cache isn't chained from the class and marks its entry. The VM already uses it for a non-super call (the `method_missing` cache for a bound module method). A dedicated type would need a new flag bit, an enum value and a marking case for the same behaviour.

Also seen while building it, not changed: YJIT skips `to_hash` for attr and Struct writers and never emits the `strict_unused_block` warning (docs/upstream/yjit-leads.md).
