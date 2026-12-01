#!/usr/bin/env bash
# tests3.sh NAME : all suites of tests.sh and tests2.sh in ~/w/ruby-NAME/build; logs in /tmp/tests/NAME-*.log
n=$1; d=~/w/ruby-$n/build; o=/tmp/tests; mkdir -p $o; cd $d
export PATH=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin:$HOME/.cargo/bin:$PATH
run() { local t=$1; shift; local s=$(date +%s); "$@" > $o/$n-$t.log 2>&1; echo "$n $t exit $? $(( $(date +%s) - s ))s" >> $o/summary.txt; }
run btest make btest
run test-spec make test-spec MSPECOPT="-j"
run test-all make test-all TESTOPTS="-j6 --no-retry"
run test-yjit make test-all TESTS="../test/ruby/test_yjit.rb" RUN_OPTS="--yjit-call-threshold=1"
run zjit-check2 make zjit-check CARGO=cargo ZJIT_TEST_FEATURES=disasm
export RUBY_TESTOPTS='-q --tty=no'
run test-all-zjit make test-all RUN_OPTS="--zjit-call-threshold=1" EXCLUDES=../test/.excludes-zjit TESTOPTS="-j6 --no-retry"
run btest-zjit make btest RUN_OPTS="--zjit-call-threshold=2"
run test-spec-zjit make test-spec SPECOPTS="-T --zjit-call-threshold=2 --repeat 2"
run test-all-yjit make test-all RUN_OPTS="--yjit-call-threshold=1" TESTOPTS="-j6 --no-retry"
run btest-yjit make btest RUN_OPTS="--yjit-call-threshold=1"
echo "$n TESTS3DONE" >> $o/summary.txt
