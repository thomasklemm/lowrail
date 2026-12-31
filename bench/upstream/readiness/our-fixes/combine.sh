#!/bin/bash
# combine.sh RAILS_CLONE DIR [LIST BASE]: a worktree DIR of Rails main BASE with the commits of LIST on top, in that order
# (item, pull request, state, head, fork branch). The default is fixes.tsv on f9c05d0874; the second round is
# late.tsv on 87e5fa3614. The commit dates are fixed, so the SHA is always the same. Entries that conflict in a CHANGELOG
# are both kept. Local only: never push it.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); git=/usr/bin/git; clone=$1; dir=$2
list=${3:-fixes.tsv}; base=${4:-f9c05d0874a8cbc97a58b15b10fdd0df8edd7559}
export GIT_COMMITTER_NAME="Thomas Klemm" GIT_COMMITTER_EMAIL=github@tklemm.eu GIT_COMMITTER_DATE=2000-01-01T00:00:00Z
$git -C "$clone" worktree add -q --detach "$dir" "$base"
while IFS=$'\t' read -r id pr state head branch; do
  $git -C "$clone" cat-file -e "$head^{commit}" 2>/dev/null || $git -C "$clone" fetch -q https://github.com/thomasklemm/rails "$head"
  $git -C "$dir" -c merge.conflictStyle=diff3 cherry-pick "$head" >/dev/null 2>&1 && continue
  files=$($git -C "$dir" diff --name-only --diff-filter=U)
  [ -n "$files" ] && ! grep -qv 'CHANGELOG\.md$' <<< "$files" || { echo "$id ($head) conflicts" >&2; exit 1; }
  (cd "$dir" && sed -i '/^<<<<<<< /d; /^||||||| /,/^=======$/d; /^>>>>>>> /d' $files && $git add $files)
  $git -C "$dir" -c core.editor=true cherry-pick --continue >/dev/null
done < "$here/$list"
$git -C "$dir" rev-parse HEAD
