# Rails main against 8.1.4.1: what got dearer

[Results and gaps](../../../docs/upstream/rails-82-vs-81-cost.md). Use disposable app copies and local databases only. Needs PostgreSQL 17
(peer auth), Redis and the sampling Valgrind (`script/cpu-census build`).

```sh
c=bench/upstream/rails82_cost; rails=~/rails-src; out=~/r82   # $rails: a full clone with the worktrees used below
```

**Apps.** `setup.sh` prepares the eight copies. `same_work.sh OUT APP...` records responses, SQL, cache and render events on both versions, and
`compare_work.rb` diffs them. `run.sh OUT APP PHASE...` measures main, 8.1, main, 8.1 and keeps finished arms; `ONLY` names
operations. `cpu_parts.sh` and `join_parts.rb` do it in groups of four operations.

```sh
bash $c/run.sh $out/apps blog yjit interp alloc-interp
bash bench/upstream/census16/merge.sh $out/apps $out/merged
ruby bench/upstream/census15/compare.rb $out/merged yjit cold cold2 cm cm2
ruby $c/sites.rb $out/apps 15        # rises that a request's total hides, by allocating file
```

**Large apps.** Under YJIT, hackatime, casa and rubygems.org run in groups of one or two operations, each in a slot: an app copy with databases of
its own, restored before every arm, so groups can run at once. Make the templates once from the seeded databases, before anything else uses them.

```sh
for db in census_hackatime census_hackatime_cache census_casa census_rubygems; do
  createdb tpl_$db && pg_dump $db | psql -qd tpl_$db && psql -qd tpl_$db -c 'vacuum analyze'
done
bash $c/slot_ab.sh $out/y hackatime 1 yjit 'GET dashboard,GET projects'   # group 1 in slot s1
ruby $c/join_parts.rb $out/y hackatime yjit
```

**Calls.** `percall.sh RAILS_TREE OUT.json interp|yjit` runs the cases of `percall_cases.rb`; `percall_all.sh` runs all of them in shards and
`percall_table.rb` compares. `SQL_ONLY=1` records SQL and objects natively, `percall_sql.rb` diffs it.

**Which merge.** `walk.rb` halves the first-parent history wherever a case moved. `pairs.sh` prices a merge against its parent.

```sh
ruby $c/walk.rb --from 71e53a6a1e --points 8 --share 0.5 $rails $out/walk16 interp '^(dup|has_many post_ids)$'
bash $c/pairs.sh $rails $out/pairs yjit 'eef564b52a=^render component'
```

`walk_app.rb` does both for operations of an app, in the interpreter:

```sh
ops='perform UploadInfoFileJob,perform UploadNamesFileJob'
ruby $c/walk_app.rb $rails $out/walk rubygems "$ops" 'perform UploadNamesFileJob' --share 0.5 --jobs 5
ruby $c/walk_app.rb $rails $out/pairs_names rubygems "$ops" - --jobs 5 --pairs 54264bde59,630a6d9fb1
```

**Prototypes**, all on `e0ab9a5c59`:

* `collection-ids.patch`, with the probe `collection_ids.rb`.
* `lease-owner.patch`, with the probe `lease_owner.rb`.
* `rin1-without-hash.patch`, on top of [RIN1](../rin1/README.md)'s commit `85b085bf1b`, with the probe `render_in.rb`.

Run a probe once per checkout (`RAILS_TREE=dir ruby collection_ids.rb`) and diff the outputs.

**Time.** `time82.sh` and `check82.sh` are the coordinating thread's native timing of the same calls; their paths are that machine's.

## Traps

* `load_defaults` turns YJIT on, also in an "interpreter" run. `percall.rb` sets `config.yjit = false` and stops if the mode is wrong.
* Run `percall.sh` from a directory without `lib/`. An app without `config.ru` puts the current directory's `lib` on the load path, so from
  `activerecord/` it mixes two checkouts. `percall.rb` checks at the start and the end.
* Rails commits before late August 2026 need json 2: set `PERCALL_WORK` to a directory of its own and pin `json < 3` there.
* A JIT arm under Callgrind grows to 2.5–3.5 GB, and Active Record's test suite takes 2.7 GB. At most two JIT arms fit in 8 GB.
* Parallel `bundle install` runs for one Ruby can break each other's gems. Bundle a Rails spec with `slot.sh`, one slot at a time.
* A group of one or two operations under YJIT takes up to 2.4 GB and 1.5 to 27 minutes per run.
* hackatime's data depends on the date: finish its arms before midnight UTC. Its job is found only when a heartbeat enqueues it: before making
  the templates, delete heartbeats named `census/op/%`, set the rollups' `source_max_heartbeat_time` to each user's newest heartbeat and empty
  `solid_cache_entries`.
* `UploadNamesFileJob` swings by up to 6% between runs of one version, mostly while allocating native memory. Run it after
  `UploadInfoFileJob` and with `TUNABLES=glibc.malloc.mxfast=0` for `slot_ab.sh` and `walk_app.rb`: 0.35% or less. Alone it still swings 1.2%.
  These totals are not comparable with runs without the setting.
* rubygems.org is flat under YJIT only without sampling (`cpu_harness.rb`), so its YJIT result has totals and no methods.
