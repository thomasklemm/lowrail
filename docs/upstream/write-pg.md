# Mastodon and Lago on PostgreSQL, 2026-12-25

**Close the Rails allocation search for now.** The largest removable cost was in Lago's old pg driver.
Updating only pg cut 274 objects per HTTP request and 216 per event job in the interpreter. Mastodon shifts
work into preloading, but no small shared change cleared both the impact and exactness gates. No Rails diff,
queue item or time claim. Reopen if Rails changes how it represents projections or preloader trees.

## What moved up since rubygems.org

Each HTTP workload gets one vote. Jobs stand alone. The objects column applies to all three modes: these
sites had identical counts across modes and zero A/A spread. Each percentage uses that mode's **whole**
request mix, including application, gems and internal frames. PG rows are part of Active Record, not added
again. The lists show the leading AR lines followed by the rest of each adapter's top five.

| Mastodon, 10 requests | Objects | Interpreter | YJIT | ZJIT |
| --- | ---: | ---: | ---: | ---: |
| PG `database_statements.rb:254` result and values | 406.15 | 1.905% | 1.895% | 1.901% |
| `arel/table.rb:105` attribute | 182.9 | 0.858% | 0.853% | 0.856% |
| `associations.rb:77` association instance | 146.45 | 0.687% | 0.683% | 0.685% |
| `relation/delegation.rb:146` relation | 89.95 | 0.422% | 0.420% | 0.421% |
| `relation.rb:81` initial values | 88.55 | 0.415% | 0.413% | 0.414% |
| `preloader/branch.rb:160` child lists | 78.1 | 0.366% | 0.364% | 0.365% |
| `relation/where_clause.rb:22` subtraction | 77.5 | 0.364% | 0.362% | 0.363% |
| `preloader/association.rb:631` owners per key | 66.1 | 0.310% | 0.308% | 0.309% |
| `preloader/branch.rb:36` future classes | 65.6 | 0.308% | 0.306% | 0.307% |
| PG `database_statements.rb:226` fields | 19.55 | 0.092% | 0.091% | 0.091% |
| PG `database_statements.rb:229` types | 19.55 | 0.092% | 0.091% | 0.091% |
| PG `postgresql_adapter.rb:1313` statement key | 12.45 | 0.058% | 0.058% | 0.058% |
| PG `oid/array.rb:28` integer array decode | 5.6 | 0.026% | 0.026% | 0.026% |
| All objects (absolute A/A spread) | | 21,320.87 (0) | 21,432.22 (0) | 21,370.12 (0) |

| Lago, 9 requests | Objects | Interpreter | YJIT | ZJIT |
| --- | ---: | ---: | ---: | ---: |
| `arel/table.rb:105` attribute | 420.89 | 6.716% | 6.607% | 6.739% |
| PG `database_statements.rb:226` fields | 288.67 | 4.606% | 4.532% | 4.622% |
| PG `database_statements.rb:254` result and values | 180.67 | 2.883% | 2.836% | 2.893% |
| `relation/where_clause.rb:22` subtraction | 102.89 | 1.642% | 1.615% | 1.647% |
| `relation.rb:102` copied values | 98.11 | 1.565% | 1.540% | 1.571% |
| `relation/delegation.rb:146` relation | 85.44 | 1.363% | 1.341% | 1.368% |
| `relation.rb:81` initial values | 78.67 | 1.255% | 1.235% | 1.260% |
| PG `database_statements.rb:229` types | 16.56 | 0.264% | 0.260% | 0.265% |
| PG `postgresql_adapter.rb:1313` statement key | 13.33 | 0.213% | 0.209% | 0.213% |
| PG `database_statements.rb:187` send prepared | 4 | 0.064% | 0.063% | 0.064% |
| All objects (absolute A/A spread) | | 6,267.37 (0.18) | 6,370.29 (0.03) | 6,245.64 (0.48) |

I reranked [rubygems.org](rubygems-pg.md)'s stable interpreter pair with the same ranker. Compare positions
only: different Ruby, Rails and bundles. Ties sort by path. Results (then line 249) rose from second to first
on Mastodon. Association instances rose from 20th to third, and branch lines 160 and 36 from 138th and 139th
to sixth and ninth. Lago kept attributes first, but fields (then line 221) jumped from 40th to second.

## Writes and jobs still pay for query construction

Interpreter objects and share of each operation. The archive's TSVs rank every line for all 24 workloads
in all three modes. The last column repeats the leader if it's already the top adapter line.

| Operation | Leading AR site | Leading PG site |
| --- | --- | --- |
| Mastodon home timeline | Branch :160 118 (6.35%) | Values 47 (2.53%) |
| Public timeline | Values 945 (1.76%) | Values 945 (1.76%) |
| Notifications | Values 1,754 (2.21%) | Values 1,754 (2.21%) |
| Favourite toggle | Values 159.5 (3.29%) | Values 159.5 (3.29%) |
| Post status | Subtraction 190 (2.37%) | Values 171 (2.13%) |
| TriggerWebhookWorker | Values 105 (3.11%) | Values 105 (3.11%) |
| DistributionWorker | Attributes 803 (11.67%) | Values 112 (1.63%) |
| LinkCrawlWorker | Values 10 (5.28%) | Values 10 (5.28%) |
| ActivityPub::DistributionWorker | Attributes 96 (5.27%) | Values 47 (2.58%) |
| Lago customers | Attributes 689 (11.17%) | Fields 272 (4.41%) |
| Current usage | Attributes 858 (7.16%) | Fields 525 (4.38%) |
| Customer upsert | Attributes 486 (6.18%) | Fields 432 (5.49%) |
| Post event | Attributes 108 (4.86%) | Fields 52 (2.34%) |
| Events::PostProcessJob | Attributes 262 (9.98%) | Fields 225 (8.57%) |

## The driver already fixes the field-name cost

Lago locks pg 1.5.9. Its `pg_cstr_to_sym` creates and freezes a new String per ordinary field name.
Mastodon's 1.7.0 and the 1.7.1 control use `rb_enc_interned_str`. In a copy of Lago with **only** the pg
lock entry changed to 1.7.1, line 226 fell from 288.67 to 16.96 objects/request. Totals fell from 6,267.37
to 5,993.08 (4.38%, A/A spread 0.18 each), and the event job from 2,625.13 to 2,408.95 (A/A 0.35 and 0.50).
All ten SQL shapes matched across both pairs. This control covers the interpreter only.

Line 254 includes 199.2 Strings, 111.8 Times, 75.6 Arrays and 19.55 Results per Mastodon request.
Rails clears the native result immediately. Records still need those values. The field list and type vector
describe this result, and a prepared statement key still needs the search path. Reusing by SQL text alone
doesn't account for changed result metadata or schemas. No new case for PGC1, PGK1 or PGQ1.

## Why the remaining lines stop here

* Lago's [ApplicationRecord](https://github.com/getlago/lago-api/blob/b0007bfe75ec5718ac86479c7c3b4fd61e05599e/app/models/application_record.rb#L13)
  sets `self.ignored_columns = [:__fake_column__]` to avoid stale prepared plans during migrations. Mastodon's
  [Account](https://github.com/mastodon/mastodon/blob/5ccbf0e488801f9b7ee5fbe9d915f861081fa3ca/app/models/account.rb#L66)
  sets `self.ignored_columns += %w(private_key)`. `build_select` therefore projects explicit columns rather
  than `*`. In a separate interpreter [probe](../../bench/upstream/write-pg/projections.rb), that loop made
  646 of 689 `Table#[]` calls on customers and 714 of 803 in DistributionWorker. Changing one projected
  attribute leaves both a sibling query and a new query alone. No Rails code writes to these Structs, but
  callers reach them through `Relation#arel`, so a cache would share them and freezing them breaks the write.
  A projection cache would also need to track the relation's table, aliases and schema context, and the
  evidence here is allocations only.
* Mastodon's association instances carry owner, target and loaded state. Owners sharing a key must all
  receive the loaded records, so `owners_by_key` needs buckets. `records[owner] || []` at :568 is a real
  temporary: even eliminating all of it would touch just 44.4 objects/request (0.208%, interpreter), none
  on either write. A shared empty fallback doesn't address the association objects or the owner lists.
* `Branch#build_children` uses `Array(association)` to turn a Hash into pairs and a Symbol into one entry.
  Switching to `Array.wrap` loses the pairs. Replacing nested `flat_map` with `each` and a shared accumulator
  bypasses `flat_map` on caller-supplied Array subclasses. The probe found one preload on the home timeline,
  with no records. That's where the branch share peaks. Skipping tree construction for empty records
  would skip validation and `to_sym` calls, and `records` can change between initialization and `call`.
  Rails already reuses the immediate class list in `future_classes` (`8e4dc8f59`). Removing the inner `uniq`
  can send duplicates into recursive concatenation and changes when classes are hashed. That one line,
  including the `flat_map` output still needed, accounts for 0.308% of the mix. Leave PR59564 closed.
* The [previous boundaries](rubygems-pg.md#why-the-shortcuts-stop-here) still apply to clause subtraction,
  relation copies, nested order validation and SQL literals. More `or` calls don't make predicate arrays
  safe to share. No new reason to reopen PB1, ACP1 or AIP1.

Checked the queue, Rails contribution rules, open PRs, closed issues and PRs, recent Branch commits and
`script/ownership`'s `Ownership.search` for `cast_result`, `sql_key`, `build_from_database`,
`instantiate_instance_of`, `WhereClause`, `build_children`, `immediate_future_classes`, `future_classes`,
`target_classes`, `owners_by_key` and `associate_records_to_owner`. The open scoped-through and collation
changes concern grouping and matching. No upstream actions.

## Replay on disposable services

Source-built [Ruby 4.1.0](ruby-4.1-switch.md#release-410-baseline-2026-12-25) `149c31e378`, both JITs,
Rails main `24b33779f469e9271d594c8460f24876a6f910c1`, PostgreSQL 17.12 with pg_partman, Redis, corepack.
Use the [census setup](census.md#services-and-apps) and a local Rails clone at that SHA. Set `rb` to the Ruby
prefix, `rails` to the clone and `out` to a fresh absolute directory. Run from Lowrail with that Ruby on PATH.
The [test-only removal](../../bench/upstream/write-pg/mastodon.patch) stacks on the existing Ruby overlay,
so Mastodon's separate RSpec setup keeps Flatware. Bundler refreshes the variant lock. No other app edits.

```bash
mkdir -p "$out/overlays"
cp fixtures/corpus/frontier-master/lago.patch "$out/overlays/"
cat fixtures/corpus/frontier-master/mastodon.patch bench/upstream/write-pg/mastodon.patch > "$out/overlays/mastodon.patch"
for app in lago mastodon; do (
  set -e
  if [ "$app" = mastodon ]; then export BUNDLE_PATH="$out/masto-bundle"; fi
  script/census setup --apps "$app" --rails "$rails@HEAD" --ruby "$rb" --ruby-overlays "$out/overlays"
  args=(--apps "$app" --ruby "$rb" --aa --out "$out/$app")
  script/census run "${args[@]}" --label base --modes interp,yjit,zjit
  CENSUS_WARMUP=200 script/census run "${args[@]}" --label stats --modes zjit \
    --stats='--zjit-exec-mem-size=512 --zjit-mem-size=1024'
  ruby bench/upstream/rubygems-pg/rank.rb "$out/$app"/base{,2}/"$app"-interpreter.json \
    "$out/$app"/base{,2}/"$app"-yjit.json "$out/$app"/base{,2}/"$app"-zjit.json > "$out/$app/rank.tsv"
  ruby -e 'load "script/census"; app,b=ARGV; b=Census.ruby_bin(b); r=Census.state("census",app)["base"]
    exec Census.env_for(app,b,r,Census.variant("census",app,r,b)).merge("CENSUS_MODE"=>"interpreter"),
      "bundle", "exec", "ruby", File.expand_path("bench/upstream/write-pg/projections.rb"),app,chdir:Census.app_dir("census",app)' "$app" "$rb" > "$out/$app/projections.tsv"
); done
```

For the extra control, copy `.corpus/census-lago` to `.corpus/censusdriver-lago` and run
`BUNDLE_GEMFILE=Gemfile.census-24b33779f469-ruby-149c31e378 bundle lock --update pg --conservative` inside
the copy. Verify the sole lock change is 1.5.9 to 1.7.1. Run `script/census run --corpus censusdriver --ruby "$rb" --apps lago --out "$out/lago" --aa --label pg171 --modes interp` separately on the same database.
Rank it with `ruby bench/upstream/rubygems-pg/rank.rb "$out"/lago/pg171{,2}/lago-interpreter.json > "$out/lago/pg171.tsv"`.

After 50 warmups, take the median of three GC-on windows of 20 operations per process, then average the
two processes. Divide line counts from a separate ten-operation GC-off trace by that total. The ranker sums
classes at each AR line; JIT attribution can move objects into internal frames. All A/A SQL digests matched.
The probe reports calls on the second execution, not allocation counts. Neither app reported an out-of-memory
compilation error in either stats run (zero counters omitted).

[Raw runs and rankings](https://github.com/thomasklemm/lowrail-data/blob/e2e6ee3bc588f68f96d5d1bb35788eb1f3368aad/bench/upstream/write-pg/20261225-24b33779f469.tar.xz)
omit process logs and replace local paths with `LOWRAIL` and `RUBY_PREFIX`.

Opus 5.5 approved `b27fc71a33c15b1d31c27d0693b00e0087dcc23f`, independently reproducing the three ranking
files from the published runs. Applied the review's projection, ledger and replay edits. No Rails patch.
