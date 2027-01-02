#!/usr/bin/env bash
# arm.sh PHASE APP ARM [TAG]: one fresh process, each from the app's database snapshot.
# PHASE: alloc-interp alloc-yjit (script/census run), ir-interp ir-yjit (script/cpu-census run), wall (--wall, YJIT; CPU=n pins).
# ARM: w* = Rails main, o* = main without our performance PRs, c* = main without the cleanly reverted ones only.
set -uo pipefail
if [[ ! ${R5_CLEAN:-} ]]; then
  exec env -i HOME="$HOME" USER=user LANG=C.UTF-8 PATH="$HOME/.local/share/mise/installs/ruby/4.1.0/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin" \
    R5_CLEAN=1 CPU="${CPU:-}" CENSUS_WALL_CYCLES="${CENSUS_WALL_CYCLES:-5}" CENSUS_WALL_WARM="${CENSUS_WALL_WARM:-40}" CENSUS_WALL_WINDOWS="${CENSUS_WALL_WINDOWS:-20}" CENSUS_WALL_SKIP="${CENSUS_WALL_SKIP:-}" bash "$0" "$@"
fi
[[ $CENSUS_WALL_SKIP ]] || unset CENSUS_WALL_SKIP
phase=$1 app=$2 arm=$3 tag=${4:-}
here=$(cd "$(dirname "$0")" && pwd); root=${R5_ROOT:-/home/user/workspace/repo}; out=$HOME/w/out/$phase
main=789de24219c651d2d425fbf6b7985708c5047858
without=b8630fc469cb562f6dbd2a9bbe45ec463034be6b
clean=bb94aeff1acb49bdd6664f6c7fff4ac4d6930368
case $arm in w*) sha=$main;; o*) sha=$without;; c*) sha=$clean;; esac
export RUBY_GC_HEAP_INIT_BYTES=67108864 VALGRIND_PREFIX=/opt/c8-valgrind
mode=${phase#*-}; [[ $phase == wall ]] && mode=yjit
json=$out/$app/$tag$arm/$app-${mode/%interp/interpreter}.json
exec 9> "/tmp/r5-$app.lock"; flock 9 # one process per app copy, whichever queue starts it
[[ -e $json ]] && { echo "kept $json"; exit 0; }
if [[ $phase == ir-yjit ]]; then # Callgrind under the JIT needs up to 2.5 GB per process: at most six at once
  until for i in 1 2 3 4 5 6; do exec 8> "/tmp/r5-slot$i.lock"; flock -n 8 && break; done; flock -n 8; do sleep 3; done
fi
cd "$root"
bash "$here/db.sh" restore "$app" 8>&- 9>&- || exit 1
tool=script/census extra=() pin=()
case $phase in ir-*) tool=script/cpu-census;; wall) extra=(--wall); [[ $CPU ]] && pin=(taskset -c "$CPU");; esac
"${pin[@]}" "$tool" run --out "$out/$app" --ruby 4.1.0 --apps "$app" --modes "$mode" --rails "$HOME/w/rails-canon@$sha" --label "$tag$arm" "${extra[@]}" > "/tmp/r5-$phase-$app-$tag$arm.log" 2>&1
grep -q "dependencies outside Rails differ" "/tmp/r5-$phase-$app-$tag$arm.log" && echo "LOCKDIFF $app $tag$arm"
[[ -e $json ]] && echo "ok $phase $app $tag$arm $(date -u +%T)" || { echo "FAILED $phase $app $tag$arm"; exit 1; }
