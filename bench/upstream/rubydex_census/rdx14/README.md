# RDX14: RBS class and module aliases (2026-12-29)

Main b5f102a2 against fork branch `rbs-class-aliases` at d2c6f8cbdd, Ruby 4.0.9, debug builds, rbs 4.1.3.

* `corpus.rb`, `corpus.tsv` ([every changed line](https://github.com/thomasklemm/lowrail-data/blob/4cb3589963daa1eb05b2b1039273c9a4d2f249f0/bench/upstream/rubydex_census/rdx14/corpus-d2c6f8cb.txt.xz), RBS files left out): the 20 census apps without gems, with RBS core and stdlib. References at 486 places in 15
  apps now resolve: 199 `YAML`, 176 `Queue`, 94 `Mutex`, 9 `SizedQueue`, 8 `ConditionVariable`. No reference that
  resolved before changes, and diagnostics stay the same. Dead-code candidates change only for the RBS names
  themselves: an unused alias is now one, and its target no longer is.
* `probe.rs`, `probe.diff`: 13 inputs, each also after deleting one of its files (append the test to
  `resolution_tests.rs`). No panic. Aliases to missing targets and alias cycles are included.
* `repro.rb`: the example in the PR body, nil on main and 1 on the head.

## Reopening an alias depends on the file order

`order.rb`: with `class Mutex; def x; end; end` in Ruby code, `x` lands on `Thread::Mutex`, as in CRuby, when the RBS
file sorts before the Ruby file, and on a separate `Mutex` class when it sorts after. Main always gives the separate
class for RBS aliases, but has the same order dependence for Ruby aliases (`Mutex = Thread::Mutex`), upstream #811.
`probe.rs` only covers RBS files that sort last. A line search finds no census app that reopens one of the five names
at the top of a `class` or `module` line.

## References in RBS files cover too much

The new target reference spans `A::B` in `class D = A::B`, and the one for `A` includes a colon. Main does the same for
RBS superclasses (`class C < A::B`). Astra's review found that a Ruby LSP rename then writes broken RBS; under review.
