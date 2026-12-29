# RDX14: RBS class and module aliases (2026-12-29)

Main b5f102a2 against fork branch `rbs-class-aliases` at d2c6f8cbdd, Ruby 4.0.9, debug builds, rbs 4.1.3.

* `corpus.rb`, `corpus.tsv` ([every changed line](https://github.com/thomasklemm/lowrail-data/blob/4cb3589963daa1eb05b2b1039273c9a4d2f249f0/bench/upstream/rubydex_census/rdx14/corpus-d2c6f8cb.txt.xz), RBS files left out): the 20 census apps without gems, with RBS core and stdlib. References at 486 places in 15
  apps now resolve: 199 `YAML`, 176 `Queue`, 94 `Mutex`, 9 `SizedQueue`, 8 `ConditionVariable`. No reference that
  resolved before changes, and diagnostics stay the same. Dead-code candidates change only for the RBS names
  themselves: an unused alias is now one, and its target no longer is.
* `probe.rs`, `probe.diff`: 13 inputs, each also after deleting one of its files (append the test to
  `resolution_tests.rs`). No panic. Aliases to missing targets and alias cycles are included.
* `repro.rb`: the example in the PR body, nil on main and 1 on the head.

Not changed: Ruby code that reopens an alias (`class Mutex; def x; end; end`) still gets its own `Mutex` class apart
from `Thread::Mutex`, as on main. That is upstream #811.
