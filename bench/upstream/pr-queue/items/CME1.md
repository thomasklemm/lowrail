---
id: CME1
repo: ruby/ruby
kind: fix
area: "vm_insnhelper.c, vm_eval.c: call handlers reading the method entry after argument setup"
reviewer: ko1
branch: keep-cme-across-arg-setup
head: "5294ac893c86e3699654a2aa999dc6ae97445053"
base: master
built_on: "cb3a5a3d121062bc00c0b0e03d1c056c968b0d96"
introduced_by:
tracker: []
depends_on: []
stacked_on:
alternative_of:
thread: T-01a2c1e1-6a12-7175-9e27-45e0eb367ffd
evidence: [bench/upstream/cme1]
impact: "A method removed by Ruby code that runs during its own argument setup (to_hash for **, Warning.warn for an unused block) is called through a freed method entry: segfaults on master and released 4.1.0 for C methods, non-iseq define_method bodies and Struct writers, and RUBY_DEBUG assertion failures for every method kind. Contrived trigger, no known report; found while checking BP2."
rank:
risky: true
state: in-review
pr:
note: "2026-12-29: built on master cb3a5a3d12; two commits (fix 2a42d169a4, attr reader inline 5294ac893c), to be squashed into one on a fresh base before opening. Record in bench/upstream/cme1/README.md: every repro aborts in RUBY_DEBUG master and passes on the branch in release and debug builds under the interpreter, YJIT and ZJIT; the new test fails 3/3 on release master; plain calls unchanged in Callgrind, splat and ** calls up to 6 instructions more. Review: Neon (T-01a2c209-f15b-726a-9bed-a96f628632a9) requested by the coordinator; it is the only model pass so far, not the Astra pass DECISIONS requires for an Opus-led item. Opening needs Thomas to name the item (ruby/ruby). BP2 stays held until this or another fix lands on master."
passes: []
---

# Use the method entry read before argument setup

Setting up a call's arguments can run Ruby code, such as `to_hash` for a `**` argument. If that code removes the method being called and a GC runs, the method entry can be freed, but several call handlers read it from the invalidated call cache afterwards:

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

On master and 4.1 this segfaults or raises an `ArgumentError` with a garbage arity. C methods, non-iseq bmethods and Struct accessors can crash this way, and with `RUBY_DEBUG` iseq methods and attr methods fail the assertion in `vm_cc_cme()` too.

This change reads the method entry once before the argument setup and passes it on, so the call runs the method it started with, as it does when the method is removed during the call.

## For Thomas

What breaks: a call looks up its method, then prepares the arguments. Preparing them can run Ruby code (`to_hash` on a `**` argument, or a `Warning.warn` override for an ignored block). If that code removes the very method being called and a GC runs, nothing references the method's entry any more, so the GC frees it. The call then reads the entry again from the call cache and uses freed memory: a segfault, or the C method's arity read from garbage.

What changes: each affected handler reads the entry once, before the arguments are prepared, keeps it in a local and passes it on instead of reading it again. A local that is still used later stays on the machine stack or in a register, and Ruby's GC scans both, so the entry stays alive until the frame is pushed and holds it.

Why it is safe: in ordinary calls the cache still holds the same entry, so the value is the same as before, only read earlier. When the method is removed during argument setup, the call now runs the method it started with. Release builds already did that for iseq methods whenever the entry happened to survive, and ko1 chose the same for another Ractor invalidating a cache mid-call (`ruby/ruby` 17880). Plain calls run the same instructions; splat and `**` calls take up to 6 more, for keeping the entry in a register (record: bench/upstream/cme1).

The diff is about 90 changed lines in `vm_insnhelper.c`, mostly swapping `vm_cc_cme(cc)` for the entry read earlier, plus call sites in `vm_eval.c` and two helpers in `vm_insnhelper.h`. Also seen while building it, and not changed: YJIT skips `to_hash` for attr and Struct writers and never emits the `strict_unused_block` warning (docs/upstream/yjit-leads.md).
