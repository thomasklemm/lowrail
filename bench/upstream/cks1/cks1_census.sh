#!/usr/bin/env bash
# CKS1 request-level check: census blog (10 workloads) on base 8b77cc819b (A/A) and head 18cf5776de, Ruby 4.0.10, fixed heap.
set -u
cd /home/user/workspace/repo
. bench/upstream/census14/heap.sh
BASE=/home/user/w/rails-main@8b77cc819b9cae8474619b499094fe1fe0df9460
HEAD=/home/user/w/rails-cks1@18cf5776deec321e787134a6e94231c1d91cab68
R="mise exec ruby@4.0.10 --"
step() { echo "== $* $(date -u +%T)"; "$@"; echo "exit $? $(date -u +%T)"; }
step $R script/census run --ruby 4.0.10 --label cks1-ab --aa --rails $BASE --apps blog --modes interp,yjit
step $R script/census run --ruby 4.0.10 --label cks1-ah --rails $HEAD --apps blog --modes interp,yjit
step $R script/cpu-census run --ruby 4.0.10 --label cks1-cb --aa --rails $BASE --apps blog --modes interp,yjit
step $R script/cpu-census run --ruby 4.0.10 --label cks1-ch --rails $HEAD --apps blog --modes interp,yjit
echo ALLDONE
