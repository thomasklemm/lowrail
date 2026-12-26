#!/bin/bash
# runt.sh TREE ADAPTER: targeted cases
export PATH=$HOME/.local/share/mise/installs/ruby/4.1.0/bin:$PATH BUNDLE_PATH=$HOME/src/bundle41
cd ~/src/assoc; mkdir -p out
for d in lowrail_assoc_$1_targeted; do createdb $d </dev/null 2>/dev/null; mysql -e "create database if not exists $d" 2>/dev/null; done
TREE=$1 BUNDLE_GEMFILE=$PWD/$1/Gemfile bundle exec ruby ~/workspace/repo/fixtures/corpus/rails-82-diff/assoc/targeted.rb $2 out/t-$1-$2
