#!/usr/bin/env bash
# One TD1 run: boot APP under Puma in MODE (interp, yjit, zjit), reset the
# app's TD1 writes and write the plan, warm up, discard the warm-up records,
# measure, and keep the server records, driver records and metadata in OUT.
#   run.sh APP MODE OUT [--threads T] [--workers W] [--concurrency C]
#     [--warmup N] [--requests N] [--wrap 0|1] [--gvl 0|1] [--vernier INTERVAL_US]
#     [--perf] [--zjit-flags "..."] [--env K=V]... [--port N]
set -euo pipefail
repo=$(cd "$(dirname "$0")/../../.." && pwd)
td1="$repo/bench/upstream/td1"
app=$1 mode=$2 out=$3
shift 3
think=0 extra_env=() threads=1 workers=0 conc=1 warmup=5000 requests=3000 wrap=1 gvl=1 vernier="" perf=0 zflags="" port=3900
while (($#)); do
  case $1 in
    --threads) threads=$2; shift 2 ;; --workers) workers=$2; shift 2 ;; --concurrency) conc=$2; shift 2 ;;
    --warmup) warmup=$2; shift 2 ;; --requests) requests=$2; shift 2 ;; --wrap) wrap=$2; shift 2 ;;
    --gvl) gvl=$2; shift 2 ;; --vernier) vernier=$2; shift 2 ;; --perf) perf=1; shift ;;
    --zjit-flags) zflags=$2; shift 2 ;; --env) extra_env+=("$2"); shift 2 ;; --think) think=$2; shift 2 ;; --port) port=$2; shift 2 ;;
    *) echo "unknown $1" >&2; exit 2 ;;
  esac
done
[ -e "$out" ] && { echo "fresh output required: $out" >&2; exit 1; }
mkdir -p "$out"
out=$(cd "$out" && pwd)
driver_ruby=$(mise where ruby@4.0.9)/bin/ruby
eval "$("$driver_ruby" "$td1/env.rb" "$app")" # cd into the copy, census env
unset RAILS_LOG_LEVEL RUBY_YJIT_ENABLE RUBY_ZJIT_ENABLE # the app's own production logging
# Discourse's anonymous page cache is on in production; the census turns it off.
unset DISCOURSE_DISABLE_ANON_CACHE
# External control, as the census's RateLimiter.disable: one load generator would hit the per-key API limits.
export DISCOURSE_MAX_ADMIN_API_REQS_PER_MINUTE=100000000 DISCOURSE_MAX_USER_API_REQS_PER_MINUTE=100000000 DISCOURSE_MAX_USER_API_REQS_PER_DAY=100000000
case $mode in
  interp) export RUBYOPT="" ;;
  yjit) export RUBYOPT="--yjit" ;;
  zjit) export RUBYOPT="--zjit $zflags" ;;
esac
[ "$perf" = 1 ] && [ "$mode" = zjit ] && export RUBYOPT="$RUBYOPT --zjit-perf"
[ "$perf" = 1 ] && [ "$mode" = yjit ] && export RUBYOPT="$RUBYOPT --yjit-perf"
export TD1_OUT="$out/server" TD1_WRAP=$wrap TD1_GVL=$gvl TD1_THREADS=$threads TD1_WORKERS=$workers TD1_PORT=$port
for kv in "${extra_env[@]}"; do export "$kv"; done # interventions (RUBY_THREAD_TIMESLICE, TD1_CACHE_COMPRESS, TD1_LOG)
export RAILS_MAX_THREADS=$threads WEB_CONCURRENCY=$workers MAX_THREADS=$threads
bundle exec rails runner "$td1/plan.rb" "$app" "$out/plan.json" > "$out/plan.log" 2>&1
# Server on cores 2-5, driver on core 8; PostgreSQL and Redis float.
taskset -c 2-5 bundle exec puma -C "$td1/puma.rb" > "$out/puma.log" 2>&1 &
puma=$!
trap 'kill $puma 2>/dev/null || true' EXIT
for _ in $(seq 120); do curl -sf "localhost:$port/__td1/info" > "$out/info.json" 2>/dev/null && break; sleep 1; done
[ -s "$out/info.json" ] || { echo "server did not start" >&2; tail -20 "$out/puma.log" >&2; exit 1; }
drive() { RUBYOPT= taskset -c 8-9 "$driver_ruby" "$td1/driver.rb" "$app" "$out/plan.json" --port "$port" --concurrency "$conc" --think "$think" "$@"; }
dump_all() { # every worker holds its own records: dump until each worker answered
  for _ in $(seq $((workers > 0 ? workers * 8 : 1))); do curl -sf "localhost:$port/__td1/dump" > /dev/null; done
}
# Machine-speed canary on a server core (fixed C work), before and after: tells drift of the host from the app.
canary() { local t0 t1; t0=$(date +%s%N); taskset -c 3 sh -c 'head -c 400000000 /dev/zero | sha256sum' > /dev/null; t1=$(date +%s%N); echo $(((t1 - t0) / 1000000)); }
canary_before=$(canary)
drive --requests "$warmup" --seed 7 2> "$out/warmup.log"
dump_all
rm -rf "$out/server"
[ -n "$vernier" ] && curl -sf "localhost:$port/__td1/vernier/start?interval=$vernier" >> "$out/vernier.log"
if [ "$perf" = 1 ]; then
  server_pid=$(jq -r .pid "$out/info.json")
  perf record -e cpu-clock -F 1999 -g -p "$server_pid" -o "$out/perf.data" > "$out/perf.log" 2>&1 &
  perfpid=$!
  sleep 1
fi
drive --requests "$requests" --seed 1 --out "$out/driver.jsonl" 2> "$out/driver.log"
[ "$perf" = 1 ] && { kill -INT $perfpid; wait $perfpid || true; cp "/tmp/perf-$server_pid.map" "$out/" 2>/dev/null || true; }
[ -n "$vernier" ] && curl -sf "localhost:$port/__td1/vernier/stop?name=$mode" >> "$out/vernier.log"
dump_all
canary_after=$(canary)
{
  echo "{"
  echo "  \"app\": \"$app\", \"mode\": \"$mode\", \"threads\": $threads, \"workers\": $workers, \"concurrency\": $conc, \"think_ms\": $think,"
  echo "  \"warmup\": $warmup, \"requests\": $requests, \"wrap\": $wrap, \"gvl\": $gvl, \"vernier\": \"$vernier\", \"perf\": $perf,"
  echo "  \"rubyopt\": \"$RUBYOPT\", \"rails\": \"$CENSUS_RAILS_SHA\", \"cpu\": \"$(lscpu | sed -n 's/^Model name: *//p')\","
  echo "  \"canary_ms\": [$canary_before, $canary_after], \"env\": \"${extra_env[*]}\","
  echo "  \"app_rev\": \"$(git rev-parse --short HEAD 2>/dev/null || echo none)\", \"date\": \"$(date -u +%FT%TZ)\""
  echo "}"
} > "$out/meta.json"
kill $puma
wait $puma 2>/dev/null || true
trap - EXIT
tail -1 "$out/driver.log"
