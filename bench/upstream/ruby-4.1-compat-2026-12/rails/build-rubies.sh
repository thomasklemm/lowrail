#!/usr/bin/env bash
# Builds Ruby master (pinned) and 4.1.0-preview2 with YJIT+ZJIT into ~/rubies/NAME.
set -euo pipefail
export PATH=$HOME/.local/share/mise/installs/ruby/4.0.10/bin:$HOME/.cargo/bin:$PATH
src=$HOME/src/ruby
[ -d $src ] || git clone --quiet --filter=blob:none https://github.com/ruby/ruby $src
build() { name=$1 rev=$2
  wt=$HOME/src/ruby-$name
  [ -d $wt ] || git -C $src worktree add --quiet --detach $wt $rev
  cd $wt; ./autogen.sh >/dev/null
  mkdir -p build; cd build
  ../configure --prefix=$HOME/rubies/$name --enable-yjit --enable-zjit --disable-install-doc >/dev/null
  make -j8 >/dev/null 2>&1 && make install >/dev/null 2>&1
  $HOME/rubies/$name/bin/ruby -v
}
build master cfdfa07f787008ee7bcba53d7532694a820d2c56 > $HOME/src/logs/build-master.log 2>&1 &
build preview2 30054fe83a46d4a413cff6267e25360513a45a3f > $HOME/src/logs/build-preview2.log 2>&1 &
wait
cat $HOME/src/logs/build-*.log
