#!/usr/bin/env bash
# counters.sh OUT CPU APP...: YJIT's counters per operation on a --enable-yjit=stats build of Ruby 4.1.0.
# TRACE=COUNTER also records where that counter rises (--yjit-trace-exits), one sample in 200; "all" means side exits.
here=$(cd "$(dirname "$0")" && pwd); out=$(realpath -m "$1") cpu=$2; shift 2
mkdir -p "$out"
for label in "$@"; do
  [[ -e $out/$label.json ]] && continue
  (
    . "$here/app_env.sh" "$label" "${STATS_RUBY:-$HOME/rubies/410-stats}"
    flags=(--yjit --yjit-stats=quiet)
    if [[ ${TRACE:-} == all ]]; then flags+=(--yjit-trace-exits --yjit-trace-exits-sample-rate=19)
    elif [[ ${TRACE:-} ]]; then flags+=("--yjit-trace-exits=$TRACE" --yjit-trace-exits-sample-rate=199); fi
    export CENSUS_MODE=yjit YR_FLAGS="${flags[*]}" OPS_EACH=${OPS_EACH:-40}
    exec taskset -c "$cpu" bundle exec ruby "${flags[@]}" "$here/windows.rb" "$app" "$out/$label.json"
  ) > "$out/$label.log" 2>&1 || echo "FAILED $label" >> "$out/failed"
done
