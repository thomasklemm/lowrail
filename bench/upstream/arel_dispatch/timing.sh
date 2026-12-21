#!/usr/bin/env bash
set -euo pipefail
s=$PWD/.amp/in/orb-backup
here=bench/upstream/arel_dispatch
source bench/upstream/census14/heap.sh
export PATH=$s/pin/bin:$PATH TRACE=$s/raw/casa.json RAILS_TREE=$s/rails
export PAGES='GET casa case edit,GET supervisors'
mkdir "$s/raw/wall"
for run in interpreter1 zjit1 yjit1 yjit2 zjit2 interpreter2; do
  taskset -c 2 ruby "$here/app.rb" casa "${run%?}" wall.rb "$s/raw/wall/$run.json"
done
for pair in pin-zjit master-zjit pin-yjit pin-interp; do
  script/upstream-bench --ruby "$s/${pair%-*}/bin/ruby" --base "$s/rails" --candidate "$s/empty" --gems '' \
    --modes '' --wall 30 --wall-mode "${pair#*-}" --wall-windows 10 --wall-ms 6 --core 2 --warmup 150 \
    --out "$s/raw/$pair" "$here/replay.rb"
done
