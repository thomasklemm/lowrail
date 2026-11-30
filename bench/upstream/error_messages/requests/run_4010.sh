#!/usr/bin/env bash
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
. bench/upstream/census14/heap.sh
APPS=blog,redprints-cfp,pingcrm,react-starter-kit,hackatime
ONLY="POST article invalid (422),POST proposal invalid (Inertia errors),POST contact invalid (Inertia errors),PATCH profile invalid (Inertia errors),PATCH username invalid (Inertia 422)"
R="mise exec ruby@4.0.10 --"
step() { echo "== $* $(date -u +%T)"; "$@"; echo "exit $? $(date -u +%T)"; }
step $R script/cpu-census run --corpus censusb --ruby 4.0.10 --label em1m --aa --rails /home/user/w/rails@8b77cc819b9cae8474619b499094fe1fe0df9460 --apps $APPS --modes interp,yjit --jobs 5 --only "$ONLY"
step $R script/cpu-census run --corpus censusb --ruby 4.0.10 --label em1b --rails /home/user/w/rails@033a4e7f27094c08631deb71f1cca780bb61de8a --apps $APPS --modes interp,yjit --jobs 5 --only "$ONLY"
step $R script/census run --corpus censusb --ruby 4.0.10 --label em1am --aa --rails /home/user/w/rails@8b77cc819b9cae8474619b499094fe1fe0df9460 --apps $APPS --modes interp,yjit --jobs 5 --only "$ONLY"
step $R script/census run --corpus censusb --ruby 4.0.10 --label em1ab --rails /home/user/w/rails@033a4e7f27094c08631deb71f1cca780bb61de8a --apps $APPS --modes interp,yjit --jobs 5 --only "$ONLY"
echo REQDONE
