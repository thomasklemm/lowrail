#!/usr/bin/env bash
# Packs the raw runs (logs, result.json, metadata, generated lockfiles, repro output)
# into raw.tar.xz next to this script, leaving out installed gems and build trees.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=${COMPAT_ROOT:-$HOME/src/compat}
cd "$root"
find runs meta locks-generated repro-410 locks/by_gem.tsv locks/apps.txt locks/*.lock \
  -path '*/gemhome' -prune -o -type f \( -name '*.log' -o -name '*.json' -o -name '*.lock' -o -name '*.tsv' \
  -o -name '*.txt' -o -name '*.rb' \) -print | sort > /tmp/compat-files.txt
tar -cJf "$here/raw.tar.xz" -T /tmp/compat-files.txt
ls -l "$here/raw.tar.xz"
