#!/usr/bin/env bash
# probe.sh OUT BASE CANDIDATE...: run probe.rb on every i18n tree and count the lines that differ from BASE, by section
# (T I18n.t, B/F backend.translate with plain/frozen options, L localize, C changes at run time, I patterns, S locale).
# BASE runs twice; the second run is the control. Every tree runs in an empty environment.
set -euo pipefail
out=$1 base=$2; shift 2
here=$(cd "$(dirname "$0")" && pwd)
ruby=${RUBY_BIN:-$HOME/.local/share/mise/installs/ruby/4.1.0/bin}/ruby
mkdir -p "$out/home"
run() { env -i HOME="$out/home" LANG=C.UTF-8 PATH=/usr/bin:/bin I18N_LIB="$1/lib" "$ruby" ${JIT:-} -W0 "$here/probe.rb" > "$2"; }
run "$base" "$out/base.txt"
run "$base" "$out/base2.txt"
echo "base: $(wc -l < "$out/base.txt") observations"
report() {
  printf '%-12s %7d differ' "$1" "$(diff "$out/base.txt" "$2" | grep -c '^>' || true)"
  diff "$out/base.txt" "$2" | grep '^>' | cut -d' ' -f2 | sort | uniq -c | awk '{printf "  %s %d", $2, $1}' || true
  echo
}
report base2 "$out/base2.txt"
for tree in "$@"; do
  name=$(basename "$tree")
  run "$tree" "$out/$name.txt" || echo "$name: probe stopped early"
  report "$name" "$out/$name.txt"
done
