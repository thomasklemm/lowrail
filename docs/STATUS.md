# Status · 2027-01-01

Lowrail runs real open-source Rails apps on Rails main, finds avoidable work and wrong results, and sends small, exact
fixes to Rails, Ruby and gems. Rules and decisions are in [DECISIONS.md](DECISIONS.md).

## Where things stand

| Area | State |
| --- | --- |
| Pull requests | Since 2026-10-19: 325 opened, 192 merged, 68 open, 65 closed. rails/rails has 123 merged and 15 open. [Open PRs](upstream/inventory.md), [ledger](upstream/contributions.md) |
| Rails 8.2 against 8.1 | [Five passes over the merges on main](upstream/rails-82-merge-hunt-2026-12-30.md) and [the apps' own suites](upstream/app-suites-2026-12-29.md) found the regressions we are fixing now. [Boot check of 2026-12-28](upstream/rails-main-boot-2026-12-28.md): no new break. |
| Our fixes together | [Two rounds, 2026-12-31](upstream/our-fixes-2026-12-30.md): our open and reviewed Rails fixes break nothing in the apps tested. |
| Ruby | Evidence runs on Ruby 4.1.0. Apps that don't install on it stay on 4.0.10 ([list](upstream/census.md#ruby-pin-410-and-the-apps-that-stay-on-4010)). ZJIT is also measured on Ruby master. [Twelve large apps on 4.1.0](upstream/ruby-4.1-heavy-apps.md): all but Chatwoot run with updated or patched gems. |
| Our Ruby PRs | Nine open. All were [checked again on master](../bench/upstream/ruby-open-prs-2027-01-01/) on 2027-01-01, and none needs a change. |
| Gems on Rails main | [Round 3](upstream/ecosystem-round-3.md) ran the suites of 199 gem repositories. Fixes for activerecord-typedstore, draper and active_hash are open. |
| Flaky Rails tests | [Survey to 2027-01-01](upstream/rails-ci-flakiness.md): four of our fixes merged, one is open (FTK1). |
| Latest census | [Census 16](upstream/rails-main-census-2026-12-29.md): over 123 operations, the median request takes 0.57% fewer instructions than on Rails main a week earlier. Four operations rose by more than 1%. |
| Combined effect | [Round 4, 2026-11-27](upstream/combined-effect.md#round-4-every-merged-pr-on-rails-main-2026-11-27): 78 of our merged Rails PRs together save 6.60% of objects over 105 workloads. Later merges are not measured. |
| lowrail-profile | [0.1.2](../gem/README-profile.md) is on RubyGems since 2026-11-27. |
| Lowering engine | Archived on 2026-12-21; its documents left main on 2027-01-01 ([prototype.md](prototype.md)). |

## Running now

* **Rails slots.** GitHub allows us 15 open Rails PRs, and all are taken. Sixteen reviewed fixes wait; the next one opens
  whenever one merges. Order: SNV1, DCA1, AJK2, IRT1, MNY1, RIN1 (after [rails/rails#61246](https://github.com/rails/rails/pull/61246)), FP3, FP5, DEM1, TEL1, FP1, SXE1,
  DEP1, TGZ1, FP4, FP6.
* **Rails 8.2 against 8.1, by cost.** Which requests take more instructions or objects on main than on 8.1.
* **i18n.** Which ideas from [slim-i18n](https://github.com/sampokuokkanen/slim-i18n) could go into i18n itself.
* **ruby/ruby#19912.** Its benchmarks are measured again on current master.

Work that waits, with the reason, is in the [queue](../bench/upstream/pr-queue/README.md) as `held` items and in the
ledger under [Held](upstream/contributions.md#held). Leads to take up next are ranked in the
[lead round of 2026-12-30](upstream/lead-round-2026-12-30.md).
