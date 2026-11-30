#!/usr/bin/env bash
# Ruby 4.0.10 with ZJIT (mise's 4.0.10 is built without it): its revision a704b7cd95, release build like the master pin.
set -euo pipefail
prefix=$HOME/rubies/4.0.10-zjit
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
d=~/w/ruby-4010
[ -d $d/.git ] || { git init --quiet $d; git -C $d remote add origin https://github.com/ruby/ruby; }
git -C $d fetch --quiet --depth 1 origin a704b7cd95a42cc0cf5f307137bf3aac0285b915 # 4.0.10 RUBY_REVISION
git -C $d checkout --quiet --detach a704b7cd95a42cc0cf5f307137bf3aac0285b915
cd $d && PATH=$base:$HOME/.cargo/bin:$PATH ./autogen.sh
mkdir -p build && cd build
PATH=$base:$HOME/.cargo/bin:$PATH ../configure --prefix="$prefix" --enable-zjit --enable-yjit --disable-install-doc \
  --with-baseruby="$base/ruby" optflags=-O3 > /tmp/configure-4010.log 2>&1
PATH=$base:$HOME/.cargo/bin:$PATH make -j"$(nproc)" > /tmp/make-4010.log 2>&1
make install > /tmp/install-4010.log 2>&1
"$prefix/bin/ruby" --zjit -v
