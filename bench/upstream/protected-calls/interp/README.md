# Protected sends in the interpreter: Callgrind and prototype (2026-12-01)

Record for [docs/upstream/protected-calls-2026-12-01.md](../../../../docs/upstream/protected-calls-2026-12-01.md).
ruby/ruby master `fb69fe293b` (2026-12-01), release build with YJIT and ZJIT ([build.sh](build.sh)),
unpatched as `master`, with [proto.patch](proto.patch) as `proto`. Measured on a 2-core a1 orb with Valgrind 3.24
(Callgrind Ir only; no timing here).

* [micro.rb](micro.rb): one method runs a `while` loop of N sends with an explicit receiver; shapes are an iseq
  method, an `attr_reader` (alias) and an alias of `Hash#[]` in a Hash subclass (OO1's `_get`), each public and
  protected. Ir per call = (Ir at 40,000 − Ir at 20,000 calls) / 40,000 minus the empty loop.
  [ir.txt](ir.txt) master, [pir.txt](pir.txt) proto, raw totals. Function attribution per call:
  [attribution.txt](attribution.txt) ([diff.sh](diff.sh) over [callgrind-dumps.tar.xz](callgrind-dumps.tar.xz)).
* [micro2.rb](micro2.rb) / [jit.sh](jit.sh): one send per call of a small method called N times, so YJIT and ZJIT
  compile it (default thresholds). Ir per call above an empty method call. [jit2.tsv](jit2.tsv) master and proto in
  all three modes; A/A reruns of master: [aa-interp.tsv](aa-interp.tsv), [aa-yjit.tsv](aa-yjit.tsv),
  [aa-zjit.tsv](aa-zjit.tsv).
* Exactness: [probe.rb](probe.rb) (379 result lines; [probe.base.txt](probe.base.txt) is master's output) gives
  identical output on proto in the interpreter, `--yjit` and `--zjit --zjit-call-threshold=1`.
  [ractor.rb](ractor.rb): 8 Ractors, allowed and denied callers on one shareable receiver, same counts as master.
* [count.patch](count.patch): `RubyVM.protected_sends(on)` instrumentation used by the census
  ([../census](../census) when present).

Tests on proto: `make test-all` for test_method, test_refinement, test_module, test_class, test_object, test_call,
test_super, test_alias, test_gc_compact, test_basicinstructions, test_struct, test_nomethod_error, test_ractor,
test_yjit: 1,224 tests, 0 failures, 7 skips; `make btest` 2,150 PASS; `make test-spec` on spec/ruby/language,
core/module, core/kernel, core/basicobject: 6,491 examples, 0 failures.
