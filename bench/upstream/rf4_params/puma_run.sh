#!/usr/bin/env bash
# The three Puma request cohorts at once on disjoint physical cores (server/client 2/4, 6/8, 10/12; their SMT
# siblings and cores 0, 7 left idle): interpreter and YJIT on Ruby 4.0.10, ZJIT on master 0d399335b7.
#   bench/upstream/rf4_params/puma_run.sh [ROUNDS]
set -u
here=$(cd "$(dirname "$0")" && pwd)
export PATH=$HOME/.local/bin:$PATH
r4=$(mise where ruby@4.0.10)/bin/ruby
master=$HOME/rubies/master-0d399335b7/bin/ruby
app=$HOME/w/rf4/floorapp
v=rails,rails-pfmemo,rails-nopost
# JIT cohorts warm up with 20000 requests: with the default 4000, ZJIT compiled again in timed windows 2 and 17 of
# every process (about 8k and 14k requests in) and YJIT 8 blocks in a random late window.
cohort() { # NAME RUBY FLAGS SERVER CLIENT WARM
  "$r4" "$here/puma_cohort.rb" --out "$here/puma-$1" --ruby "$2" --flags "$3" --app "$app" --variants $v \
    --rounds "${ROUNDS:-20}" --server-core "$4" --client-core "$5" --warm "$6" > "/tmp/rf4-puma-$1.log" 2>&1
  echo "puma-$1 exit $?"
}
for m in ${MODES:-interp zjit yjit}; do
  case $m in
  interp) cohort interp "$r4" "" 2 4 4000 & ;;
  zjit) cohort zjit "$master" "--zjit" 6 8 20000 & ;;
  yjit) cohort yjit "$r4" "--yjit" 10 12 20000 & ;;
  esac
done
wait
