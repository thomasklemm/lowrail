#!/usr/bin/env bash
# probe_texts.sh OUT BASE TREE...: run probe_texts.rb (SEED, N) on every i18n tree and count the lines that differ.
set -euo pipefail
out=$1 base=$2; shift 2
here=$(cd "$(dirname "$0")" && pwd)
ruby=${RUBY_BIN:-$HOME/.local/share/mise/installs/ruby/4.1.0/bin}/ruby
mkdir -p "$out/home"
run() { env -i HOME="$out/home" LANG=C.UTF-8 PATH=/usr/bin:/bin I18N_LIB="$1/lib" SEED="${SEED:-1}" N="${N:-60000}" "$ruby" ${JIT:-} -W0 "$here/probe_texts.rb" > "$2"; }
run "$base" "$out/base.txt"
run "$base" "$out/base2.txt"
echo "seed ${SEED:-1}, base: $(wc -l < "$out/base.txt") observations, second run $(diff -a "$out/base.txt" "$out/base2.txt" | grep -ac '^>' || true) differ"
for tree in "$@"; do
  name=$(basename "$tree")
  run "$tree" "$out/$name.txt"
  echo "$name: $(diff -a "$out/base.txt" "$out/$name.txt" | grep -ac '^>' || true) differ"
done
