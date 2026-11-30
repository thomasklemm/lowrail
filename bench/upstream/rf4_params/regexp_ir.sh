#!/usr/bin/env bash
# Runs regexp_ir.rb under Callgrind for every case and key: (N=2000 minus N=0) / 2000, the N run twice as an A/A.
#   PATH=<ruby 4.0.10>/bin:$PATH bench/upstream/rf4_params/regexp_ir.sh > bench/upstream/rf4_params/regexp-ir.tsv
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
ir() { valgrind --tool=callgrind --toggle-collect=rb_ary_cycle --callgrind-out-file="$tmp/out" ruby regexp_ir.rb "$1" "$2" "$3" >/dev/null 2>&1
  grep -E "^totals:" "$tmp/out" | awk '{print $2}'; }
echo "# $(ruby -v); $(valgrind --version); $(lscpu | grep 'Model name' | sed 's/  */ /g')"
printf 'case\tkey\tir_per_call\taa_ir_per_call\n'
for c in "precompiled union" "one /i alternation" "no /i" "factored /i" "/i without s,k literals" "single /i literal"; do
  for k in controller action id format page per_page authenticity_token zzzzzzzzzz; do
    z=$(ir "$c" "$k" 0); a=$(ir "$c" "$k" 2000); b=$(ir "$c" "$k" 2000)
    printf '%s\t%s\t%s\t%s\n' "$c" "$k" $(( (a - z) / 2000 )) $(( (b - z) / 2000 ))
  done
done
rm -rf "$tmp"
