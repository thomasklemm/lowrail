# TD1: real requests divided by time

The harness behind [request-time-division](../../../docs/upstream/request-time-division.md). It boots a census app
copy (`script/census setup`) under Puma with a probe, replays a weighted route mix over HTTP, and divides each
request's server time.

* `run.sh APP MODE OUT [--threads T --workers W --concurrency C --wrap 0|1 --gvl 0|1 --vernier US --perf]`: one run.
  Resets the app's TD1 writes (`plan.rb`), warms up, discards the warm-up records, measures, keeps everything in OUT.
* `matrix.sh OUT PHASE...`: the cohorts (`division`, `modes`, `overhead`, `vernier`, `perf`, `gvl`, `moderate`,
  `interventions`), one at a time. `run.sh --env K=V` sets an intervention, `--think MS` adds client think time.
* `probe.rb`, `td1.ru`, `puma.rb`: the probe (exclusive category timers around Rails, Active Record, driver, cache,
  Redis and serializer entry points; GC, JIT compile and GVL wait per request) and its Puma setup. `td1.ru` turns
  off `config.yjit` so the JIT is chosen on the command line only, raises the apps' request throttles, and reads the
  interventions `TD1_CACHE_COMPRESS=0`, `TD1_LOG=fatal` and `TD1_HAL_NOSINGLETON=1` (http_accept_language's
  middleware without its per-request singleton method on env).
* `driver.rb`: the closed-loop client: signed-in and signed-out clients per thread, reads and writes.
* `analyze.rb`, `tables.rb`, `compare.rb`: the division per run, per app and mode, and run-to-run ratios
  with bootstrap intervals. `vernier_frames.rb`, `gvl_holders.rb`: frames over 1% with owners and callers, GVL holders
  and lock waits. `vernier_callers.rb`: the call paths into one frame. `perf_groups.rb`: a perf profile's flat symbols
  in groups. `gvl_report.rb`: GVL, database, Redis and pool wait per request of a multi-threaded run.
* `probes/`: GVL release micro-probes (`gvl_release.rb`, `zlib_small.rb`); `zlib-nogvl-min.patch` is the zlib
  experiment (keep the GVL below a size from `TD1_ZLIB_NOGVL_MIN`).
* `seed_more.rb`: fuller Mastodon timelines and Discourse topics on top of the census seeds.

Raw runs are in [lowrail-data](../../../docs/data.md) at the paths listed in `data.tsv`, for example
`bench/upstream/td1/runs-2026-12-01-master-a296ea14e8.tar.xz` (Lobsters on Ruby master `a296ea14e8`) and
`bench/upstream/td1/runs-2026-12-25-v4.1.0-149c31e378.tar.xz` (all three apps on Ruby 4.1.0).
