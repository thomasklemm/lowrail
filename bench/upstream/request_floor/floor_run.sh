#!/usr/bin/env bash
# Runs floor_profile.rb under census 8's patched Callgrind: each app variant × mode × rep in a fresh process.
#   floor_run.sh OUT RUBY_BIN_DIR "MODES" "APPS" "REPS" [JOBS]
# e.g. floor_run.sh /tmp/floor/master ~/rubies/master-0d399335b7/bin "interpreter yjit zjit" "floorapp floorapp-fatal" "a b"
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
tool=${VALGRIND_PREFIX:-/opt/c8-valgrind}/bin/valgrind
if [ "$1" = --job ]; then
  out=$2 ext=$3 rep=$4 mode=$5 app=$6
  json=$out/$app-$mode-$rep.json
  [ -e "$json" ] && exit 0
  case $mode in interpreter) flags=() ;; yjit) flags=(--yjit) ;;
    zjit) flags=(--zjit --zjit-exec-mem-size=512 --zjit-mem-size=1024) ;; esac
  ulimit -d unlimited
  if FLOOR_MODE=$mode CENSUS_CPU_EXT=$ext RUBY_YJIT_ENABLE=0 RUBYOPT= "$tool" --tool=callgrind --instr-atstart=no \
    --collect-atstart=yes --max-threads=2000 --callgrind-out-file=/tmp/floor-cg-%p.out ruby "${flags[@]}" \
    "$here/floor_profile.rb" "$HOME/w/$app" "$json" > "$out/$app-$mode-$rep.log" 2>&1; then
    echo "ok $app $mode $rep"
  else
    echo "FAILED $app $mode $rep"
  fi
  exit 0
fi
out=$1 bin=$2 modes=$3 apps=$4 reps=$5 jobs=${6:-6}
mkdir -p "$out"
export PATH="$bin:$PATH"
# Fixed heap floors (bench.md), as census 14.
. "$root/bench/upstream/census14/heap.sh"
ext=$(ruby -e 'load ARGV[0]; $stdout.puts "EXT=" + CpuCensus.extension(ARGV[1], ARGV[2])' "$root/script/cpu-census" "$bin" "$out" | sed -n 's/^EXT=//p')
ruby -v > "$out/ruby.txt"; "$tool" --version >> "$out/ruby.txt"
for rep in $reps; do for mode in $modes; do for app in $apps; do echo "$out $ext $rep $mode $app"; done; done; done |
  xargs -P "$jobs" -L 1 "$0" --job
rm -f /tmp/floor-cg-*.out
