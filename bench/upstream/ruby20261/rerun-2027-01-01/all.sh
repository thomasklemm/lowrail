#!/usr/bin/env bash
# all.sh OUT: waits for the builds, then Callgrind (8 processes), then every wall set alone on CPU 14.
set -euo pipefail
h=$(cd "$(dirname "$0")" && pwd); out=$1; mkdir -p "$out"
until grep -q 'ALL-BUILT\|FAILED' /tmp/build.log; do sleep 5; done; grep -q ALL-BUILT /tmp/build.log
bash $h/build-nojit.sh > /tmp/nojit.log 2>&1
ruby=$($HOME/.local/bin/mise where ruby@4.0.7)/bin/ruby
all="base-a base-b head-x mast-a mast-b merged oldpat nov-ba nov-hd nojitb nojith rel410"
echo "callgrind main $(date -u +%T)"
bash $h/cg.sh $out/cg-main "$all" "12 140" "caller bt to_s" 50 3
echo "callgrind path sweep $(date -u +%T)"
bash $h/cg.sh $out/cg-paths "base-a base-b oldpat head-x rel410" "12 25 45 60 80 110 140 200" "caller to_s" 50 1
echo "callgrind depth sweep $(date -u +%T)"
bash $h/cg.sh $out/cg-depth "base-a base-b oldpat head-x rel410" "12" "caller bt raise" "10 50 150" 1
VG=/usr/bin/valgrind bash $h/cg.sh $out/cg-stock-vg "base-a base-b head-x" "12 140" "caller bt" 50 1
for d in cg-main cg-paths cg-depth cg-stock-vg; do $ruby $h/ir.rb $out/$d > $out/$d/ir.tsv; done
echo "wall $(date -u +%T)"; sleep 20
probe() { taskset -c 14 $ruby $h/probe.rb 600 > $out/wall/probe-$1.txt; }
mkdir -p $out/wall; probe before
w() { echo "$1 $(date -u +%T)"; bash $h/wall.sh $out/wall "$@"; }
w head-interp 10 "" master=base-a master-aa=base-b branch=head-x
w cur-interp 10 "" master=mast-a master-aa=mast-b merged=merged
w head-yjit 10 --yjit master=base-a master-aa=base-b branch=head-x
w head-zjit 10 --zjit master=base-a master-aa=base-b branch=head-x
w cur-yjit 10 --yjit master=mast-a master-aa=mast-b merged=merged
w cur-zjit 10 --zjit master=mast-a master-aa=mast-b merged=merged
w rel 10 "" 4.0.10=rel410 master=base-a current=mast-a branch=head-x
w gap 10 "" base=base-a november-patch=oldpat head=head-x
w nov 10 "" base=nov-ba base-again=nov-ba november-head=nov-hd
w nojit 10 "" base=nojitb base-again=nojitb head=nojith
t=/tmp/$(printf 'd%.0s' $(seq 90)); mkdir -p $t
TMPDIR=$t w longpath 10 "" master=base-a master-aa=base-b november-patch=oldpat branch=head-x
probe after
echo ALL-MEASURED
