#!/usr/bin/env bash
# build.sh SRC PREFIX : release build with YJIT+ZJIT, same flags as ../interp/build.sh
set -euo pipefail
src=$1; prefix=$2
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
export PATH=$base:$HOME/.cargo/bin:$PATH
cd "$src"; [ -x configure ] || ./autogen.sh
mkdir -p build && cd build
[ -f Makefile ] || ../configure --prefix="$prefix" --enable-zjit --enable-yjit --disable-install-doc --with-baseruby="$base/ruby" optflags=-O3 > configure.log 2>&1
make -j"${JOBS:-$(nproc)}" > make.log 2>&1
make install > install.log 2>&1
"$prefix/bin/ruby" --zjit -v
