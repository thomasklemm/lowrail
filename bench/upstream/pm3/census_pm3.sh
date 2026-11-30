#!/usr/bin/env bash
# PM3 (5e9d73deca on 8b77cc819b) against main 8b77cc819b on the census workloads with logging as generated
# (CENSUS_LOGGING=generated), Ruby 4.0.10, interpreter, census 14 heap; both sides with their A/A twin, run together.
# The first pair (pm3gen/pm3gen2 against request_floor's lgen/lgen2) failed PM3's own A/A on Blog and react-starter-kit
# (pm3gen ~1% high, mailers included); this block (lgenb/lgenb2, pm3genb/pm3genb2) replaces it.
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH
. bench/upstream/census14/heap.sh
APPS=${APPS:-blog,redprints-cfp,react-starter-kit}
OUT=${OUT:-.lowrail/private/cpu-census-logging}
run() { CENSUS_LOGGING=generated mise exec ruby@4.0.10 -- script/cpu-census run --corpus censuslog --out $OUT --ruby 4.0.10 \
  --label $1 --aa --rails $2 --apps $APPS --modes interp --jobs 3; }
run lgenb rails/rails@8b77cc819b9cae8474619b499094fe1fe0df9460 > /tmp/pm3/census-lgenb.log 2>&1 &
run pm3genb /home/user/w/rails-pm3@5e9d73decadf6bb2fe1dcc74eabae847dc8720a0 > /tmp/pm3/census-pm3genb.log 2>&1 &
wait
