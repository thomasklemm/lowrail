#!/usr/bin/env bash
# RUBY19681 rerun: method.rb in fresh processes, ruby-bench's pinning (setarch -R, one CPU).
#   method.sh OUT_DIR ROUNDS [N...]
# Writes method.txt (one line per process, release stats only) and method-zjit-stats.txt (the complete
# --zjit-stats output of a separate process per arm and round, the format of the PR's old figure).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1"; out=$(cd "$1" && pwd) rounds=$2; shift 2
unset RUBYOPT
orders=("master aa head" "head master aa" "aa head master" "head aa master" "master head aa" "aa master head")
run() { local name=$1; shift; setarch x86_64 -R taskset -c "${CORE:-0}" "$HOME/rb/$name/bin/ruby" --zjit --zjit-call-threshold=2 "$@"; }
: > "$out/method.txt"; : > "$out/method-zjit-stats.txt"
for n in "${@:-2000}"; do
  for r in $(seq 1 "$rounds"); do
    for name in ${orders[$(((r - 1) % 6))]}; do
      printf 'n=%s round=%s arm=%s ' "$n" "$r" "$name" >> "$out/method.txt"
      run "$name" "$here/method.rb" "$n" >> "$out/method.txt"
    done
    for name in ${orders[$(((r - 1) % 6))]}; do
      echo "=== n=$n round=$r arm=$name: ruby --zjit --zjit-call-threshold=2 --zjit-stats method.rb $n" >> "$out/method-zjit-stats.txt"
      run "$name" --zjit-stats "$here/method.rb" "$n" >> "$out/method-zjit-stats.txt" 2>&1
    done
  done
done
