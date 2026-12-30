#!/usr/bin/env bash
# steps.sh OUT RUBY APP CORPUS WORKLOADS RAILS_CHECKOUT COMMIT...  Interpreter instructions for a few operations at
# points across a range, one pass forward and one back, so drift shows up in the twins. An existing result is kept.
set -eu
if [[ ! ${C16_CLEAN:-} ]]; then exec env -i HOME="$HOME" PATH="$PATH" USER="$USER" LANG=C.UTF-8 C16_CLEAN=1 bash "$0" "$@"; fi
out=$1 ruby=$2 app=$3 corpus=$4 only=$5 rails=$6; shift 6
here=$(cd "$(dirname "$0")" && pwd)
. "$here/heap.sh"
cd "$here/../../.."
measure() {
  local sha; sha=$(git -C "$rails" rev-parse "$1^{commit}")
  if [[ -e $out/$app/${sha:0:10}-$2/$app-interpreter.json ]]; then return; fi
  script/cpu-census run --out "$out/$app" --ruby "$ruby" --corpus "$corpus" --apps "$app" --modes interp \
    --rails "$rails@$sha" --label "${sha:0:10}-$2" --only "$only" || true
  [[ -e $out/$app/${sha:0:10}-$2/$app-interpreter.json ]] || echo "FAILED $app ${sha:0:10}-$2"
}
for c in "$@"; do measure "$c" 1; done
for ((i = $#; i > 0; i--)); do measure "${!i}" 2; done
