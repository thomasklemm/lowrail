#!/usr/bin/env bash
# wall_all.sh FIRST LAST: the YJIT time cohort (bench/upstream/combined_r5/wall-rule.md). LANE1..4 hold "app:cycles ...".
here=$(cd "$(dirname "$0")" && pwd); repo=/home/user/workspace/repo; out=$HOME/w/out/wall; mkdir -p "$out"
order=$repo/bench/upstream/combined_r5/wall_order.rb; rb=$HOME/.local/share/mise/installs/ruby/4.1.0/bin/ruby
pin() { for p in $(pgrep -f 'postgres|redis-server|memcached'); do sudo taskset -a -p -c 0,1 "$p" > /dev/null 2>&1; done
  for p in $(pgrep -f '^/usr/lib/postgresql|^postgres:|redis-server .*:'); do taskset -cp "$p"; done | sed 's/.*: //' | sort | uniq -c; }
note() { { echo "$1 $(date -u +%FT%TZ)"; grep 'model name' /proc/cpuinfo | head -1; head -1 /proc/stat; cat /proc/loadavg; pin; } >> "$out/machine.txt"; }
note start; echo "$LANE1 | $LANE2 | $LANE3 | $LANE4" >> "$out/machine.txt"
export CENSUS_WALL_WARM=30 CENSUS_WALL_WINDOWS=20
lane() { # CPU ROUND app:cycles...
  local cpu=$1 r=$2 spec app skip arm; shift 2
  for spec in "$@"; do app=${spec%%:*}; skip=; [[ $app == writebook ]] && skip="POST page (turbo_stream)"
    for arm in $($rb "$order" "$r" "$app"); do
      CPU=$cpu CENSUS_WALL_CYCLES=${spec##*:} CENSUS_WALL_SKIP=$skip bash "$here/arm.sh" wall "$app" "$arm" "$(printf 'r%02d-' "$r")"
    done
  done; }
for r in $(seq "$1" "$2"); do
  lane 2 "$r" $LANE1 & lane 6 "$r" $LANE2 & lane 10 "$r" $LANE3 & lane 14 "$r" $LANE4 & wait
  echo "ROUND $r $(date -u +%T)"
done
note end; echo WALL DONE
