# RDX14: RBS class and module aliases (2026-12-29)

Main b5f102a2 against fork branch `rbs-class-aliases` at 4cd12af598, Ruby 4.0.9, debug builds, rbs 4.1.3.

* `corpus.rb`, `corpus.tsv` ([every changed line](https://github.com/thomasklemm/lowrail-data/blob/4cb3589963daa1eb05b2b1039273c9a4d2f249f0/bench/upstream/rubydex_census/rdx14/corpus-d2c6f8cb.txt.xz), RBS files left out): the 20 census apps without gems, with RBS core and stdlib. References at 486 places in 15
  apps now resolve: 199 `YAML`, 176 `Queue`, 94 `Mutex`, 9 `SizedQueue`, 8 `ConditionVariable`. No reference that
  resolved before changes, and diagnostics stay the same. Dead-code candidates change only for the RBS names
  themselves: an unused alias is now one, and its target no longer is.
* `probe.rs`, `probe.diff`: 13 inputs, each also after deleting one of its files (append the test to
  `resolution_tests.rs`). No panic. Aliases to missing targets and alias cycles are included.
* `repro.rb`: the example in the PR body, nil on main and 1 on the head.

## What the review changed

The first version, d2c6f8cbdd, had two faults that the census could not show, because no census app defines or reopens
one of the five names. `probe.rs` missed the first because its Ruby file always sorted first.

* **A Ruby definition must win.** With RBS files sorting before the app, `Mutex = Custom` in the app still resolved to
  `Thread::Mutex`, and `class Mutex; def x; end; end` put `x` on `Thread::Mutex`. Main gives `Custom` and a separate
  `Mutex` class. RBS aliases now resolve after Ruby definitions of the same depth, in either file order (`order.rb`).
  A reopened `Mutex` therefore stays apart from `Thread::Mutex`, as on main; CRuby would add `x` to `Thread::Mutex`.
* **Ranges cover one name.** A Ruby LSP rename of `Thread` wrote `class Mutex = ThreadNewMutex` (`lsp.rb`, run by the
  reviewer with Ruby LSP 0.27.0.beta5).

`incremental.rb` edits, deletes and restores each file and compares with a fresh graph: all 14 RBS steps agree.
Two steps with the alias in Ruby code (`a.rb`) and one with `z.rb` still differ. `transitions.rs` is the reviewer's
matrix of 640 steps: 40 differences remain, down from 189. The reviewer found the original 189 with equivalent Ruby
aliases on main too, so they are not caused by this change.

The probe diff is from the first version. The census gives the same output for both versions.
