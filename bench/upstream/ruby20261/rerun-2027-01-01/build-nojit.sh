#!/usr/bin/env bash
# build-nojit.sh: merge base and head again with --disable-yjit --disable-zjit, as the November builds.
set -euo pipefail
rb=$HOME/rb; export PATH="$($HOME/.local/bin/mise where ruby@4.0.7)/bin:$HOME/.cargo/bin:$PATH"; unset RUBYOPT
for p in base-a:nojitb head-x:nojith; do s=${p%:*}; n=${p#*:}
  mkdir -p $rb/bld/$n; cd $rb/bld/$n
  { $rb/src/$s/configure --prefix=$rb/ins/$n --disable-yjit --disable-zjit --disable-install-doc; make -j16; make install; } > $rb/$n.log 2>&1
  $rb/ins/$n/bin/ruby -v; done; echo NOJIT-BUILT
