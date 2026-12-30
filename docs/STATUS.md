# Status · 2026-12-30

Lowrail runs real open-source Rails apps on Rails main, finds avoidable work and wrong results, and sends small, exact
fixes to Rails, Ruby and gems. Rules and decisions are in [DECISIONS.md](DECISIONS.md).

## Where things stand

| Area | State |
| --- | --- |
| Pull requests | Since 2026-10-19: 315 opened, 184 merged, 66 open, 65 closed. rails/rails has 116 merged and 15 open. Fourteen Rails fixes merged on 2026-12-30. [Open PRs](upstream/inventory.md), [ledger](upstream/contributions.md) |
| Ruby | Evidence runs on Ruby 4.1.0, released on 2026-12-25. Apps that don't install on it stay on 4.0.10 ([list](upstream/census.md#ruby-pin-410-and-the-apps-that-stay-on-4010)). ZJIT is also measured on Ruby master. |
| Latest census | [Census 16](upstream/rails-main-census-2026-12-29.md): over 123 operations, the median request takes 0.57% fewer instructions than on Rails main a week earlier. Four operations rose by more than 1%. |
| Apps on Rails main | [Boot check of 2026-12-28](upstream/rails-main-boot-2026-12-28.md): no new break. [App suites of 2026-12-29](upstream/app-suites-2026-12-29.md): four new Rails regressions. The fixes for three of them, and for a related one found in review, merged on 2026-12-30. A Rails maintainer has an open PR for the fourth. [Merges checked against 8.1, 2026-12-30](upstream/rails-82-merge-hunt-2026-12-30.md): three more regressions, one that deletes rows; the fixes for HCC1 and TSD1 are merged. A second pass over connections, schema and writes found no lost data and two more regressions on PostgreSQL generated columns; GRO1's fix is merged, TGC1's is open. A third pass over the other frameworks found eleven more regressions and a fault in a new option. Ten of those fixes are open, among them TRX1, which stops rich text forms from losing edits. RIN1 and GBD1 wait. |
| Apps on Ruby 4.1.0 | [Twelve large apps](upstream/ruby-4.1-heavy-apps.md): no lockfile installs unchanged. With updated gems, all but Chatwoot run, and four of their suites show differences from 4.0.10. |
| Combined effect | [Round 4, 2026-11-27](upstream/combined-effect.md#round-4-every-merged-pr-on-rails-main-2026-11-27): 78 of our merged Rails PRs together save 6.60% of objects over 105 workloads. Later merges are not measured. |
| lowrail-profile | [0.1.2](../gem/README-profile.md) is on RubyGems since 2026-11-27. |
| Lowering engine | Archived on 2026-12-21 ([prototype.md](prototype.md)). |

## Running now

* **Regressions in recent Rails merges.** We look for behavior that changed by accident on Rails main before 8.2 is
  released.
* **App suites on Rails main.** Lago and OpenProject are left in this round.
* **Rubydex.** Eleven PRs are open and wait for a first review ([plan](upstream/rubydex-plan.md)).
* **Flaky Rails tests.** A new survey of which Rails tests fail at random in CI, and why
  ([earlier survey](upstream/rails-ci-flakiness.md)).
* **Performance.** The round on code that defeats the JITs is done ([record](upstream/runtime-classes.md)). The
  Loofah patch was rejected in review. Its replacement in rails-html-sanitizer is built and held, because hardly any
  app page gets faster. One for active_model_serializers is held.
* **Leads.** Every recorded lead and held item is being checked again, to close the dead ones and rank the rest.

Work that waits, with the reason, is in the [queue](../bench/upstream/pr-queue/README.md) as `held` items and in the
ledger under [Held](upstream/contributions.md#held).
