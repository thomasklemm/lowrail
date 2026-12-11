#!/bin/bash
export PATH=$HOME/.local/share/mise/installs/ruby/4.0.7/bin:$HOME/.cargo/bin:$PATH
B=~/build/mfix; S=~/src/ruby-mfix; M=~/workspace/repo/.amp/in/orb-backup/zs1/r9/mfix
cd $B
T=../../src/ruby-mfix/test/ruby/test_alias.rb
run_alias() { for o in "" "--yjit" "--zjit" "--zjit-call-threshold=1"; do make test-all TESTS="$T" RUN_OPTS="$o" 2>&1 | grep -E "^  [0-9]+\) Failure|tests,|Expected|Actual|<\[" | sed "s/^/[$1 $o] /"; done; for o in "" "--yjit" "--zjit" "--zjit --zjit-call-threshold=1"; do echo "[$1 $o] repro: $(./ruby --disable-gems $o $M/body_repro.rb)"; done; }
run_alias after
cp $S/vm_method.c /tmp/mfix-vm_method.c.keep
sed -i '/if (rb_id_table_lookup(mtbl, mid, &data)) old_me = (rb_method_entry_t \*)data;/d' $S/vm_method.c
(cd $S && git diff --stat -- vm_method.c)
make -j2 > /tmp/mfix-mut-build.log 2>&1 || echo MUT_BUILD_FAIL
run_alias before
cp /tmp/mfix-vm_method.c.keep $S/vm_method.c
make -j2 > /tmp/mfix-rebuild.log 2>&1 && echo RESTORED
TS="../../src/ruby-mfix/test/ruby/test_alias.rb ../../src/ruby-mfix/test/ruby/test_method.rb ../../src/ruby-mfix/test/ruby/test_module.rb ../../src/ruby-mfix/test/ruby/test_refinement.rb ../../src/ruby-mfix/test/ruby/test_class.rb ../../src/ruby-mfix/test/ruby/test_box.rb"
for o in "" "--yjit" "--zjit-call-threshold=1"; do make test-all TESTS="$TS" RUN_OPTS="$o" > /tmp/mfix-core-$(echo "x$o" | tr -c 'a-z0-9' _).log 2>&1; echo "[core $o] $(grep -E 'tests,' /tmp/mfix-core-$(echo "x$o" | tr -c 'a-z0-9' _).log)"; done
make btest > /tmp/mfix-btest.log 2>&1; echo "[btest] $(tail -1 /tmp/mfix-btest.log)"
make btest RUN_OPTS="--yjit" > /tmp/mfix-btest-yjit.log 2>&1; echo "[btest yjit] $(tail -1 /tmp/mfix-btest-yjit.log)"
make btest RUN_OPTS="--zjit-call-threshold=1" > /tmp/mfix-btest-t1.log 2>&1; echo "[btest t1] $(tail -1 /tmp/mfix-btest-t1.log)"
echo ALL_DONE
