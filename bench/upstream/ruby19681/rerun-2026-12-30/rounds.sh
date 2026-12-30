#!/usr/bin/env bash
# RUBY19681 rerun on the PR's current head: ruby-bench rounds.
#   rounds.sh OUT_DIR FIRST LAST
# Each round is one run_benchmarks.rb invocation over lobsters, railsbench and shipit with --interleave; its
# complete stdout is kept in rN.log. The three executables take all six orders in turn.
# ~/rb/master: merge base; ~/rb/aa: a second, separate build of the merge base; ~/rb/head: PR head.
set -euo pipefail
mkdir -p "$1"; out=$(cd "$1" && pwd)
rb=${RB:-$HOME/w/rb}
unset RUBYOPT
arm() { printf '%s::%s/rb/%s/bin/ruby --zjit' "$1" "$HOME" "$1"; }
orders=("master aa head" "head master aa" "aa head master" "head aa master" "master head aa" "aa master head")
for r in $(seq "$2" "$3"); do
  [ -f "$out/r$r.json" ] && continue
  exes=()
  for name in ${orders[$(((r - 1) % 6))]}; do exes+=(-e "$(arm "$name")"); done
  (cd "$rb" && "${LAUNCHER:-$HOME/.local/share/mise/installs/ruby/4.0.7/bin/ruby}" run_benchmarks.rb "${exes[@]}" \
    --interleave --turbo --no-sudo --pvalue --zjit-stats=compile_time_ns,compile_lir_time_ns \
    --out-name="$out/r$r" lobsters shipit railsbench) > "$out/r$r.log" 2>&1
  echo "$(date -u +%FT%TZ) round $r done, load $(cut -d' ' -f1-3 /proc/loadavg)"
done
