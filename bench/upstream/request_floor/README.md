# Request floor and logging cost (2026-11-30)

Record: [docs/upstream/rails-request-floor-2026-11-30.md](../../../docs/upstream/rails-request-floor-2026-11-30.md).

* `setup.sh`, `overlay/`: the `rails new --api` app on Rails main `8b77cc819b` (`~/w/floorapp`) and its `:fatal`
  copy (`~/w/floorapp-fatal`), bundled for Ruby 4.0.10 and master `0d399335b7`.
* `floor_run.sh OUT RUBY_BIN "MODES" "APPS" "REPS"` runs `floor_profile.rb` under census 8's patched Callgrind;
  `floor_table.rb OUT` makes `table-master.md` and `table-4.0.10.md`. Raw JSON (stacks, allocation sites):
  `floor-runs.tar.xz` (`master/`, `r4010/`).
* `census_logging.sh` (labels lgen/lgen2 with `CENSUS_LOGGING=generated`, lfat/lfat2), `census_logging_table.rb`
  → `table-census-logging.md`; raw labels in `census-logging-runs.tar.xz`.
* `price.rb SOURCE` → `price-census14.md`, `price-census-logging-{fatal,generated}.md`.
* `logging_wall.rb`: `script/upstream-bench --wall 12 --warmup 1000 --gems ""` with base `~/w/floorapp` and
  candidate `~/w/floorapp-fatal`; runs in `wall-zjit` (master), `wall-yjit` and `wall-interp` (4.0.10), one
  pinned core each (2, 4, 6), run at the same time.
