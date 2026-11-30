#!/usr/bin/env bash
# Census 14 runs, one label at a time on one orb, Ruby 4.0.10, fixed heap.
# Labels: main 439aad5ac9 (c14m/c14m2, a14m/a14m2), census 12's main 088fc0cf61 (c14c12, a14c12).
set -u
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
. bench/upstream/census14/heap.sh
APPS=${APPS:-blog,writebook,codetriage,pingcrm,redprints-cfp,react-starter-kit,casa,hackatime}
MAIN=rails/rails@439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7
C12=rails/rails@088fc0cf61e4ba0c7987decafacc69adb3e22eec
R="mise exec ruby@4.0.10 --"
step() { echo "== $* $(date -u +%T)"; "$@"; echo "exit $? $(date -u +%T)"; }
for phase in ${PHASES:-cpu alloc cpuyjit}; do
case $phase in
cpu)
  step $R script/cpu-census run --ruby 4.0.10 --label c14m --aa --rails $MAIN --apps $APPS --modes interp --jobs ${JOBS:-4}
  step $R script/cpu-census run --ruby 4.0.10 --label c14c12 --rails $C12 --apps $APPS --modes interp --jobs ${JOBS:-4} ;;
alloc)
  step $R script/census run --ruby 4.0.10 --label a14m --aa --rails $MAIN --apps $APPS --modes interp,yjit --jobs ${AJOBS:-4}
  step $R script/census run --ruby 4.0.10 --label a14c12 --rails $C12 --apps $APPS --modes interp,yjit --jobs ${AJOBS:-4} ;;
cpuyjit)
  step $R script/cpu-census run --ruby 4.0.10 --label c14m --aa --rails $MAIN --apps $APPS --modes yjit --jobs ${JOBS:-4}
  step $R script/cpu-census run --ruby 4.0.10 --label c14c12 --rails $C12 --apps $APPS --modes yjit --jobs ${JOBS:-4} ;;
esac
done
echo ALLDONE
sleep infinity
