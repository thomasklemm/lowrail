#!/bin/bash
# combine.sh RAILS_CLONE DIR: a worktree DIR of Rails main f9c05d0874 with the 30 commits of fixes.tsv on top, in that
# order (item, pull request, state on 2026-12-30, head, fork branch). The commit dates are fixed, so the SHA is always the
# same. Local only: never push it.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); git=/usr/bin/git; clone=$1; dir=$2
export GIT_COMMITTER_NAME="Thomas Klemm" GIT_COMMITTER_EMAIL=github@tklemm.eu GIT_COMMITTER_DATE=2000-01-01T00:00:00Z
$git -C "$clone" worktree add -q --detach "$dir" f9c05d0874a8cbc97a58b15b10fdd0df8edd7559
while IFS=$'\t' read -r id pr state head branch; do
  $git -C "$clone" cat-file -e "$head^{commit}" 2>/dev/null || $git -C "$clone" fetch -q https://github.com/thomasklemm/rails "$head"
  $git -C "$dir" cherry-pick "$head" >/dev/null || { echo "$id ($head) conflicts" >&2; exit 1; }
done < "$here/fixes.tsv"
$git -C "$dir" rev-parse HEAD
