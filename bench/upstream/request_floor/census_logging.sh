#!/usr/bin/env bash
# Census workloads with production logging as the apps generate it (CENSUS_LOGGING=generated, labels lgen/lgen2)
# against the census's :fatal (lfat/lfat2), Rails main 8b77cc819b, Ruby 4.0.10, interpreter, fixed heap.
# Apps set up with: script/census setup --corpus censuslog --ruby 4.0.10 --rails 8b77cc819b... --apps APP
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH
. bench/upstream/census14/heap.sh
APPS=${APPS:-blog,redprints-cfp,react-starter-kit}
RAILS=rails/rails@8b77cc819b9cae8474619b499094fe1fe0df9460
OUT=${OUT:-.lowrail/private/cpu-census-logging}
R="mise exec ruby@4.0.10 --"
step() { echo "== $* $(date -u +%T)"; "$@"; echo "exit $? $(date -u +%T)"; }
CENSUS_LOGGING=generated step $R script/cpu-census run --corpus censuslog --out $OUT --ruby 4.0.10 --label lgen --aa --rails $RAILS --apps $APPS --modes ${MODES:-interp} --jobs 3
step $R script/cpu-census run --corpus censuslog --out $OUT --ruby 4.0.10 --label lfat --aa --rails $RAILS --apps $APPS --modes ${MODES:-interp} --jobs 3
