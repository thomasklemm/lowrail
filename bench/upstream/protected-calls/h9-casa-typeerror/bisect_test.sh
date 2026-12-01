#!/usr/bin/env bash
# git bisect run script, from the worktree root: incremental release build in ./build, then zsuper_forward.rb with
# --zjit --zjit-call-threshold=2. exit 0 good, 1 bad (TypeError), 125 skip (build failure or other output).
here=$(cd "$(dirname "$0")" && pwd)
base=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin
export PATH=$base:$HOME/.cargo/bin:$PATH
[ -x configure ] || ./autogen.sh > /dev/null 2>&1 || exit 125
mkdir -p build && cd build
[ -f Makefile ] || ../configure --prefix="$HOME/rubies/bisect" --enable-zjit --enable-yjit --disable-install-doc \
  --with-baseruby="$base/ruby" optflags=-O3 > configure.log 2>&1 || exit 125
make -j"$(nproc)" ruby > make.log 2>&1 || exit 125
out=$(./ruby -I../lib -I. -I.ext/common --disable-gems --zjit --zjit-call-threshold=2 "$here/zsuper_forward.rb" 2>&1 | head -1)
echo "$(git rev-parse --short HEAD) $out"
case $out in ok) exit 0 ;; *TypeError*) exit 1 ;; *) exit 125 ;; esac
