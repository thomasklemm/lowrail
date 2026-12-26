#!/usr/bin/env bash
# The TD1 cohorts, one at a time (nothing else runs on the orb meanwhile).
#   matrix.sh OUT PHASE...   phases: division overhead vernier perf gvl
set -uo pipefail
td1=$(cd "$(dirname "$0")" && pwd)
out=$1
shift
apps=${TD1_APPS:-"lobsters mastodon discourse"}
short="--warmup 3000 --requests 2500" # 4.1.0 round: shorter runs for the phases after gvl
run() { # skips a run that already finished, so a restarted matrix continues
  [ -f "$3/meta.json" ] && { echo "== skip $3"; return; }
  rm -rf "$3"
  echo "== $(date -u +%T) $*"; "$td1/run.sh" "$@" || echo "!! failed: $*"
}
for phase in "$@"; do
  case $phase in
    division) # single-threaded Puma, closed loop: the time division, A/A per mode
      # Modes interleaved (a: zjit yjit interp, b: the same), so host drift between runs does not
      # line up with the mode.
      for app in $apps; do for rep in a b; do for mode in zjit yjit interp; do
        run "$app" "$mode" "$out/division/$app-$mode-$rep" $short
      done; done; done ;;
    modes) # the modes compared without the probe's wrappers or GVL hook (outer timer only), interleaved
      for app in $apps; do for rep in a b; do for mode in zjit yjit interp; do
        run "$app" "$mode" "$out/modes/$app-$mode-$rep" --wrap 0 --gvl 0
      done; done; done ;;
    overhead) # the probe's own cost: outer timer only (wrap 0) against the full probe, ZJIT
      for app in $apps; do for wrap in 0 1; do
        run "$app" zjit "$out/overhead/$app-wrap$wrap" --wrap "$wrap" --gvl 0 $short
      done; done ;;
    moderate) # 5 threads, 3 clients with think time = 5x the single-threaded service time: about 50% busy
      for app in $apps; do
        case $app in lobsters) z=50 ;; mastodon) z=225 ;; discourse) z=100 ;; esac
        run "$app" zjit "$out/moderate/$app-t5-c3-think$z" --threads 5 --concurrency 3 --think "$z" --requests 2000 --warmup 3000
      done ;;
    interventions) # 5 threads, 3 clients: what the GVL waits cost. Baseline again (its A/A), a 10 ms thread
      # timeslice instead of 100 ms, Rails.cache without compression (no Zlib GVL release), logging off.
      for app in $apps; do
        run "$app" zjit "$out/interventions/$app-t5-c3-base" --threads 5 --concurrency 3 $short
        run "$app" zjit "$out/interventions/$app-t5-c3-timeslice10" --threads 5 --concurrency 3 $short --env RUBY_THREAD_TIMESLICE=10
        run "$app" zjit "$out/interventions/$app-t5-c3-nocompress" --threads 5 --concurrency 3 $short --env TD1_CACHE_COMPRESS=0
        # zlib keeps the GVL for inputs under 64 KB (bench/upstream/td1/zlib-nogvl-min.patch on 4.1.0's ext/zlib)
        run "$app" zjit "$out/interventions/$app-t5-c3-zlibgvl" --threads 5 --concurrency 3 $short --env RUBYLIB=$HOME/td1-zlib --env TD1_ZLIB_NOGVL_MIN=65536
        run "$app" zjit "$out/interventions/$app-t5-c3-nolog" --threads 5 --concurrency 3 $short --env TD1_LOG=fatal --env RAILS_LOG_LEVEL=fatal
      done ;;
    vernier) # Ruby-level CPU profile (wall mode, 500 µs), ZJIT, single thread
      for app in $apps; do
        run "$app" zjit "$out/vernier/$app-zjit" --wrap 0 --gvl 0 --vernier 500
      done ;;
    perf) # native profile with ZJIT perf maps, single thread
      for app in $apps; do
        run "$app" zjit "$out/perf/$app-zjit" --wrap 0 --gvl 0 --perf
      done ;;
    gvl) # multi-threaded Puma: one process with 5 threads at moderate (3) and full (6) load, its
      # Vernier profile (thread states), and 2 workers x 5 threads at 6 clients
      for app in $apps; do
        for conc in 3 6; do run "$app" zjit "$out/gvl/$app-t5-c$conc" --threads 5 --concurrency "$conc" --requests 4000; done
        run "$app" zjit "$out/gvl/$app-t5-c6-vernier" --threads 5 --concurrency 6 --requests 3000 --vernier 1000 --wrap 0
        run "$app" zjit "$out/gvl/$app-w2t5-c6" --threads 5 --workers 2 --concurrency 6 --requests 4000
      done ;;
  esac
done
echo "== $(date -u +%T) matrix done"
