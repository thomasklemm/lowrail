#!/usr/bin/env bash
# install.sh BUILD BENCH... : serial bundle install of each benchmark's Gemfile into ~/w/rb-BUILD's own gem dir.
set -uo pipefail
build=$1; shift
rb=${RUBY_BENCH_DIR:-$HOME/w/ruby-bench}
export PATH=$HOME/w/rb-$build/bin:$PATH
unset RUBYOPT BUNDLE_GEMFILE
for b in "$@"; do
  (cd "$rb/benchmarks/$b" && { bundle check > /dev/null 2>&1 || bundle install --jobs 8 --quiet; }) && echo "ok $build $b" || echo "FAIL $build $b"
done
