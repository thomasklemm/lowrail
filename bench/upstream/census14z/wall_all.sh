#!/usr/bin/env bash
# Census 14z wall cohort (docs/upstream/zjit-census-14.md) on an a1.xxlarge orb: four lanes pinned to CPUs 2, 6, 10
# and 14 (every other physical core, SMT siblings and the cores between idle), PostgreSQL and Redis moved to CPUs 0-1.
# Each lane runs its apps one after another; windows are sized to about 0.5 s (CENSUS_WALL_CYCLES per app), with 30
# warm and 20 timed windows per process.
#   wall_all.sh OUT [ROUNDS] [CASA_ROUNDS]
set -uo pipefail
out=$1 rounds=${2:-6} casa_rounds=${3:-4}
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$out"
for p in $(pgrep -f 'postgres|redis-server'); do sudo taskset -a -p -c 0,1 "$p" > /dev/null 2>&1; done
{ for p in $(pgrep -f 'postgres|redis-server'); do taskset -p "$p"; done; } > "$out/service-affinity.txt"
{ lscpu; echo; lscpu -e=CPU,CORE,SOCKET; echo; head -1 /proc/stat; date -u; } > "$out/machine-start.txt"
export CENSUS_WALL_WARM=30 CENSUS_WALL_WINDOWS=20
run() { # CPU APP CYCLES ROUNDS
  CENSUS_WALL_CYCLES=$3 "$here/lane.sh" wall "$out" "$1" "$2" 1 "$4" >> "$out/lane-$2.log" 2>&1
}
run 2 casa 5 "$casa_rounds" &
{ run 6 hackatime 5 "$rounds"; run 6 pingcrm 25 "$rounds"; } &
{ run 10 writebook 10 "$rounds"; run 10 blog 25 "$rounds"; } &
{ run 14 redprints-cfp 25 "$rounds"; run 14 react-starter-kit 25 "$rounds"; } &
wait
{ head -1 /proc/stat; date -u; } > "$out/machine-end.txt"
echo WALLDONE
