#!/usr/bin/env bash
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
export RUBY_GC_HEAP_INIT_BYTES=33554432
export CGEXT=$HOME/w/cgext-master-0d399335b7 VALGRIND_PREFIX=$HOME/w/valgrind-brk512
export CENSUS_WARMUP=60 CENSUS_CG_CYCLES=2 CENSUS_CG_MIN_WINDOWS=15 CENSUS_CG_MAX_WINDOWS=15 CENSUS_CG_ATTEMPTS=1
Z="--zjit-exec-mem-size=512 --zjit-mem-size=1024"
APPS=blog,redprints-cfp,react-starter-kit
ONLY="POST article invalid (422),POST proposal invalid (Inertia errors),PATCH profile invalid (Inertia errors)"
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
for spec in em1zm:8b77cc819b9cae8474619b499094fe1fe0df9460 em1zm2:8b77cc819b9cae8474619b499094fe1fe0df9460 em1zb:033a4e7f27094c08631deb71f1cca780bb61de8a; do
  label=${spec%%:*} sha=${spec##*:}
  echo "== $label $(date -u +%T)"
  PATH=$base:$PATH script/census run --label $label --corpus censusbz --ruby ~/rubies/master-0d399335b7/bin --rails /home/user/w/rails@$sha \
    --modes zjit --apps $APPS --callgrind="$Z" --jobs 3 --only "$ONLY"
  echo "exit $? $(date -u +%T)"
done
echo ZDONE
