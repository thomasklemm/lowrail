# RUBY19492 sequel counters, 2026-12-16

ruby-bench `benchmarks/sequel` (sequel 5.94.0, sqlite3 1.7.3) with `--yjit --yjit-stats=quiet`, harness `default`,
`YJIT_BENCH_STATS=num_send_dynamic,num_send,send_singleton_class`, 10 warmup and 10 measured iterations; each row is the
per-iteration delta. master is ruby/ruby 5bac883f07, head is aa04219e46 (the PR rebased onto it). Same baseruby 4.0.9,
same build options (`--enable-yjit=dev --enable-zjit=dev`).

Measured iterations: master 25,002 `num_send_dynamic` (one iteration 25,003) in both runs (A/A identical), head 26,002
(one 26,003) in both runs; `num_send` 266,042 to 266,060 and `send_singleton_class` 11,000, identical row by row between
master and head. Script: `sequel-stats.sh` in this directory.
