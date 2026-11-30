#!/usr/bin/env bash
# CKS1 Callgrind/objects runs: A = Ruby 4.0.10 interp+YJIT, B = master 0d399335b7 ZJIT (in parallel; instruction counts).
cd /home/user/workspace/repo
G=activesupport,activemodel,actionview,actionpack,railties
case $1 in
A) mise exec ruby@4.0.10 -- script/upstream-bench --out bench/upstream/cks1/body/CKS1 --base ~/w/rails-main --candidate ~/w/rails-cks1 \
     --gems $G --ruby 4.0.10 --valgrind ~/w/valgrind-brk512 --modes interp,yjit -n 500 --warmup 500 --names main,branch \
     bench/upstream/cks1/cks1_body.rb ;;
B) mise exec ruby@4.0.10 -- script/upstream-bench --out bench/upstream/cks1/body/CKS1-zjit --base ~/w/rails-main --candidate ~/w/rails-cks1 \
     --gems $G --ruby ~/rubies/master-0d399335b7/bin/ruby --valgrind ~/w/valgrind-brk512 --modes zjit -n 500 --warmup 500 --names main,branch \
     bench/upstream/cks1/cks1_body.rb ;;
C) mise exec ruby@4.0.10 -- script/upstream-bench --out bench/upstream/cks1/body/CKS1-jar --base ~/w/rails-main --candidate ~/w/rails-cks1 \
     --gems $G --ruby 4.0.10 --valgrind ~/w/valgrind-brk512 --modes interp,yjit --names main,branch \
     bench/upstream/cks1/cks1_jar_body.rb ;;
D) mise exec ruby@4.0.10 -- script/upstream-bench --out bench/upstream/cks1/body/CKS1-jar-zjit --base ~/w/rails-main --candidate ~/w/rails-cks1 \
     --gems $G --ruby ~/rubies/master-0d399335b7/bin/ruby --valgrind ~/w/valgrind-brk512 --modes zjit --names main,branch \
     bench/upstream/cks1/cks1_jar_body.rb ;;
W) mise exec ruby@4.0.10 -- script/upstream-bench --out bench/upstream/cks1/body/CKS1-jar-wall-yjit --base ~/w/rails-main --candidate ~/w/rails-cks1 \
     --gems $G --ruby 4.0.10 --modes "" --wall 30 --wall-mode yjit --names main,branch bench/upstream/cks1/cks1_jar_body.rb
   mise exec ruby@4.0.10 -- script/upstream-bench --out bench/upstream/cks1/body/CKS1-jar-wall-zjit --base ~/w/rails-main --candidate ~/w/rails-cks1 \
     --gems $G --ruby ~/rubies/master-0d399335b7/bin/ruby --modes "" --wall 30 --wall-mode zjit --names main,branch bench/upstream/cks1/cks1_jar_body.rb ;;
esac
echo "EXIT $?"
