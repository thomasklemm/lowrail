#!/usr/bin/env bash
# ZJIT wall time of one invalid-form request on Ruby master 0d399335b7 (release, --enable-zjit --enable-yjit, -O3),
# Rails main (base, base2 = A/A) against the branch, fresh process per run, pinned to CPU, from the censusbz copies.
#   zjit_wall_lane.sh OUT CPU APP WORKLOAD ROUNDS
set -uo pipefail
out=$1 cpu=$2 app=$3 workload=$4 rounds=$5
root=/home/user/workspace/repo
ruby=$HOME/rubies/master-0d399335b7/bin
Z="--zjit-exec-mem-size=512 --zjit-mem-size=1024"
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
export RUBY_GC_HEAP_INIT_BYTES=33554432 CENSUS_WALL_WARM=${CENSUS_WALL_WARM:-80} CENSUS_WALL_WINDOWS=${CENSUS_WALL_WINDOWS:-20} CENSUS_WALL_CYCLES=${CENSUS_WALL_CYCLES:-5}
MAIN=8b77cc819b9cae8474619b499094fe1fe0df9460 BRANCH=${BRANCH:-c2b3e2a97002315f2eb96e0a16ef1b1b7f9e7ed1}
mkdir -p "$out/$app"
one() { # NAME SHA
  local json=$out/$app/$1.json
  [ -f "$json" ] && return
  (cd "$root" && PATH=$base:$PATH taskset -c "$cpu" script/census run --label "$1" --corpus censusbz --ruby "$ruby" \
    --rails "/home/user/w/rails@$2" --modes zjit --apps "$app" --wall="$Z" --only "$workload" --out "$out/$app/census" > "$out/$app/$1.log" 2>&1)
  cp "$out/$app/census/$1/$app-zjit.json" "$json" 2>/dev/null
  echo "$(date +%T) $app $1 $(grep -o '"gate": "[a-z/]*"' "$json" 2>/dev/null | head -1)"
}
for r in $(seq 1 "$rounds"); do
  n=$(printf %02d "$r")
  case $(( r % 3 )) in
    1) order="base:$MAIN branch:$BRANCH base2:$MAIN" ;;
    2) order="branch:$BRANCH base2:$MAIN base:$MAIN" ;;
    0) order="base2:$MAIN base:$MAIN branch:$BRANCH" ;;
  esac
  for p in $order; do one "r$n-${p%%:*}" "${p##*:}"; done
done
echo "$app done $(date +%T)"
