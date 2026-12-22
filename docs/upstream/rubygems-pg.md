# rubygems.org on Rails main, 2026-12-22

**No new Rails candidate.** The two largest lines build mutable Arel attributes and materialize PostgreSQL
results. The tempting shortcut in clause subtraction can change a public `where(...).or(...)` query. No patch
reached the second-app gate, so there is no Mastodon or Lago comparison, queue item or savings claim.

## Four lines account for over 3% of request allocations

Each of ten HTTP workloads gets equal weight. Objects per request come from traced sites summed across
classes. Percentages divide by the entire request mix's object count, including application and gem code.
Each cell gives objects and share. The first five lines had zero A/A spread in objects in each mode.

**Attribution depends on the runtime.** On the same master pin, the interpreter charges 12.5 objects per
request to `query_methods.rb:1202`. Under YJIT and ZJIT that line disappears: Ruby's `Array#map` implementation
charges arrays to `<internal:array>:289` (57.3 objects per request across all callers). The ranker excludes
internal frames from the line list but includes their objects in the denominator. A missing line need not mean
a saving. Master interpreter and YJIT both attribute 16.6 objects to `predicate_builder.rb:146`, just like
ZJIT. The figure is not a ZJIT-specific effect.

| Active Record line under `lib/` | 4.0.10 interpreter | 4.0.10 YJIT | master ZJIT |
| --- | ---: | ---: | ---: |
| `arel/table.rb:105` attribute | 93 (1.219%) | 93 (1.205%) | 93 (1.232%) |
| `postgresql/database_statements.rb:249` result | 67 (0.878%) | 67 (0.868%) | 67 (0.887%) |
| `relation.rb:102` copy values | 49.6 (0.650%) | 49.6 (0.643%) | 49.6 (0.657%) |
| `relation/where_clause.rb:22` subtraction | 46.2 (0.606%) | 46.2 (0.599%) | 46.2 (0.612%) |
| `relation/delegation.rb:146` relation creation | 35.8 (0.469%) | 35.8 (0.464%) | 35.8 (0.474%) |
| `relation/predicate_builder.rb:146` expand hash | 33.5 (0.439%) | 33.5 (0.434%) | 16.6 (0.220%) |
| `relation.rb:81` initial values | 30.5 (0.400%) | 30.5 (0.395%) | 30.5 (0.404%) |
| Total, all code (A/A absolute spread) | 7,629.85 (0.07) | 7,718.26 (0.92) | 7,551.84 (0.075) |

The adapter ranking below uses the same denominator. The first row is already in the table above.

| PostgreSQL adapter line | Interpreter | YJIT | ZJIT |
| --- | ---: | ---: | ---: |
| `database_statements.rb:249` | 67 (0.878%) | 67 (0.868%) | 67 (0.887%) |
| `postgresql_adapter.rb:1329` | 9 (0.118%) | 9 (0.117%) | 9 (0.119%) |
| `database_statements.rb:221` | 8.8 (0.115%) | 8.8 (0.114%) | 8.8 (0.117%) |
| `database_statements.rb:224` | 8.5 (0.111%) | 8.5 (0.110%) | 8.5 (0.113%) |
| `postgresql_adapter.rb:1283` | 6.3 (0.083%) | 6.3 (0.082%) | 6.3 (0.083%) |

## The largest shares occur on smaller requests

Interpreter, both runs. Jobs stand alone. The right column is the leading adapter site for every workload.
The [ranker](../../bench/upstream/rubygems-pg/rank.rb) prints every line for every workload and mode.

| Operation | SQL events/op | Leading AR line, objects (% of operation) | PG result, objects (%) |
| --- | ---: | --- | ---: |
| Home | 1 | `relation.rb:102` 3 (0.05%, tied) | 2 (0.03%) |
| Gems starting with R | 5 | PG result 68 (0.77%) | 68 (0.77%) |
| Gem | 21 | `table.rb:105` 237 (1.57%) | 169 (1.12%) |
| Versions | 12 | `table.rb:105` 117 (1.22%) | 110 (1.14%) |
| Profile | 9 | `table.rb:105` 139 (1.41%) | 62 (0.63%) |
| Profile name search | 9 | `table.rb:105` 139 (1.45%) | 46 (0.48%) |
| Organization | 15 | `table.rb:105` 111 (0.99%) | 66 (0.59%) |
| Gem JSON | 8 | `table.rb:105` 87 (3.52%) | 67 (2.71%) |
| Versions JSON | 3 | PG result 46 (3.51%) | 46 (3.51%) |
| Register webhook | 11 | `table.rb:105` 72 (3.72%) | 34 (1.76%) |
| UploadInfoFileJob | 1 | `arel.rb:62` 46 (4.33%) | 20 (1.88%) |
| UploadNamesFileJob | 1 | PG result 8 (1.20%) | 8 (1.20%) |

## Why the shortcuts stop here

* `Arel::Table#[]` returns a fresh writable Struct. Caching by column shares `name=` and `relation=` across
  callers. Freezing changes those writes. The app also builds a column list in
  [`Version.most_recent_per_rubygem`](https://github.com/rubygems/rubygems.org/blob/f9a45754eaf0d66ddeb76f74a157d1edae8e19f8/app/models/version.rb#L157).
  Caching just that list would be app-specific. Relation copies and fresh relations likewise need independent
  value hashes: generated query setters write directly to `@values`. Copy-on-write would touch many writers.
* PG line 249 includes the result itself and `result.values`: 29.9 strings, 17.2 arrays, 11.2 times, 8.5 results
  and 0.2 decimals per interpreter request. Rails clears the native result immediately. The field names and type
  vector at 221 and 224 outlive it too. Sharing by SQL would need a new invalidation policy for changed result
  descriptions. Line 1329 is PGK1's bare `super`; line 1283 still needs a search-path-specific statement key
  after PGP1. Leave the prior type-map and quoting decisions in place.
* `WhereClause#-` costs 80 objects (3.24%) on gem JSON. Returning `self` when subtracting an empty clause
  would skip the copy in `common = self - left` when two filters match. A Hash subclass can retain the array
  returned from `flat_map`. Clearing it after `or` leaves the combined query at one row on main, even as the
  original returns all three. Even a guard for the shared empty right operand skips an observable `Array#-`
  override on `or(Rubygem.all)`. The [probe](../../bench/upstream/rubygems-pg/boundary.rb) checks both on main.
  Interning empty differences instead would break `common.predicates <<` on disjoint clauses. A1 already
  documents why skipping nonempty comparisons can change bind serialization.
* Predicate expansion belongs to PB1's Ruby work. `flattened_args` recursively converts hashes to pairs and
  flattens nested orders; switching to a shared accumulator would bypass `flat_map` overrides and implicit
  array conversions on the raw SQL validation path. The info job builds SQL literals for grouped and plucked
  columns. Half of `arel.rb:62` is the literals themselves, half keyword hashes. Avoiding the latter by changing
  the constructor's keyword contract or duplicating `Arel.sql` at each caller fails the shared-helper test.

Checked the queue, Rails contribution rules, open PR list and `script/ownership`'s `Ownership.search` for
`cast_result`, `instantiate_instance_of`, `build_from_database`, `WhereClause`, `keep_owner_conditions`,
`flattened_args`, `sql_key` and `build_select`. Also read recent clause changes and searched closed PRs and
issues. The open fragment grouping and empty inversion changes do not remove subtraction. No upstream actions.

## Replay on a disposable PostgreSQL database

Rails `091ae141107f294dd7dcf6d4816681beac69c038`, rubygems.org `f9a45754eaf0d66ddeb76f74a157d1edae8e19f8`,
PostgreSQL 17.12, pg 1.7.1, prepared statements on. The existing overlay needed no repair. The six HTML and
two API reads now include a populated R index instead of the empty default A. Added a PostgreSQL `ILIKE`
profile search, not the OpenSearch endpoint, an authenticated form POST (201), and two serialized jobs with
mock storage. Use [census setup](census.md#services-and-apps) in a clean environment with Ruby 4.0.10
`a704b7cd95` and the [census 15 master build](../../bench/upstream/census15/README.md#ruby-master)
`cfdfa07f787008ee7bcba53d7532694a820d2c56`. Set `master` to its prefix and `out` to an empty absolute directory.

```bash
sha=091ae141107f294dd7dcf6d4816681beac69c038
script/census setup --apps rubygems --rails "$sha" --ruby 4.0.10
args=(--apps rubygems --aa --out "$out")
script/census run "${args[@]}" --ruby 4.0.10 --modes interp,yjit --label stable
script/census run "${args[@]}" --ruby "$master" --modes zjit --label master
CENSUS_WARMUP=200 script/census run "${args[@]}" --ruby "$master" --modes zjit --label stats \
  --stats='--zjit-exec-mem-size=512 --zjit-mem-size=1024'
script/census run "${args[@]}" --ruby "$master" --modes interp,yjit --label controls
ruby bench/upstream/rubygems-pg/rank.rb "$out"/stable{,2}/rubygems-interpreter.json \
  "$out"/stable{,2}/rubygems-yjit.json "$out"/master{,2}/rubygems-zjit.json
ruby -e 'load "script/census"; b=Census.ruby_bin("4.0.10"); r=Census.state("census","rubygems")["base"];
  exec Census.env_for("rubygems", b, r, Census.variant("census","rubygems",r,b)), "bundle", "exec", "ruby",
    File.expand_path("bench/upstream/rubygems-pg/boundary.rb"), chdir: Census.app_dir("census","rubygems")'
```

The run used a local Rails Git source at that SHA. After 50 warmups, take the median of three GC-enabled
20-operation windows per process, then average the A/A pair. Divide the separately traced objects (ten operations,
GC off) by that total to estimate shares. SQL shape digests matched within each reported pair. These are allocation
sites, not time or predicted savings. No comparison subtracts different Ruby pins. Neither ZJIT stats run
reported an out-of-memory compilation error (the harness omits zero counters).

[Raw runs](https://github.com/thomasklemm/lowrail-data/blob/ebe4eb98a80fec38d38616fdf5eecea879a036aa/bench/upstream/rubygems-pg/20261222-091ae141107f.tar.xz)
include the extra master `controls` pair. Pass `"$out"/controls{,2}/rubygems-interpreter.json` and
`"$out"/controls{,2}/rubygems-yjit.json` separately to the ranker. The archive replaces the checkout root
with `LOWRAIL` and omits process logs.

Opus 5.5 approved `ab37a70fcc0ea8d85faabe49170a16f45ed189d6` after checking the published archive and
the master attribution caveat. The review covered the workloads, rankings and drop decisions. No Rails diff.
