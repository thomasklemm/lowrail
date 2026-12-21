# Protected sends in the interpreter: Callgrind and prototype (2026-12-01)

Record for [docs/upstream/protected-calls-2026-12-01.md](../../../../docs/upstream/protected-calls-2026-12-01.md).
ruby/ruby master `fb69fe293b` (2026-12-01), release build with YJIT and ZJIT ([build.sh](build.sh)),
unpatched as `master`, with [proto.patch](proto.patch) as `proto`, and with [proto2.patch](proto2.patch) (proto plus a
second-chance bit for alternating caller classes; the candidate, queue item PCC1 at `ba1e6a0290`) as `proto2`. Measured on a 2-core a1 orb with Valgrind 3.24
(Callgrind Ir only; no timing here).

* [micro.rb](micro.rb): one method runs a `while` loop of N sends with an explicit receiver; shapes are an iseq
  method, an `attr_reader` (alias) and an alias of `Hash#[]` in a Hash subclass (OO1's `_get`), each public and
  protected. Ir per call = (Ir at 40,000 − Ir at 20,000 calls) / 40,000 minus the empty loop.
  [ir.txt](ir.txt) master, [pir.txt](pir.txt) proto, [p2ir.txt](p2ir.txt) proto2, raw totals. Function attribution per call:
  [attribution.txt](attribution.txt) ([diff.sh](diff.sh) over [callgrind-dumps.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/protected-calls/interp/callgrind-dumps.tar.xz)).
* [micro2.rb](micro2.rb) / [jit.sh](jit.sh): one send per call of a small method called N times, so YJIT and ZJIT
  compile it (default thresholds). Ir per call above an empty method call. [jit2.tsv](jit2.tsv) master, proto and
  proto2 in all three modes; [alt.tsv](alt.tsv) the slowest inputs (two or three allowed caller classes alternating
  on one receiver class; `alt1` one class through the same harness), master run twice as A/A; A/A reruns of master: [aa-interp.tsv](aa-interp.tsv), [aa-yjit.tsv](aa-yjit.tsv),
  [aa-zjit.tsv](aa-zjit.tsv).
* Exactness: [probe.rb](probe.rb) (379 result lines; [probe.base.txt](probe.base.txt) is master's output) gives
  identical output on proto in the interpreter, `--yjit` and `--zjit --zjit-call-threshold=1`.
  [ractor.rb](ractor.rb): 8 Ractors, allowed and denied callers on one shareable receiver, same counts as master.
* [count.patch](count.patch): `RubyVM.protected_sends(on)` instrumentation used by the census
  ([../census](../census) when present).

Tests on proto and again on proto2 (same results): `make test-all` for test_method, test_refinement, test_module, test_class, test_object, test_call,
test_super, test_alias, test_gc_compact, test_basicinstructions, test_struct, test_nomethod_error, test_ractor,
test_yjit: 1,224 tests, 0 failures, 7 skips; `make btest` 2,150 PASS; `make test-spec` on spec/ruby/language,
core/module, core/kernel, core/basicobject: 6,491 examples, 0 failures.

proto2 also passes the probe in all three modes and ractor.rb. Its commit adds
`test_protected_method_called_from_different_caller_classes` (test/ruby/test_module.rb); with the caller-class guard
in `vm_call_protected` replaced by `if (1)` the test fails ("NoMethodError expected but nothing was raised").

**Head 4876416b0e** (after the opus review): adds the write barrier on the weak `caller_klass` store. Without it a
minor GC freed a young caller class while an old call cache still named it, and an unrelated class reusing the slot
passed the check ([gc_reuse.rb](gc_reuse.rb), the reviewer's repro: ba1e6a0290 3/3 `:secret`, master and 4876416b0e
3/3 NoMethodError). [fixed-4876416b0e.tsv](fixed-4876416b0e.tsv): master twice (A/A) and the fixed build, all shapes
and the slowest inputs, plus YJIT and ZJIT on the fixed build. Probe identical in all three modes, ractor.rb
identical, targeted test-all 1,225 tests 0 failures, btest 2,150 PASS.

**Head a3a8cd32b5** (after thermos-opus): the miss path runs only the kind_of check and updates the remembered caller
class with `RB_OBJ_WRITE`; nothing is kept under Ruby::Box; protected `attr_writer` keeps its fast path.
[a3a8cd32b5.tsv](a3a8cd32b5.tsv): master, candidate, master (A/A) in the interpreter and ZJIT, every shape including
`aset_*` (attr_writer) and the alternating-caller shapes; every protected shape is at or below master (three rotating
callers 791 → 711 interpreted, 650 → 572 ZJIT). The reviewers' scripts are in [review-probes/](review-probes/)
(probe2.rb, box.rb with `RUBY_BOX=1`, gc_reuse3.rb): identical to master. Targeted test-all with test_box and
test_settracefunc 1,416 tests 0 failures, btest PASS, ruby/spec 6,491 examples 0 failures.
