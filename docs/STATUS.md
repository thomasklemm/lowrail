# Status · 2026-12-31

Lowrail runs real open-source Rails apps on Rails main, finds avoidable work and wrong results, and sends small, exact
fixes to Rails, Ruby and gems. Rules and decisions are in [DECISIONS.md](DECISIONS.md).

## Where things stand

| Area | State |
| --- | --- |
| Pull requests | Since 2026-10-19: 324 opened, 191 merged, 68 open, 65 closed. rails/rails has 122 merged and 15 open. Eighteen Rails fixes merged on 2026-12-30. [Open PRs](upstream/inventory.md), [ledger](upstream/contributions.md) |
| Ruby | Evidence runs on Ruby 4.1.0, released on 2026-12-25. Apps that don't install on it stay on 4.0.10 ([list](upstream/census.md#ruby-pin-410-and-the-apps-that-stay-on-4010)). ZJIT is also measured on Ruby master. |
| Latest census | [Census 16](upstream/rails-main-census-2026-12-29.md): over 123 operations, the median request takes 0.57% fewer instructions than on Rails main a week earlier. Four operations rose by more than 1%. |
| Apps on Rails main | [Boot check of 2026-12-28](upstream/rails-main-boot-2026-12-28.md): no new break. [App suites of 2026-12-29](upstream/app-suites-2026-12-29.md): four new Rails regressions. The fixes for three of them, and for a related one found in review, merged on 2026-12-30. A Rails maintainer has an open PR for the fourth. [Merges checked against 8.1, 2026-12-30](upstream/rails-82-merge-hunt-2026-12-30.md): three more regressions, one that deletes rows; the fixes for HCC1 and TSD1 are merged. A second pass over connections, schema and writes found no lost data and two more regressions on PostgreSQL generated columns; the fixes for GRO1 and TGC1 are merged. A third pass over the other frameworks found eleven more regressions and a fault in a new option. Ten of those fixes are open, among them TRX1, which stops rich text forms from losing edits. RIN1 and GBD1 wait. A fourth pass over the 32 merges of 2026-12-30 and 31 found nothing that needs a fix. A [fifth pass](upstream/rails-82-merge-hunt-2026-12-30.md#fifth-pass-the-merges-up-to-2027-01-01) over the next 40 merges found four breaks in `through` and `disable_joins` associations, in code that is changing upstream; they have no fix yet. |
| Apps on Ruby 4.1.0 | [Twelve large apps](upstream/ruby-4.1-heavy-apps.md): no lockfile installs unchanged. With updated gems, all but Chatwoot run, and four of their suites show differences from 4.0.10. |
| Our fixes together | [Two rounds, 2026-12-31](upstream/our-fixes-2026-12-30.md): our open and reviewed Rails fixes break nothing in the apps tested. No app test reaches the changed answers of DJO1, DJO2, MNY1 and TGZ1. |
| Combined effect | [Round 4, 2026-11-27](upstream/combined-effect.md#round-4-every-merged-pr-on-rails-main-2026-11-27): 78 of our merged Rails PRs together save 6.60% of objects over 105 workloads. Later merges are not measured. |
| lowrail-profile | [0.1.2](../gem/README-profile.md) is on RubyGems since 2026-11-27. |
| Lowering engine | Archived on 2026-12-21 ([prototype.md](prototype.md)). |

## Running now

* **Gems on Rails main.** [Round 3](upstream/ecosystem-round-3.md) ran the suites of 199 gem repositories. Fixes for
  activerecord-typedstore, draper and active_hash are open; AJK2 and INF1 wait for a Rails slot.
* **More regressions in Rails main.** A fourth pass over the newest merges, and two recorded bugs: `dup` after a column
  reset, and `increment!` with `touch:` on a readonly `updated_at` ([record](../bench/upstream/siblings_1230/README.md)).
* **Rails slots.** GitHub allows 15 open Rails PRs. The next reviewed fix opens whenever one merges.
* **Rubydex.** Eleven PRs are open and wait for a first review ([plan](upstream/rubydex-plan.md)).

Work that waits, with the reason, is in the [queue](../bench/upstream/pr-queue/README.md) as `held` items and in the
ledger under [Held](upstream/contributions.md#held).
