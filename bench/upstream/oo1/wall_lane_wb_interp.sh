#!/usr/bin/env bash
# Rerun of wall_lanes.sh's writebook interpreter lane on its own copy (census-oo1b): the first attempt shared
# census-oo1-writebook with the YJIT lane and got an HTTP 500 at boot when both processes started together.
set -uo pipefail
out=$1 rounds=${2:-30}
[ -e "$out/writebook-interp" ] && exec sleep infinity # a service restart after the run must not rerun or overwrite it
root=$(cd "$(dirname "$0")/../../.." && pwd)
r4=$("$HOME/.local/bin/mise" where ruby@4.0.10)/bin/ruby
OO1_CORPUS=census-oo1b OO1_APP=writebook OO1_ONLY="GET books,GET book,GET leaf" "$r4" "$root/script/upstream-bench" --out "$out/writebook-interp" \
  --base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 --gems "" --ruby "$r4" --modes "" --wall "$rounds" \
  --wall-mode interp --warmup 500 --wall-ms 200 --wall-windows 20 --core 2 --names main,branch \
  "$root/bench/upstream/oo1/oo1_requests.rb" > "$out/lane-writebook-interp.log" 2>&1
echo "$(date -u +%T) writebook interp (rerun) exit $?" >> "$out/lanes.log"
