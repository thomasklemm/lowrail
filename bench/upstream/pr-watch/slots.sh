#!/bin/bash
# Usage: slots.sh OUT.txt — one line per open rails/rails PR of thomasklemm: number, head, buildkite state, comments/reviews/review comments by others
set -u; out=$1
for n in $(gh api 'search/issues?q=repo:rails/rails+author:thomasklemm+is:pr+is:open&per_page=100' --jq '[.items[].number]|sort|.[]'); do
  sha=$(gh api repos/rails/rails/pulls/$n --jq .head.sha)
  st=$(gh api repos/rails/rails/commits/$sha/status --jq '[.statuses[]|select(.context=="buildkite/rails")][0].state // "none"')
  c=$(gh api --paginate "repos/rails/rails/issues/$n/comments?per_page=100" --jq '[.[]|select(.user.login!="thomasklemm")]|length' | paste -sd+ | bc)
  r=$(gh api --paginate "repos/rails/rails/pulls/$n/reviews?per_page=100" --jq '[.[]|select(.user.login!="thomasklemm")]|length' | paste -sd+ | bc)
  rc=$(gh api --paginate "repos/rails/rails/pulls/$n/comments?per_page=100" --jq '[.[]|select(.user.login!="thomasklemm")]|length' | paste -sd+ | bc)
  echo "$n ${sha:0:10} $st c=$c r=$r rc=$rc"
done > "$out"
