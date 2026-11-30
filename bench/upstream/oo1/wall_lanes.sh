#!/usr/bin/env bash
# OO1 request cohort: six script/upstream-bench --wall lanes in parallel on an a1.xxlarge orb, one per app and mode,
# each pinned to its own physical core (CPUs 2-12, even; the SMT siblings idle), Redis on CPUs 0-1.
#   wall_lanes.sh OUT ROUNDS
set -uo pipefail
out=$1 rounds=${2:-30}
[ -e "$out/machine-start.txt" ] && exec sleep infinity # a service restart after the run must not rerun or overwrite it
root=$(cd "$(dirname "$0")/../../.." && pwd)
r4=$("$HOME/.local/bin/mise" where ruby@4.0.10)/bin/ruby
rm=$HOME/rubies/master-0d399335b7/bin/ruby
mkdir -p "$out"
for p in $(pgrep -f redis-server); do sudo taskset -a -p -c 0,1 "$p" > /dev/null 2>&1; done
{ lscpu; echo; lscpu -e=CPU,CORE,SOCKET; echo; head -1 /proc/stat; date -u; } > "$out/machine-start.txt"
lane() { # CPU CORPUS APP WORKLOADS RUBY MODE
  OO1_CORPUS=$2 OO1_APP=$3 OO1_ONLY=$4 "$r4" "$root/script/upstream-bench" --out "$out/$3-$6" \
    --base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 --gems "" --ruby "$5" --modes "" --wall "$rounds" \
    --wall-mode "$6" --warmup 500 --wall-ms 200 --wall-windows 20 --core "$1" --names main,branch \
    "$root/bench/upstream/oo1/oo1_requests.rb" > "$out/lane-$3-$6.log" 2>&1
  echo "$(date -u +%T) $3 $6 exit $?" >> "$out/lanes.log"
}
wb="GET books,GET book,GET leaf" blog="GET article,GET articles,GET article.json"
lane 2 census-oo1 writebook "$wb" "$r4" interp &
lane 4 census-oo1 writebook "$wb" "$r4" yjit &
lane 6 census-oo1z writebook "$wb" "$rm" zjit &
lane 8 census-oo1 blog "$blog" "$r4" interp &
lane 10 census-oo1 blog "$blog" "$r4" yjit &
lane 12 census-oo1z blog "$blog" "$rm" zjit &
wait
{ head -1 /proc/stat; date -u; } > "$out/machine-end.txt"
echo WALLDONE >> "$out/lanes.log"
