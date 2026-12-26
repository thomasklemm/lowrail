#!/bin/bash
# bis.sh CHECK.rb [ADAPTER]: run a check with main's bundle against ~/src/assoc-bis's libraries. 0 OLD, 1 NEW, 125 skip
export PATH=$HOME/.local/share/mise/installs/ruby/4.1.0/bin:$PATH BUNDLE_PATH=$HOME/src/bundle41 BUNDLE_GEMFILE=$HOME/src/assoc/bis/Gemfile
W=$HOME/src/assoc-bis
out=$(cd $HOME/src/assoc && timeout 120 bundle exec ruby -I$W/activesupport/lib -I$W/activemodel/lib -I$W/activerecord/lib "$1" ${2:-sqlite} 2>&1 | tail -1)
case "$out" in OLD*) exit 0;; NEW*) exit 1;; *) echo "skip: $out" >&2; exit 125;; esac
