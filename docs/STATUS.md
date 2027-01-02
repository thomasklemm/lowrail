# Status · 2027-01-02

Lowrail runs real open-source Rails apps on Rails main, finds avoidable work and wrong results, and sends small, exact
fixes to Rails, Ruby and gems. Rules and decisions are in [DECISIONS.md](DECISIONS.md),
the coordinator's recurring jobs in [coordinator.md](coordinator.md).

## Where things stand

| Area | State |
| --- | --- |
| Pull requests | Since 2026-10-19: 327 opened, 193 merged, 69 open, 65 closed. rails/rails has 124 merged and 15 open. [Open PRs](upstream/inventory.md), [ledger](upstream/contributions.md) |
| Rails 8.2 against 8.1 | [Seven passes over the merges on main](upstream/rails-82-merge-hunt-2026-12-30.md) and [the apps' own suites](upstream/app-suites-2026-12-29.md) found the regressions we are fixing now. [Boot check of 2026-12-28](upstream/rails-main-boot-2026-12-28.md): no new break. |
| Our fixes together | [Two rounds, 2026-12-31](upstream/our-fixes-2026-12-30.md): our open and reviewed Rails fixes break nothing in the apps tested. |
| Ruby | Evidence runs on Ruby 4.1.0. Apps that don't install on it stay on 4.0.10 ([list](upstream/census.md#ruby-pin-410-and-the-apps-that-stay-on-4010)). ZJIT is also measured on Ruby master. [Twelve large apps on 4.1.0](upstream/ruby-4.1-heavy-apps.md): all but Chatwoot run with updated or patched gems. |
| Our Ruby PRs | Nine open. All were [checked again on master](../bench/upstream/ruby-open-prs-2027-01-01/) on 2027-01-01, and none needs a change. |
| Gems on Rails main | [Round 3](upstream/ecosystem-round-3.md) ran the suites of 199 gem repositories. Fixes for activerecord-typedstore, draper and active_hash are open. |
| Rubydex | Eleven PRs open, without comments; hosted CI needs a maintainer's approval. The [plan](upstream/rubydex-plan.md) says what to rebase after each merge and what comes next. The coordinator has looked after them since 2027-01-02. |
| Flaky Rails tests | [Survey to 2027-01-01](upstream/rails-ci-flakiness.md): four of our fixes merged, one is open (FTK1). |
| Cost of Rails 8.2 | [Main against 8.1.4.1, 2027-01-01](upstream/rails-82-vs-81-cost.md): 67 of 75 requests and jobs in eight apps take fewer instructions (interpreter). The seven that rose over 1% are all on rubygems.org; RIN1, open, fixes the cause of six. |
| Latest census | [Census 16](upstream/rails-main-census-2026-12-29.md): over 123 operations, the median request takes 0.57% fewer instructions than on Rails main a week earlier. Four operations rose by more than 1%. |
| Combined effect | [Round 5, 2027-01-01](upstream/combined-effect.md#round-5-our-performance-prs-on-rails-main-2027-01-01): on Rails main and Ruby 4.1.0, an equal-weight benchmark of twelve seeded apps allocates 6.0% fewer objects and runs 4.0% fewer instructions in the interpreter, and takes about 3% less time under YJIT, than with our performance PRs reverted. |
| lowrail-profile | [0.1.2](../gem/README-profile.md) is on RubyGems since 2026-11-27. |
| Lowering engine | Archived on 2026-12-21; its documents left main on 2027-01-01 ([prototype.md](prototype.md)). |

## Running now

* **Rails slots.** GitHub allows us 15 open Rails PRs, and all are taken. Nineteen reviewed fixes wait; the next one opens
  whenever one merges. Order: SLD1, SNV1, AJK2, DCA1, IRT1, MNY1, FP3, DEM1, SHR1, TEL1, FP1, SXE1,
  DEP1, TGZ1, FP4, FP6, GBD1, ATT1, ECL1.
  [FP5](../bench/upstream/pr-queue/items/FP5.md) stays held: copying response options can put flash values in the URL.
  [RDS1](../bench/upstream/pr-queue/items/RDS1.md) fixes only the destination status and remains local.
* **Ruby and ZJIT work is paused** until the ZJIT team has merged our open PRs ([rule](DECISIONS.md)). That stops ZSC1, ZJIT and
  per-request singleton classes ([record](upstream/zjit-singleton-class.md)), and the weekly Ruby differential.
* **YJIT round: finished.** No large lever is left in Rails besides RIN1, which is open. The one prototype, TAD1, is held ([report](upstream/yjit-rails-round.md)).

Work that waits, with the reason, is in the [queue](../bench/upstream/pr-queue/README.md) as `held` items and in the
ledger under [Held](upstream/contributions.md#held). Leads to take up next are ranked in the
[lead round of 2026-12-30](upstream/lead-round-2026-12-30.md).
