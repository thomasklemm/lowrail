#!/usr/bin/env bash
# wall.sh OUT SET ROUNDS FLAG EXECS...: benchmark-driver on benchmark/vm_backtrace_to_s.yml, 10 repeats (best), CPU 14.
# EXECS are label=build. The order rotates by one each round, so no side always runs first.
set -euo pipefail
out=$1; set_=$2; rounds=$3; flag=$4; shift 4; ex=("$@"); mkdir -p "$out"
ruby=$($HOME/.local/bin/mise where ruby@4.0.7)/bin/ruby
yml=$HOME/rb/src/head-x/benchmark/vm_backtrace_to_s.yml
bd=$HOME/src/benchmark-driver
for i in $(seq "$rounds"); do
  args=()
  for j in "${!ex[@]}"; do e=${ex[$(((i - 1 + j) % ${#ex[@]}))]}
    args+=(-e "${e%%=*}::$HOME/rb/ins/${e#*=}/bin/ruby --disable-gem${flag:+ $flag}"); done
  env -u RUBYOPT -u RUBYLIB taskset -c 14 "$ruby" --disable=gems -rrubygems -I"$bd/lib" "$bd/exe/benchmark-driver" \
    "$yml" "${args[@]}" --output=markdown --output-compare -v --repeat-count 10 > "$out/$set_-$(printf %02d "$i").txt" 2>&1
done
