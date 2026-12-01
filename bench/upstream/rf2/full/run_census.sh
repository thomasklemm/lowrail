#!/usr/bin/env bash
# RF2 full run, census: main eeab6b0037, L c1424a200d, H2 8f0cb2938b and U d2c7e5d388 (local commits of
# ../shape-H2-8721dc55a6.diff and ../shape-U-087a3fa4de.diff on eeab6b0037) on blog, redprints-cfp and react-starter-kit, Ruby 4.0.10, interpreter, census-14 heap, each with its
# A/A twin (LABEL2): logging as generated (CENSUS_LOGGING=generated; labels main-gen, L-gen, H2-gen, U-gen), then the
# census default :fatal (main-fat, ...). TREES picks the trees (default main L H2 U; U, added later, ran last: U-gen
# and U-fat after the other six). One census process at a time: runs of the same app copy share its
# database and sessions. Apps set up with:
#   script/census setup --corpus censuslog --ruby 4.0.10 --rails rails/rails@eeab6b0037676b31eac6bb7dc4c74f29ca339033 \
#     --apps blog,redprints-cfp,react-starter-kit
set -u
cd "$(dirname "$0")/../../../.."
export PATH=$HOME/.local/bin:$PATH
. bench/upstream/census14/heap.sh
APPS=${APPS:-blog,redprints-cfp,react-starter-kit}
OUT=${OUT:-.lowrail/private/cpu-census-rf2}
LOG=${LOG:-/tmp/rf2full/census}
mkdir -p $LOG
declare -A RAILS=(
  [main]=rails/rails@eeab6b0037676b31eac6bb7dc4c74f29ca339033
  [L]=$HOME/w/rails-L@c1424a200d3ed8688c9ebe0d6ba28b00ffb23c4d
  [H2]=$HOME/w/rails-H2@8f0cb2938b9b135491a520b707f15c32cea9b6de
  [U]=$HOME/w/rails-U@d2c7e5d388d0a3a5de9a05569d20fb8f57b9775b
)
run() { # LEVEL TREE
  local env=() label=$2-fat
  [ $1 = generated ] && env=(CENSUS_LOGGING=generated) label=$2-gen
  echo "== $label $(date -u +%T)"
  env "${env[@]}" mise exec ruby@4.0.10 -- script/cpu-census run --corpus censuslog --out $OUT --ruby 4.0.10 \
    --label $label --aa --rails ${RAILS[$2]} --apps $APPS --modes interp --jobs 3 > $LOG/$label.log 2>&1
  echo "exit $? $(date -u +%T)"
}
for level in generated fatal; do for t in ${TREES:-main L H2 U}; do run $level $t; done; done
