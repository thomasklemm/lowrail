#!/usr/bin/env bash
# Callgrind Ir of the invalid-form workloads alone under ZJIT on Ruby master 0d399335b7: script/cpu-census (GC off in
# the window, JIT-flat gate) on the censusbz copies, main twice (A/A) and the head.
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
. bench/upstream/census14/heap.sh
APPS=blog,redprints-cfp,react-starter-kit
ONLY="POST article invalid (422),POST proposal invalid (Inertia errors),PATCH profile invalid (Inertia errors)"
R="mise exec ruby@4.0.10 --"
step() { echo "== $* $(date -u +%T)"; "$@"; echo "exit $? $(date -u +%T)"; }
step $R script/cpu-census run --corpus censusbz --ruby $HOME/rubies/master-0d399335b7/bin --label em1zcm --aa --rails /home/user/w/rails@8b77cc819b9cae8474619b499094fe1fe0df9460 --apps $APPS --modes zjit --jobs 3 --only "$ONLY"
step $R script/cpu-census run --corpus censusbz --ruby $HOME/rubies/master-0d399335b7/bin --label em1zcb --rails /home/user/w/rails@c2b3e2a97002315f2eb96e0a16ef1b1b7f9e7ed1 --apps $APPS --modes zjit --jobs 3 --only "$ONLY"
echo ZCPUDONE
