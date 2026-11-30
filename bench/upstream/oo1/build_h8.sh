#!/usr/bin/env bash
# k0kubun/ruby zjit-headline8 at 58ce40c2ca, release build, for the OO1 protected-send check.
set -euo pipefail
SHA=58ce40c2ca9a23844d4aaaa9ab6b165362dee93f
prefix=$HOME/rubies/h8-${SHA:0:10}
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
d=~/w/ruby-h8
[ -d $d/.git ] || { git init --quiet $d; git -C $d remote add origin https://github.com/k0kubun/ruby; }
git -C $d fetch --quiet --depth 1 origin $SHA
git -C $d checkout --quiet --detach $SHA
cd $d && PATH=$base:$HOME/.cargo/bin:$PATH ./autogen.sh
mkdir -p build && cd build
PATH=$base:$HOME/.cargo/bin:$PATH ../configure --prefix="$prefix" --enable-zjit --enable-yjit --disable-install-doc \
  --with-baseruby="$base/ruby" optflags=-O3 > /tmp/configure-h8.log 2>&1
PATH=$base:$HOME/.cargo/bin:$PATH make -j"$(nproc)" > /tmp/make-h8.log 2>&1
make install > /tmp/install-h8.log 2>&1
"$prefix/bin/ruby" --zjit -v
