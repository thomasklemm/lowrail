#!/usr/bin/env bash
# run.sh OUT RUBY APP PHASE...  One app, arms interleaved (main, old, main, old) so drift shows up in the A/A.
# PHASE: interp, yjit, zjit (instructions) or alloc-interp, alloc-yjit, alloc-zjit (objects) or stats-zjit.
# An arm that already has a result is kept. Several apps can run at once; two runs must not share an app copy. Extra options go in C16_ARGS.
set -eu
if [[ ! ${C16_CLEAN:-} ]]; then
  exec env -i HOME="$HOME" PATH="$PATH" USER="$USER" LANG=C.UTF-8 C16_CLEAN=1 C16_ARGS="${C16_ARGS:-}" \
    C16_SET="${C16_SET:-}" MAIN="${MAIN:-}" OLD="${OLD:-}" bash "$0" "$@"
fi
out=$1 ruby=$2 app=$3; shift 3
here=$(cd "$(dirname "$0")" && pwd)
. "$here/heap.sh"
if [[ $C16_SET ]]; then export CENSUS_SET=$C16_SET; fi
main=${MAIN:-71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9}
old=${OLD:-e83516d0b1378f4c3dab39bc9ef173344f2a3186}
cd "$here/../../.."
failed=0
for phase in "$@"; do
  mode=${phase#*-} tool=script/cpu-census prefix=c extra=()
  case $phase in
    alloc-*) tool=script/census prefix=a ;;
    stats-*) tool=script/census prefix=s extra=('--stats=--zjit-exec-mem-size=512 --zjit-mem-size=1024') ;;
  esac
  for arm in m old m2 old2; do
    sha=$main; if [[ $arm == old* ]]; then sha=$old; fi
    if [[ -e $out/$app/$prefix$arm/$app-${mode/%interp/interpreter}.json ]]; then echo "kept $app $phase $arm"; continue; fi
    "$tool" run --out "$out/$app" --ruby "$ruby" --apps "$app" --modes "$mode" --rails "$sha" --label "$prefix$arm" \
      "${extra[@]}" $C16_ARGS || true
    # A crashed app process leaves no result, but the tool still exits 0.
    [[ -e $out/$app/$prefix$arm/$app-${mode/%interp/interpreter}.json ]] || { echo "FAILED $app $phase $arm"; failed=1; }
  done
done
exit $failed
