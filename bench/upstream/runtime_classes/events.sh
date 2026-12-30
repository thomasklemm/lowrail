#!/usr/bin/env bash
# events.sh OUT RUBY_PREFIX MODE APP...   MODE: interp, yjit or zjit. App copies: script/census setup (corpus "census").
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$1 ruby=$2 mode=$3
shift 3
mkdir -p "$out"
out=$(cd "$out" && pwd)
case $mode in interp) flags="" name=interpreter ;; yjit) flags=--yjit name=yjit ;; zjit) flags=--zjit name=zjit ;; esac
for app in "$@"; do
  [ -f "$out/$app-$mode/index.json" ] && continue
  rm -rf "$out/$app-$mode"
  (
    eval "$(TD1_RUBY=$ruby TD1_CORPUS=census ruby "$here/../td1/env.rb" "$app")"
    export CENSUS_MODE=$name
    bundle exec ruby $flags "$here/events.rb" "$app" "$out/$app-$mode"
  ) > "$out/$app-$mode.log" 2>&1 && echo "$app $mode ok" || echo "$app $mode FAIL"
done
