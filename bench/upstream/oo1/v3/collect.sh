#!/usr/bin/env bash
# Copies lane.sh output into the repo: JSON, logs, each dump's totals line and its Ir inside glibc's malloc.c
# (totals.tsv, which table.rb reads when the dumps are absent) and the dumps themselves as one xz archive.
#   collect.sh FROM TO
set -euo pipefail
from=$1 to=$(realpath -m "$2")
mkdir -p "$to"
(cd "$from" && for f in */*.cg.*; do
  echo -e "$f\t$(grep '^totals:' "$f" | tail -n 1 | cut -d' ' -f2)\t$(/home/user/workspace/repo/bench/upstream/oo1/v3/malloc_ir.sh "$f")"
done) > "$to/totals.tsv"
(cd "$from" && tar -cf - */*.cg.* | xz -T4 -6 > "$to/callgrind-dumps.tar.xz")
(cd "$from" && find . \( -name "*.json" -o -name "*.log" \) -print0 | tar -cf - --null -T -) | tar -xf - -C "$to"
