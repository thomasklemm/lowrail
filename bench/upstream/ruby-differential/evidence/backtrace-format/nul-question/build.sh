#!/bin/bash
# build.sh NAME SRC_DIR : configure+make+install to ~/rb/inst/NAME
set -e
name=$1; src=$2
export PATH=$HOME/.local/share/mise/installs/ruby/4.0.9/bin:$PATH
cd "$src"
[ -f configure ] || ./autogen.sh
mkdir -p build && cd build
../configure --prefix=$HOME/rb/inst/$name --disable-install-doc --with-baseruby=$HOME/.local/share/mise/installs/ruby/4.0.9/bin/ruby optflags=-O2 >../../$name.configure.log 2>&1
make -j8 >../../$name.make.log 2>&1
make install-nodoc >../../$name.install.log 2>&1
echo built $name
