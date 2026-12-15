#!/bin/bash
export PATH=$HOME/.local/share/mise/installs/ruby/4.0.7/bin:$HOME/.cargo/bin:$PATH
B=~/build/zs1m; S=../../src/ruby-zs1merge
cd $B
make zjit-bindgen > /tmp/zs1m-bindgen.log 2>&1; (cd ~/src/ruby-zs1merge && git diff --stat -- zjit/src/cruby_bindings.inc.rs | tail -1; echo "[bindgen] exit done")
make zjit-test > /tmp/zs1m-zjit-test.log 2>&1; grep -E "Summary|^\s+(FAIL|SIG[A-Z]+|TIMEOUT) " /tmp/zs1m-zjit-test.log | sort -u
make test-all TESTS="$S/test/ruby/test_zjit_cli.rb" > /tmp/zs1m-cli.log 2>&1; echo "[cli] $(grep 'tests,' /tmp/zs1m-cli.log)"
T="$S/test/ruby/test_method.rb $S/test/ruby/test_alias.rb $S/test/ruby/test_module.rb $S/test/ruby/test_refinement.rb"
for o in "" "--yjit" "--zjit-call-threshold=1"; do f=/tmp/zs1m-core-$(echo "x$o" | tr -c 'a-z0-9' _).log; make test-all TESTS="$T" RUN_OPTS="$o" > $f 2>&1; echo "[core $o] $(grep 'tests,' $f)"; grep -E "^\s+[0-9]+\) (Failure|Error)" -A2 $f | head -12; done
for o in "" "--yjit" "--zjit-call-threshold=1"; do f=/tmp/zs1m-btest-$(echo "x$o" | tr -c 'a-z0-9' _).log; make btest RUN_OPTS="$o" > $f 2>&1; echo "[btest $o] $(tail -1 $f)"; grep -E "^#[0-9]+ .*(FAIL|NG)" $f | head -5; done
R=~/workspace/repo/.amp/in/orb-backup/zs1
for o in "" --yjit --zjit "--zjit --zjit-call-threshold=1"; do echo "[alias $o] $(./ruby --disable-gems $o $R/r9/alias_repro.rb) | lec1 $(./ruby --disable-gems $o $R/r9/mfix/body_repro.rb)"; done
$R/r8/matrix.sh $B/ruby > /tmp/zs1m-matrix.txt 2>&1
diff <(sed 's/[[:space:]]*$//' ~/workspace/repo/bench/upstream/zs1/round8/logs/r8-matrix.txt) <(sed 's/[[:space:]]*$//' /tmp/zs1m-matrix.txt) > /tmp/zs1m-matrix.diff && echo "[matrix] same as round 8" || echo "[matrix] differs, see /tmp/zs1m-matrix.diff"
$R/r7/run_probes.sh $B/ruby > /tmp/zs1m-probes.txt 2>&1; echo "[probes] $(grep -c MATCH /tmp/zs1m-probes.txt) MATCH, $(grep -vc MATCH /tmp/zs1m-probes.txt) other"
echo ALL_DONE
