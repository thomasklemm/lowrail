#!/usr/bin/env bash
# request_ir.sh OUT RAILS_SHA VALGRIND_PREFIX CGEXT_DIR NAME=I18N_SHA...: blog requests on each i18n commit, YJIT, objects
# and Callgrind instructions per request. The first NAME is the base and runs again as base2 (A/A).
# The census copy must hold a Gemfile variant per commit: script/census run --label X --rails SHA --gem i18n=PATH@SHA --apps blog
set -euo pipefail
out=$1 rails=$2 vg=$3 cgext=$4; shift 4
root=$(cd "$(dirname "$0")/../../.." && pwd)
bin=${RUBY_BIN:-$HOME/.local/share/mise/installs/ruby/4.1.0/bin}
mkdir -p "$out/home"
cd "$root/.corpus/census-blog"
base=$1
i=0
for spec in "$@" "base2=${base#*=}"; do
  name=${spec%%=*} sha=${spec#*=}
  gemfile=$(ls "$PWD"/Gemfile.census-"${rails:0:12}"-i18n-"${sha:0:12}"-ruby-* | grep -v lock)
  i=$((i + 1))
  for workload in "POST article invalid (422)" "GET article edit" "GET articles"; do
    slug=$(tr -cs 'a-zA-Z0-9' _ <<< "$workload")
    envs=(env -i HOME="$out/home" LANG=C.UTF-8 PATH="$bin:/usr/bin:/bin" BUNDLE_GEMFILE="$gemfile" BUNDLE_FROZEN=true RUBY_YJIT_ENABLE=0
      CENSUS_RAILS_SHA="$rails" CENSUS_MODE=yjit RUBY_GC_HEAP_INIT_BYTES=33554432 CENSUS_WARMUP=100 CENSUS_CG_CYCLES=20
      DISABLE_DATABASE_ENVIRONMENT_CHECK=1 RUBYLIB="$cgext")
    "${envs[@]}" bundle exec ruby --yjit "$root/bench/upstream/slim_i18n/request_ir.rb" objects blog "$workload" "$out/$name-$slug.objects.json"
    "${envs[@]}" bundle exec "$vg/bin/valgrind" --tool=callgrind --instr-atstart=no --smc-check=all-non-file --callgrind-out-file="$out/$name-$slug.cg.%p" \
      "$bin/ruby" --yjit "$root/bench/upstream/slim_i18n/request_ir.rb" callgrind blog "$workload" "$out/$name-$slug.ir.json" > "$out/$name-$slug.log" 2>&1
  done
done
