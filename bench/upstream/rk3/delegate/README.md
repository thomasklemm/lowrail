# RK3: Utils.unescape delegation against the module_function export (2026-11-30)

Trees: rack main `b432304e`, PR head `6bd22a1f` (YARD block and lone `##` removed), and the delegation
`2efc77de` on top of it (fork branch `thomasklemm/unescape-cgi-10`): `Rack::Unescape` uses `module_function`
and Utils defines `unescape(s, encoding = Encoding::UTF_8)` calling `Unescape.unescape(s, encoding)`.

Ruby: master `0d399335b7` built `--enable-zjit --enable-yjit` (the pin of earlier ZJIT records). 4.0.10 was built
with ZJIT first, but its `RubyVM::ZJIT.stats` has no `compiled_side_exit_count`, so the JIT-flat gate cannot run
on it. Interpreter, YJIT and ZJIT all use the one master build. Script: `RK3_delegate.rb` (short escaped string,
10-cookie header with 6 escaped values, a 6-pair form body as the control).

* `pr-vs-deleg/callgrind`, `main-vs-pr/callgrind`: `script/upstream-bench` defaults (objects, Callgrind N=2000
  minus N=0, A/A per cell, brk512 Valgrind).
* `*/wall-{interp,yjit,zjit}`: `--modes "" --wall 30`, one core per cohort (cores 2–12, even CPUs, one per
  physical core), six cohorts run concurrently.
* `checks/`: rack suite on the delegation (Ruby 4.0.9, `CI=spec bundle exec rake`), whole-repo RuboCop
  offense identities on all three trees, and the YARD 0.9.46 / RDoc 7.0.4 / 8.1.0 docs check.

Results are in each directory's `table.md`; the summary went to the coordinating thread.
