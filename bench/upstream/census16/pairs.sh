#!/usr/bin/env bash
# pairs.sh OUT RUBY APP CORPUS WORKLOADS RAILS_CHECKOUT NAME:MERGE...  Interpreter instructions for a few operations
# (comma-separated) on each merge and its first parent, two runs a side, interleaved. An existing result is kept.
set -eu
if [[ ! ${C16_CLEAN:-} ]]; then exec env -i HOME="$HOME" PATH="$PATH" USER="$USER" LANG=C.UTF-8 C16_CLEAN=1 bash "$0" "$@"; fi
out=$1 ruby=$2 app=$3 corpus=$4 only=$5 rails=$6; shift 6
here=$(cd "$(dirname "$0")" && pwd)
. "$here/heap.sh"
cd "$here/../../.."
for pair in "$@"; do
  name=${pair%%:*} merge=$(git -C "$rails" rev-parse "${pair#*:}") parent=$(git -C "$rails" rev-parse "${pair#*:}^1")
  for arm in m old m2 old2; do
    sha=$merge; if [[ $arm == old* ]]; then sha=$parent; fi
    if [[ -e $out/$name/$app/c$arm/$app-interpreter.json ]]; then continue; fi
    script/cpu-census run --out "$out/$name/$app" --ruby "$ruby" --corpus "$corpus" --apps "$app" --modes interp \
      --rails "$rails@$sha" --label "c$arm" --only "$only" || echo "FAILED $app $name $arm"
  done
done
