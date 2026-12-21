#!/bin/bash
# check_prs.sh OUT BRANCH...: merge each PR branch into master in wt-check (no commit), build incrementally, run its tests
export PATH=$HOME/.local/share/mise/installs/ruby/4.0.7/bin:$HOME/.cargo/bin:$PATH
O=$1; shift; mkdir -p $O; cd $HOME/workspace/wt-check
for b in "$@"; do
  t=$(basename $b); L=$O/$t; mkdir -p $L
  git reset -q --hard upstream/master
  git merge -q --no-commit --no-ff origin/$b > $L/merge.log 2>&1 || { echo "[$t] MERGE FAILED"; continue; }
  if make -j8 > $L/build.log 2>&1; then echo "[$t] build ok"; else echo "[$t] BUILD FAILED"; continue; fi
  run_all() { # $1 tag $2 TESTS
    for o in "" "--yjit" "--zjit --zjit-call-threshold=1"; do f=$L/$1-$(echo "x$o" | tr -c 'a-z0-9' _).log; make test-all TESTS="$2" RUN_OPTS="$o" > $f 2>&1; echo "[$t] $1 ${o:-interp}: $(grep -E '^[0-9]+ tests,' $f | tail -1)"; done; }
  btest() { for o in "$@"; do f=$L/btest-$(echo "x$o" | tr -c 'a-z0-9' _).log; make btest RUN_OPTS="$o" > $f 2>&1; echo "[$t] btest ${o:-interp}: $(grep -E 'PASS all|FAIL [0-9]+/' $f | tail -1)"; done; }
  case $t in
    yjit-*) f=$L/test_yjit.log; make test-all TESTS="test/ruby/test_yjit.rb" > $f 2>&1; echo "[$t] test_yjit: $(grep -E '^[0-9]+ tests,' $f | tail -1)"; btest "" "--yjit" "--yjit-call-threshold=1" ;;
    zjit-*) make zjit-test > $L/zjit-test.log 2>&1; echo "[$t] zjit-test: $(grep -E 'Summary \[' $L/zjit-test.log | sed 's/^ *//') $(grep -E '^ +(FAIL|SIGABRT|SIGSEGV|TIMEOUT)' $L/zjit-test.log | tr -s ' ' | tr '\n' ' ')"
            f=$L/cli.log; make test-all TESTS="test/ruby/test_zjit_cli.rb" > $f 2>&1; echo "[$t] cli: $(grep -E '^[0-9]+ tests,' $f | tail -1)"
            btest "" "--zjit --zjit-call-threshold=1" "--zjit --zjit-call-threshold=2" ;;
    backtrace-*) run_all core "test/ruby/test_backtrace.rb test/ruby/test_exception.rb test/ruby/test_rubyoptions.rb"; btest "" ;;
    fix-*) run_all core "test/ruby/test_refinement.rb test/ruby/test_method.rb test/ruby/test_module.rb"; btest "" "--yjit" "--zjit --zjit-call-threshold=1" ;;
  esac
done
git reset -q --hard upstream/master
echo ALL_DONE
