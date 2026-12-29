# RDX14: RBS class and module aliases (2026-12-29)

Main b5f102a2 against fork branch `rbs-class-aliases-slim` at 0a4f07ad6b, Ruby 4.0.9, debug builds, rbs 4.1.3.

* `corpus.rb`, `corpus.tsv` ([every changed line](https://github.com/thomasklemm/lowrail-data/blob/4cb3589963daa1eb05b2b1039273c9a4d2f249f0/bench/upstream/rubydex_census/rdx14/corpus-d2c6f8cb.txt.xz), RBS files left out): the 20 census apps without gems, with RBS core and stdlib. References at 486 places in 15
  apps now resolve: 199 `YAML`, 176 `Queue`, 94 `Mutex`, 9 `SizedQueue`, 8 `ConditionVariable`. No reference that
  resolved before changes, and diagnostics stay the same. Dead-code candidates change only for the RBS names
  themselves: an unused alias is now one, and its target no longer is.
  The published lines are from d2c6f8cbdd; 0a4f07ad6b gives the same output in all 20 apps, RBS files left out.
* `probe.rs`, `probe.diff`: 13 inputs, each also after deleting one of its files (append the test to
  `resolution_tests.rs`), run on the first version. No panic. Aliases to missing targets and alias cycles are included.
* `repro.rb`: the example in the PR body, nil on main and 1 on the head.

## Two versions

No census app defines or reopens one of the five names, so the census could not show what happens then. The reviews
did.

**Large version, dropped** (branch `rbs-class-aliases`, d2c6f8cbdd to 8357966666). Every Ruby definition won over an RBS
alias, with about 85 lines in `graph.rs`. Astra approved it after four rounds. Neon then found wrong results outside the
overridden name: `class C; extend M; end; class D; extend RealM; end` with `module M = RealM` in RBS lost the singleton
class of the unrelated `D` when the app overrode `M` (`precedence.rb`, case 1a). `chain.rb`, `override.rb`,
`visibility.rb`, `fanout.rs`, `incremental.rb` and `transitions.rs` belong to these rounds.

**Slim version** (branch `rbs-class-aliases-slim`, 0a4f07ad6b). `graph.rs` is as on main. RBS aliases only sort after
Ruby definitions of the same depth.

## What the slim version gets wrong

`limits.rb` and `precedence.rb`, with `class Lock = Base` in RBS and `class Child < Lock` in Ruby:

| Ruby code | main | slim | main, `Lock = Base` in Ruby instead (a.rb / z.rb) |
|---|---|---|---|
| none | `Lock` unresolved | `Base` | `Base` / `Base` |
| `class Lock` | `Lock` | `Lock` | `Base` / `Lock` |
| `Lock = Custom` | `Custom` | `Custom` | `Base` / `Custom` |
| `Middle = Custom; Lock = Middle` | `Custom` | `Base` | `Base` / `Base` |
| `class Lock` added after `resolve` | `Lock` | `Base` | `Base` / `Base` |
| `class Lock` deleted again | unresolved | `Lock`, stale | `Base` / `Lock`, stale |

Main gets the chain and the late `class Lock` right only because it ignores the RBS alias. `class Object::Lock` behaves like the
chain. With `Lock = Custom`, `Lock::VALUE` can still resolve to `Base::VALUE`. In the reviewer's matrix of 640 edit
steps, 212 differ from a fresh graph, against 189 on main with the same alias in Ruby.

How often it matters: `names.rb` finds no top-level definition of the five names in the census corpus and four in
101,632 gem files, all `YAML` (delayed_job and the yaml gem).

## Ranges

A Ruby LSP rename of `Thread` to `New` wrote `class Mutex = ThreadNewMutex` in the first version (`lsp.rb`, run by the
reviewer with Ruby LSP 0.27.0.beta5). Renames of `Mutex` and `YAML` skipped the RBS file until the alias had a
`name_location`. All six rename and definition checks pass on the head. The comment on `Definition#name_location` in
`ext/rubydex/definition.c` still says other definition types return nil; Neon's note, not changed.
