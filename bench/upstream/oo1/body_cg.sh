#!/usr/bin/env bash
# OO1 body Callgrind: 4.0.10 interp + YJIT, then master 0d399335b7 ZJIT (and interp/YJIT on that build), pinned to CPU 14.
cd /home/user/workspace/repo
r4=$(~/.local/bin/mise where ruby@4.0.10)/bin/ruby
taskset -c 14 $r4 script/upstream-bench --out bench/upstream/oo1/body/cg-4.0.10 --base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 \
  --gems activesupport --ruby $r4 --valgrind ~/w/valgrind-brk512 --modes interp,yjit --names main,branch bench/upstream/oo1/oo1_body.rb
echo "4010 exit $?"
taskset -c 14 $r4 script/upstream-bench --out bench/upstream/oo1/body/cg-master-0d399335b7 --base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 \
  --gems activesupport --ruby ~/rubies/master-0d399335b7/bin/ruby --valgrind ~/w/valgrind-brk512 --modes interp,yjit,zjit --names main,branch bench/upstream/oo1/oo1_body.rb
echo "master exit $?"
taskset -c 14 $r4 script/upstream-bench --out bench/upstream/oo1/body/cg-h8-58ce40c2ca --base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 \
  --gems activesupport --ruby ~/rubies/h8-58ce40c2ca/bin/ruby --valgrind ~/w/valgrind-brk512 --modes zjit --names main,branch bench/upstream/oo1/oo1_body.rb
echo "h8 exit $?"
