#!/usr/bin/env bash
# percall_all.sh OUT WORKERS TREE=LABEL...  Two interleaved runs per tree and mode, each in PARTS processes (a process
# grows with its number of cases). An existing result is kept.
set -u
here=$(cd "$(dirname "$0")" && pwd); export PARTS=${PARTS:-4}
out=$1 workers=$2; shift 2; mkdir -p "$out"
for mode in ${MODES:-interp yjit}; do for part in $(seq "$PARTS"); do for run in 1 2; do for t in "$@"; do
  echo "${t%%=*} $out/${t#*=}-$mode-$run.$part.json $mode $part"
done; done; done; done |
  xargs -P "$workers" -L1 bash -c '[[ -e $2 ]] && exit; PART=$4/$PARTS bash "$0" "$1" "$2" "$3" > "${2%.json}.log" 2>&1 || echo "FAILED $2"' "$here/percall.sh"
echo "PERCALL DONE"
