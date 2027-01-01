#!/usr/bin/env bash
# cg.sh OUT BUILDS PATHLENS KINDS DEPTHS RUNS: Callgrind per call, fixed heap, N=300 minus N=100 over 200.
set -euo pipefail
out=$1; builds=$2; lens=$3; kinds=$4; depths=$5; runs=$6
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$out/raw"
# the same script at a path of exactly L bytes, so every build sees the same strings
path_for() { local l=$1 p=/tmp/b
  [ "$l" -gt 12 ] && p=/tmp/$(printf 'd%.0s' $(seq $((l - 11))))
  mkdir -p "$p"; cp "$here/bt50.rb" "$p/bt.rb"; [ ${#p} -eq $((l - 6)) ] || { echo "bad length $l" >&2; exit 1; }
  echo "$p/bt.rb"; }
one() { # build len path kind depth n run
  local f=$out/raw/$1-l$2-$4-d$5-n$6-r$7
  env -u RUBYOPT -u RUBYLIB RUBY_GC_HEAP_INIT_BYTES=33554432 RUBY_GC_HEAP_0_INIT_SLOTS=1000000 \
    RUBY_GC_HEAP_1_INIT_SLOTS=250000 RUBY_GC_HEAP_2_INIT_SLOTS=100000 RUBY_GC_HEAP_3_INIT_SLOTS=20000 \
    RUBY_GC_HEAP_4_INIT_SLOTS=10000 K=$4 D=$5 N=$6 \
    ${VG:-$HOME/rb/vg/bin/valgrind} --tool=callgrind --callgrind-out-file=/dev/null ~/rb/ins/$1/bin/ruby --disable-gems "$3" > $f.log 2>&1
}
export -f one; export out

for l in $lens; do p=$(path_for $l); for b in $builds; do for k in $kinds; do for d in $depths; do
  for r in $(seq $runs); do for n in 100 300; do echo "$b $l $p $k $d $n $r"; done; done; done; done; done; done |
  xargs -P 8 -L 1 bash -c 'one "$@"' _
