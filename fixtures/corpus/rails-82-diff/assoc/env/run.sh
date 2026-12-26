#!/bin/bash
# run.sh TREE ADAPTER [CONFIG]
export PATH=$HOME/.local/share/mise/installs/ruby/4.1.0/bin:$PATH BUNDLE_PATH=$HOME/src/bundle41
cd ~/src/assoc; mkdir -p out
H=${H:-~/workspace/repo/fixtures/corpus/rails-82-diff/assoc/harness.rb}
TREE=$1 BUNDLE_GEMFILE=$PWD/$1/Gemfile bundle exec ruby $H $2 out/$1-$2-${3:-default} ${3:-default}
