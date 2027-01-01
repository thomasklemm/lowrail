#!/usr/bin/env bash
# percall.sh RAILS_TREE OUT.json [interp|yjit]   Options as environment variables; see percall.rb.
# One Gemfile without Rails serves every tree, so a bisect step needs no bundle.
set -eu
tree=$(realpath "$1") out=$(realpath -m "$2") mode=${3:-interp}
here=$(cd "$(dirname "$0")" && pwd)
work=${PERCALL_WORK:-$HOME/percall}
bin=$("$HOME/.local/bin/mise" where ruby@4.1.0)/bin
mkdir -p "$work" "$(dirname "$out")"
if [[ ! -e $work/Gemfile ]]; then cp "$here/percall.Gemfile" "$work/Gemfile"; fi
pass=()
for v in ONLY PART DB DEFAULTS SQL_ONLY WARMUP CALLS LOG_LEVEL PGDATABASE; do if [[ -n ${!v:-} ]]; then pass+=("$v=${!v}"); fi; done
run=(env -i HOME="$HOME" USER="$USER" LANG=C.UTF-8 PATH="$bin:/usr/local/bin:/usr/bin:/bin" RAILS_TREE="$tree" OUT="$out" MODE="$mode" BUNDLE_GEMFILE="$work/Gemfile"
  RUBY_GC_HEAP_INIT_BYTES=16777216 "${pass[@]}")
if [[ ! -e $work/Gemfile.lock ]]; then "${run[@]}" bundle install --quiet; fi
flags=(); if [[ $mode == yjit ]]; then flags=(--yjit); fi
if [[ -n ${SQL_ONLY:-} ]]; then exec "${run[@]}" "$bin/ruby" "$here/percall.rb"; fi
so=$work/census_cpu_sampler.so
if [[ ! -e $so ]]; then
  eval "$("$bin/ruby" -e 'c = RbConfig::CONFIG; puts "hdr=#{c["rubyhdrdir"]} arch=#{c["rubyarchhdrdir"]} ld=#{c["LDSHARED"].inspect}"')"
  $ld -fPIC -O2 -I"$hdr" -I"$arch" -I/opt/c8-valgrind/include "$here/../census8/cpu_sampler.c" -o "$so"
fi
exec "${run[@]}" CENSUS_CPU_EXT="$so" sh -c 'ulimit -d unlimited; exec "$@"' sh /opt/c8-valgrind/bin/valgrind --quiet --tool=callgrind \
  --instr-atstart=no --collect-atstart=yes --callgrind-out-file=/dev/null "$bin/ruby" "${flags[@]}" "$here/percall.rb"
