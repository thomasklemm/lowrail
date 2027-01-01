#!/usr/bin/env bash
# pairs.sh RAILS_CLONE OUT MODE MERGE=CASES-REGEXP...  Each merge against its first parent on per-call cases, one fresh
# process per side. PERCALL_WORK picks the gem set: commits before late August 2026 need json 2. An existing result is kept.
# Two jobs at once need different PAIR_TREES, or they check out each other's commits.
set -eu
here=$(cd "$(dirname "$0")" && pwd); rails=$1 out=$2 mode=$3; shift 3
mkdir -p "$out"
for spec in "$@"; do
  merge=$(git -C "$rails" rev-parse --short=10 "${spec%%=*}") cases=${spec#*=}
  for side in parent merge; do
    sha=$merge; if [[ $side == parent ]]; then sha=$merge^; fi
    json=$out/$merge-$side-$mode.json tree=$HOME/trees/pair${PAIR_TREES:-}-$side
    if [[ -e $json ]]; then continue; fi
    [[ -d $tree ]] || git -C "$rails" worktree add -q --detach "$tree" "$sha"
    git -C "$tree" checkout -q --detach --force "$sha"
    ONLY="$cases" bash "$here/percall.sh" "$tree" "$json" "$mode" > "${json%.json}.log" 2>&1 || echo "FAILED $json"
  done
  paste <(jq -r '.cases[] | [.case, .ir, .objects] | @tsv' "$out/$merge-parent-$mode.json") <(jq -r '.cases[] | [.ir, .objects] | @tsv' "$out/$merge-merge-$mode.json") |
    awk -F'\t' -v m="$merge" -v mode="$mode" '{ printf "%s %s %+.2f%% %+.1f objects  %s\n", m, mode, 100 * ($4 / $2 - 1), $5 - $3, $1 }'
done
