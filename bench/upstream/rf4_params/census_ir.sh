#!/usr/bin/env bash
# Census instructions with production logging as generated (CENSUS_LOGGING=generated) on Rails main 757c5f2e5f
# against the two measurement-only upper bounds from setup.sh, Ruby 4.0.10, interpreter, fixed heap.
# Apps set up first with:
#   script/census setup --corpus censuslog --ruby 4.0.10 --rails rails/rails@757c5f2e5f332f2161b24b681c0dbc3cf74f5117 \
#     --apps blog,redprints-cfp,react-starter-kit
#   script/cpu-census build   (once per orb; /opt/c8-valgrind)
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH CENSUS_LOGGING=generated
. bench/upstream/census14/heap.sh
w=$HOME/w/rf4
APPS=${APPS:-blog,redprints-cfp,react-starter-kit}
OUT=${OUT:-.lowrail/private/cpu-census-rf4}
R="mise exec ruby@4.0.10 --"
step() { echo "== $* $(date -u +%T)"; "$@"; echo "exit $? $(date -u +%T)"; }
run() { step $R script/cpu-census run --corpus censuslog --out $OUT --ruby 4.0.10 --label "$1" --rails "$2" --apps $APPS \
  --modes ${MODES:-interp} --jobs 3 ${3:-}; }
# Bundler clones a local Rails git source in full, which the blob-less $w/rails cannot serve; setup.sh makes
# $w/rails-census.git, a non-partial repo with the two upper-bound commits.
# rf4tail measures base again after the candidates, so drift over the run shows against rf4base.
for l in ${LABELS:-rf4base rf4memo rf4nopost rf4tail}; do
  case $l in
  rf4base) run rf4base rails/rails@757c5f2e5f332f2161b24b681c0dbc3cf74f5117 --aa ;;
  rf4memo) run rf4memo "$w/rails-census.git@$(cat $w/rails-pfmemo.sha)" ;;
  rf4nopost) run rf4nopost "$w/rails-census.git@$(cat $w/rails-nopost.sha)" ;;
  rf4tail) run rf4tail rails/rails@757c5f2e5f332f2161b24b681c0dbc3cf74f5117 ;;
  esac
done
