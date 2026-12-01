#!/usr/bin/env bash
# RF2 full run, wall cohorts: rf2_floor.rb (GET /ok, GET /items/42), base main (~/w/floor-main[-fatal]) against a
# shape (~/w/floor-SHAPE[-fatal]; S = the stack head 3d33163260), 30 rounds, warm-up 1000, core 2, one cohort at a
# time with nothing else on the orb, GC off in the windows (the tool's default).
# MODE=zjit (default): master 0d399335b7; MODE=yjit: 4.0.10. LEVELS: "gen fatal" (default) or a subset. WARMUP
# (default 1000; the YJIT rerun in wall-yjit-w3000 used 3000), OUT (default /tmp/rf2full/wall).
#   MODE=zjit LEVELS="gen fatal" bench/upstream/rf2/full/run_wall.sh S [L H2]
set -u
cd "$(dirname "$0")/../../../.."
export PATH=$HOME/.local/bin:$PATH
OUT=${OUT:-/tmp/rf2full/wall}
MODE=${MODE:-zjit}
ruby=$HOME/rubies/master-0d399335b7/bin/ruby; [ $MODE = yjit ] && ruby=4.0.10
mkdir -p $OUT
lscpu | grep 'Model name' > $OUT/lscpu.txt
for shape in "$@"; do
  for level in ${LEVELS:-gen fatal}; do
    v=; [ $level = fatal ] && v=-fatal
    name=$shape-floor-$level-$MODE
    echo "== $name $(date -u +%T)"
    mise exec ruby@4.0.10 -- script/upstream-bench --gems '' --modes '' --wall 30 --wall-mode $MODE --warmup ${WARMUP:-1000} --core 2 \
      --names main,$shape --ruby $ruby --base $HOME/w/floor-main$v --candidate $HOME/w/floor-$shape$v \
      --out $OUT/$name bench/upstream/rf2/rf2_floor.rb > $OUT/$name.log 2>&1
    echo "exit $? $(date -u +%T)"
  done
done
