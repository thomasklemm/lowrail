#!/usr/bin/env bash
# request_ir.sh OUT LABEL WORKLOAD [WARMUP] [CALLS]: Callgrind instructions of one whole request with main's and the branch's
# Time#advance, main twice, in the interpreter and under YJIT. Each of the six processes has its own copy of the SQLite app.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd) out=$(realpath -m "$1") label=$2 name=$3 warmup=${4:-40} calls=${5:-10}
mkdir -p "$out"; cpu=${CPU0:-8}
slug=$label-$(tr -cs 'a-zA-Z0-9\n' - <<< "$name")
for mode in interp yjit; do for arm in main1 branch main2; do
  cpu=$((cpu + 1))
  (
    . "$here/../yjit_rails/app_env.sh" "$label" "$HOME/.local/share/mise/installs/ruby/4.1.0"
    . "$here/../census16/heap.sh"
    copy=$(dirname "$PWD")/census-ir$cpu-$app; rm -rf "$copy"; cp -a "$PWD" "$copy"; export BUNDLE_GEMFILE=$copy/$(basename "$BUNDLE_GEMFILE"); cd "$copy"
    export CENSUS_MODE=$([[ $mode == yjit ]] && echo yjit || echo interpreter)
    flags=(); [[ $mode == yjit ]] && flags=(--yjit)
    ulimit -d unlimited
    bundle exec taskset -c "$cpu" "$HOME/w/valgrind-brk512/bin/valgrind" --tool=callgrind --smc-check=all --toggle-collect=rb_ary_cycle --max-threads=2000 \
      --callgrind-out-file="$out/$slug-$mode-$arm.callgrind" "$HOME/.local/share/mise/installs/ruby/4.1.0/bin/ruby" "${flags[@]}" \
      "$here/request_ir.rb" "$app" "${arm%[12]}" "$name" "$warmup" "$calls" > "$out/$slug-$mode-$arm.log" 2>&1
    rm -rf "$copy"
  ) &
done; done
wait
