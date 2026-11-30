# The RDX6 and #1117 cases on vinistock's order check (2026-11-30)

Heads: #1101 c1a62e9c78 (order-independence check), #1102 913bfadd29 (stacked on it). `fixtures.patch` adds both cases
as tests to `resolution_tests.rs`; `rdx6.patch` is RDX6 d260b249b0. Logs are the panics and diffs of
`cargo test -p rubydex`.

* #1101 without RDX6 (`stack-pr1101-nofix.txt`): the RDX6 case misses `A::B::X`'s reference in the default order and
  finds it under `Perturbation::Kinds` seed 0, an order dependence the check has not recorded.
* #1101 with RDX6 (`stack-pr1101.txt`): the default order finds it, but `Kinds` seed 5 loses it again.
* #1102 with RDX6 (`stack-pr1102.txt`): the default order misses it again (seed 0 finds it).
* The #1117 case on #1101 (`pr1101-1117-case.txt`): `Top::X::Z` is unresolved in the default order and resolves
  under `Kinds` seed 0.

So RDX6 moves the order dependence instead of removing it, and both cases belong to the fixed-point work.
