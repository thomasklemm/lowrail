#!/usr/bin/env bash
# Whole-request Callgrind for OO1 (supporting the wall cohort): writebook GET books on CPU 14, blog GET article on
# CPU 15, each on its own copy of the census app (the wall lanes use the others), Rails main against the branch, 4.0.10 no JIT and YJIT, then master 0d399335b7 ZJIT.
out=$1
[ -e "$out" ] && exec sleep infinity # a service restart after the run must not rerun it
root=$(cd "$(dirname "$0")/../../.." && pwd)
r4=$("$HOME/.local/bin/mise" where ruby@4.0.10)/bin/ruby
rm=$HOME/rubies/master-0d399335b7/bin/ruby
mkdir -p "$out"
cg() { # CPU CORPUS APP WORKLOAD RUBY MODES NAME
  OO1_CORPUS=$2 OO1_APP=$3 OO1_ONLY=$4 taskset -c "$1" "$r4" "$root/script/upstream-bench" --out "$out/$7" \
    --base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 --gems "" --ruby "$5" --modes "$6" -n 10 --warmup 100 \
    --valgrind ~/w/valgrind-brk512 --names main,branch "$root/bench/upstream/oo1/oo1_requests.rb" > "$out/$7.log" 2>&1
  echo "$(date -u +%T) $7 exit $?" >> "$out/runs.log"
}
{ cg 14 census-oo1c writebook "GET books" "$r4" interp,yjit writebook-4.0.10; cg 14 census-oo1zc writebook "GET books" "$rm" zjit writebook-master; } &
{ cg 15 census-oo1c blog "GET article" "$r4" interp,yjit blog-4.0.10; cg 15 census-oo1zc blog "GET article" "$rm" zjit blog-master; } &
wait
echo CGDONE >> "$out/runs.log"
exec sleep infinity
