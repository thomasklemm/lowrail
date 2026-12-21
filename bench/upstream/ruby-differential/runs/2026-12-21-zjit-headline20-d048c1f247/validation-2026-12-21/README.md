# Independent check of the singleton-prepend divergence (2026-12-21)

Rebuilt as miniruby (`--enable-zjit`, baseruby 4.0.7) from k0kubun/ruby in the coordinator orb, independent of the
weekly run's builds: `c4d19e8345` (good), `e93c3a1fe4` (first bad), `d048c1f247` (zjit-headline20) and `e93c3a1fe4`
plus [fix-probe.diff](fix-probe.diff) (listed as `fix`; its version string still names `e93c3a1fe4`). Every mode of
every script is in [results.txt](results.txt).

* The weekly repro fails only at `--zjit-call-threshold=1`, as reported.
* With default `--zjit` it fails too when the module is already on the object before the call site warms up
  ([extend_define.rb](extend_define.rb), 30 calls are enough; [variants.rb](variants.rb) cases
  `prepend_before_warmup` and `extend_then_define`). Defining the method on the singleton class directly, prepending a
  module that already has it, and a nested module are fine.
* Cause, from instrumented builds: defining the method on the module does reach `rb_zjit_method_cache_clear` through
  its iclass and invalidates the `(Conn, :start)` patch points, but the recompile asks
  `rb_zjit_class_has_method_override_p(Conn, :start)`, which answers false: `rb_class_foreach_subclass(Conn)` visits
  neither the singleton class nor the iclass, and `rb_zjit_record_singleton_override` returns early for a `T_ICLASS`,
  so the method is never recorded. The probe maps an iclass to its includer before the singleton check; with it every
  case passes in every mode. Only these scripts were run with the probe, not ZJIT's test suite.

Posted to k0kubun as a commit comment on `e93c3a1fe4` with Thomas's OK, 2026-12-21 13:18 UTC:
https://github.com/k0kubun/ruby/commit/e93c3a1fe4faaaf31e9935d52612e209f3cd5cae#commitcomment-216394581
