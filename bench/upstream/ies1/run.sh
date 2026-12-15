#!/usr/bin/env bash
set -euo pipefail

# From the repo root: run.sh RAILS RUBY VALGRIND_PREFIX OUTPUT
export IES_RAILS=$(realpath "$1")
scratch=$PWD/.amp/in/orb-backup
cc -shared -fPIC -O2 -o "$scratch/ies-fixrand.so" bench/upstream/ruby_bench_round4/fixrand/fixrand.c -ldl
script/upstream-bench --base "$IES_RAILS" --candidate "$IES_RAILS/activesupport" --gems "" \
  --ruby "$2" --valgrind "$3" --out "$4" --modes interp,yjit,zjit --names Main,Control \
  --preload "$scratch/ies-fixrand.so" bench/upstream/ies1/price.rb
