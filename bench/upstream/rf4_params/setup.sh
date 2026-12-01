#!/usr/bin/env bash
# RF4/RF4b request cohorts: three Rails trees at one main commit (base, and two measurement-only upper bounds:
# per-key memo of ParameterFilter's regexp result, and Request#POST returning an empty Hash with no body), and the
# request-floor app (`rails new --api` plus the two JSON actions) with one Gemfile per tree.
# Bundled for Ruby 4.0.10 and, when built (bench/upstream/zjit_gap_bet/setup.sh ruby), master 0d399335b7.
#   bench/upstream/rf4_params/setup.sh [RAILS_SHA]
set -euo pipefail
RAILS_SHA=${1:-757c5f2e5f332f2161b24b681c0dbc3cf74f5117}
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
w=$HOME/w/rf4
export PATH=$HOME/.local/bin:$PATH DISABLE_BOOTSNAP=1
mkdir -p "$w"
[ -d "$w/rails/.git" ] || git clone -q --filter=blob:none https://github.com/rails/rails "$w/rails"
git -C "$w/rails" checkout -q --detach "$RAILS_SHA"
for v in pfmemo nopost; do
  [ -d "$w/rails-$v" ] || git -C "$w/rails" worktree add -q --detach "$w/rails-$v" "$RAILS_SHA"
  git -C "$w/rails-$v" checkout -q --detach "$RAILS_SHA"
  git -C "$w/rails-$v" checkout -q -- .
  git -C "$w/rails-$v" apply "$here/upper-bound-$v.patch"
  # A local commit, so script/cpu-census can pin it as $w/rails@SHA; never pushed.
  git -C "$w/rails-$v" -c user.name="Thomas Klemm" -c user.email=github@tklemm.eu commit -qam "Upper bound: $v"
  git -C "$w/rails-$v" rev-parse HEAD > "$w/rails-$v.sha"
done
# For script/census: Bundler clones a git source in full, which the blob-less clone cannot serve.
if [ ! -d "$w/rails-census.git" ]; then
  git init -q --bare "$w/rails-census.git"
  git -C "$w/rails-census.git" fetch -q --depth 1 https://github.com/rails/rails "$RAILS_SHA"
  git -C "$w/rails-census.git" update-ref refs/heads/base "$RAILS_SHA"
fi
for v in pfmemo nopost; do git -C "$w/rails" push -q -f "$w/rails-census.git" "$(cat "$w/rails-$v.sha"):refs/heads/$v"; done
mkdir -p "$w/gen" && cd "$w/gen"
printf 'source "https://rubygems.org"\ngem "rails", path: "%s"\n' "$w/rails" > Gemfile
mise exec ruby@4.0.10 -- bundle install --quiet
[ -d "$w/floorapp" ] || mise exec ruby@4.0.10 -- bundle exec rails new "$w/floorapp" --api --dev --skip-git -q
cp -r "$root/bench/upstream/request_floor/overlay/." "$w/floorapp/"
cd "$w/floorapp"
grep -q 'ok#show' config/routes.rb || sed -i 's|^  get "up" => "rails/health#show", as: :rails_health_check$|&\n  get "items/:id" => "items#show"\n  get "ok" => "ok#show"|' config/routes.rb
master=$HOME/rubies/master-0d399335b7/bin
for v in rails rails-pfmemo rails-nopost; do
  sed "s|^gem \"rails\", path: .*|gem \"rails\", path: \"$w/$v\"|" Gemfile > "Gemfile.$v"
  cp Gemfile.lock "Gemfile.$v.lock"
  BUNDLE_GEMFILE="$PWD/Gemfile.$v" mise exec ruby@4.0.10 -- bundle install --quiet
  [ ! -x "$master/ruby" ] || BUNDLE_GEMFILE="$PWD/Gemfile.$v" PATH=$master:$PATH bundle install --quiet
done
echo "rf4 ready in $w"
