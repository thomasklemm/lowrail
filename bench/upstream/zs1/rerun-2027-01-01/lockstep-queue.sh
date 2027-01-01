#!/usr/bin/env bash
# lockstep.rb rounds in four lanes, one physical core each (CPUs 2, 6, 10, 14; SMT siblings idle).
#   lockstep-queue.sh OUT_DIR ROUNDS    Rounds of $BENCHES (default: the three apps) are spread over the lanes.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1"; out=$(cd "$1" && pwd); unset RUBYOPT
ruby=${LAUNCHER:-$HOME/.local/share/mise/installs/ruby/4.0.7/bin/ruby}
lane() { # CPU, then BENCH:ROUND items
  local cpu=$1; shift
  for item in "$@"; do "$ruby" "$here/lockstep.rb" "$out" "${item%:*}" "$cpu" "${item#*:}" "${item#*:}"; done
}
cpus=(2 6 10 14); lanes=("" "" "" ""); n=0
for r in $(seq "$2"); do for b in ${BENCHES:-shipit lobsters railsbench}; do lanes[$((n % 4))]+=" $b:$r"; n=$((n + 1)); done; done
for l in 0 1 2 3; do lane "${cpus[$l]}" ${lanes[$l]} & done
wait
echo LOCKSTEPDONE
