#!/usr/bin/env bash
# variants.sh OUT: harness shapes that could add the constant ~29k instructions of the PR body's absolute counts.
set -euo pipefail
h=$(cd "$(dirname "$0")" && pwd); out=$1; mkdir -p $out /tmp/v
cat > /tmp/v/a.rb <<'R'
GC.disable if ENV["GCOFF"]=="1"
n=ENV["N"].to_i
case ENV["V"]
when "plain"   # recursion without a block, call at the bottom
  define_singleton_method(:x){}; def deep(d,n)= d.zero? ? n.times { caller } : deep(d-1,n); deep(50,n)
when "each"    # the whole 50-frame recursion is inside each measured call
  def deep(d,&b)= d.zero? ? b.call : deep(d-1,&b); n.times { deep(50) { caller } }
when "eachplain"
  def deep(d)= d.zero? ? caller : deep(d-1); n.times { deep(50) }
when "gems" # same as bt50.rb
  def deep(d,&b)= d.zero? ? b.call : deep(d-1,&b); deep(50) { n.times { caller } }
end
R
run() { env -u RUBYOPT RUBY_GC_HEAP_INIT_BYTES=33554432 GCOFF=$3 V=$2 N=$4 $HOME/rb/vg/bin/valgrind --tool=callgrind --callgrind-out-file=/dev/null \
  $HOME/rb/ins/$1/bin/ruby --disable-gems /tmp/v/a.rb > $out/$1-$2-gc$3-n$4.log 2>&1; }
export -f run; export out
for b in base-a head-x; do for v in plain each eachplain gems; do for g in 0 1; do for n in 100 300; do echo $b $v $g $n; done; done; done; done |
  xargs -P 8 -L 1 bash -c 'run "$@"' _
for b in base-a head-x; do for v in plain each eachplain gems; do for g in 0 1; do
  i() { grep -oP 'Collected : \K\d+' $out/$b-$v-gc$g-n$1.log; }
  echo "$b $v GC.disable=$g $((($(i 300)-$(i 100))/200))"; done; done; done
