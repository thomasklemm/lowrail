#!/bin/bash
# Build ZS1's head with the revert (ce486895e1) applied to ~/src/ruby's working tree, test, then restore.
export PATH=$HOME/.local/share/mise/installs/ruby/4.0.7/bin:$HOME/.cargo/bin:$PATH
cd ~/src/ruby && [ "$(git rev-parse HEAD)" = c2b4f120d14825bea078d8f04682bfc33c98a570 ] || { echo WRONG_HEAD; exit 1; }
git diff --quiet || { echo DIRTY; exit 1; }
git diff c2b4f120d1 ce486895e1 | git apply && git diff --stat
cd ~/build/zs1 && make -j2 > /tmp/rev-build.log 2>&1 || { echo BUILD_FAIL; }
make zjit-test > /tmp/rev-zjit-test.log 2>&1; grep -E "Summary|^\s+(FAIL|SIG[A-Z]+) " /tmp/rev-zjit-test.log | sort -u
make test-all TESTS="../../src/ruby/test/ruby/test_zjit_cli.rb" > /tmp/rev-cli.log 2>&1; echo "[cli] $(grep 'tests,' /tmp/rev-cli.log)"
T="../../src/ruby/test/ruby/test_method.rb ../../src/ruby/test/ruby/test_alias.rb ../../src/ruby/test/ruby/test_module.rb ../../src/ruby/test/ruby/test_refinement.rb"
for o in "" "--yjit" "--zjit-call-threshold=1"; do make test-all TESTS="$T" RUN_OPTS="$o" > /tmp/rev-core.log 2>&1; echo "[core $o] $(grep 'tests,' /tmp/rev-core.log)"; done
make btest RUN_OPTS="--zjit-call-threshold=1" > /tmp/rev-btest-t1.log 2>&1; echo "[btest t1] $(tail -1 /tmp/rev-btest-t1.log)"
make btest RUN_OPTS="--zjit-call-threshold=2" > /tmp/rev-btest-t2.log 2>&1; echo "[btest t2] $(tail -1 /tmp/rev-btest-t2.log)"
~/workspace/repo/.amp/in/orb-backup/zs1/r8/matrix.sh ~/build/zs1/ruby > /tmp/rev-matrix.txt 2>&1
diff <(sed 's/[[:space:]]*$//' ~/workspace/repo/bench/upstream/zs1/round8/logs/r8-matrix.txt) <(sed 's/[[:space:]]*$//' /tmp/rev-matrix.txt) && echo MATRIX_SAME
~/workspace/repo/.amp/in/orb-backup/zs1/r7/run_probes.sh ~/build/zs1/ruby > /tmp/rev-probes.txt 2>&1; echo "[probes] $(grep -c MATCH /tmp/rev-probes.txt) MATCH, $(grep -vc MATCH /tmp/rev-probes.txt) other"
for o in "" --yjit --zjit "--zjit --zjit-call-threshold=1"; do echo "[sol alias repro $o] $(./ruby --disable-gems $o ~/workspace/repo/.amp/in/orb-backup/zs1/r9/alias_repro.rb)"; done
cd ~/src/ruby && git checkout -- . && git status --short && cd ~/build/zs1 && make -j2 > /tmp/rev-restore.log 2>&1 && echo RESTORED
