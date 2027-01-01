#!/usr/bin/env bash
# Build the merge base twice (master, aa; separate trees) and the PR head with the same flags, one after the other.
set -euo pipefail
export PATH="$HOME/.cargo/bin:$HOME/.local/share/mise/installs/ruby/4.0.7/bin:$PATH"
unset RUBYOPT
for name in master aa head; do
  cd "$HOME/src/$name"
  ./autogen.sh
  ./configure --prefix="$HOME/rb/$name" --enable-zjit --disable-yjit --disable-install-doc
  make -j16
  make install
  "$HOME/rb/$name/bin/ruby" --zjit -v
done
echo ALLDONE
