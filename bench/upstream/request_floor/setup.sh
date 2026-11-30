#!/usr/bin/env bash
# The request-floor app: `rails new --api` on Rails main, plus two JSON actions; and a copy whose production log
# level defaults to :fatal. Bundled for Ruby 4.0.10 and for master 0d399335b7 (ZJIT).
#   bench/upstream/request_floor/setup.sh [RAILS_SHA]
set -euo pipefail
RAILS_SHA=${1:-8b77cc819b9cae8474619b499094fe1fe0df9460}
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
export PATH=$HOME/.local/bin:$PATH
[ -d ~/w/rails-main ] || git -C "$root/.corpus/rails" worktree add -q --detach ~/w/rails-main "$RAILS_SHA"
git -C ~/w/rails-main checkout -q --detach "$RAILS_SHA"
mkdir -p ~/w/floor-gen && cd ~/w/floor-gen
printf 'source "https://rubygems.org"\ngem "rails", path: "%s"\n' ~/w/rails-main > Gemfile
mise exec ruby@4.0.10 -- bundle install --quiet
[ -d ~/w/floorapp ] || mise exec ruby@4.0.10 -- bundle exec rails new ~/w/floorapp --api --dev --skip-git
cp -r "$here/overlay/." ~/w/floorapp/
cd ~/w/floorapp
grep -q 'ok#show' config/routes.rb || sed -i 's|^  get "up" => "rails/health#show", as: :rails_health_check$|&\n  get "items/:id" => "items#show"\n  get "ok" => "ok#show"|' config/routes.rb
rm -rf ~/w/floorapp-fatal && cp -r ~/w/floorapp ~/w/floorapp-fatal
sed -i 's|ENV.fetch("RAILS_LOG_LEVEL", "info")|ENV.fetch("RAILS_LOG_LEVEL", "fatal")|' ~/w/floorapp-fatal/config/environments/production.rb
grep -q '"fatal"' ~/w/floorapp-fatal/config/environments/production.rb
for app in ~/w/floorapp ~/w/floorapp-fatal; do
  (cd "$app" && mise exec ruby@4.0.10 -- bundle install --quiet && PATH=$HOME/rubies/master-0d399335b7/bin:$PATH bundle install --quiet)
done
