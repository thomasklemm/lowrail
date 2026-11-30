# RDX12 feasibility: included constant vs top-level X (2026-11-30)

Verdict: no PR. The issue (../issues/issue-included-constant.md) goes up instead, once pacing allows.

* main 0e26767 + probe-tests.patch: the repro resolves to `X` (expected `A::M::X`); the control
  (`include Missing::M`, top-level X) resolves to `X`. main-0e26767.txt.
* Retry instead of the tentative Object hit while the chain is partial (retry-only.patch, crude: also covers
  modules): the repro becomes *unresolved*, the control too, and 81 of 1,161 tests fail. `A` in `include A::M` is
  looked up inside C, whose chain is partial until `A::M` resolves, so without the fallback the include deadlocks;
  an include that never resolves (unindexed gem) keeps the chain partial forever, and main has no final pass, so
  every bare constant in such a class would stay unresolved. retry-only-0e26767.txt.
* A correct fix needs a quiescence pass that accepts the fallback only after a pass without progress. That is
  step 3 of #1101's docs/resolution-fixed-point.md, and #1102 (913bfad) adds the `final_pass` machinery in
  `Resolver::resolve` while deliberately keeping references out of it. Building it on main rewrites the same loop
  lines; building it on #1102 does their next step. Both conflict.
* On #1102 913bfad the repro still resolves to `X`, and #1101's order-independence check fails on it: under
  `Perturbation::Full` (seed 4) the reordered run gives `A::M::X`. pr1102-913bfad.txt. A useful test case for step 3.
