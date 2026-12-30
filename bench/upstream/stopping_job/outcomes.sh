#!/usr/bin/env bash
# outcomes.sh: outcomes.rb for both gems, base and head, on Rails 8.1 and main
here=$(cd "$(dirname "$0")" && pwd); export PATH=$HOME/.local/share/mise/installs/ruby/4.1.0/bin:$PATH
for gem in shoryuken karafka; do for rails in rails81 rails; do for side in base head; do
  d=/tmp/up/$gem; [ $side = base ] && d=$d-base
  echo "== $gem $side, $rails"
  cd $d; GEM_DIR=$d RAILS_DIR=/tmp/up/$rails BUNDLE_GEMFILE=/tmp/bundles/$gem-$side-$rails/Gemfile bundle exec ruby -W0 $here/outcomes.rb $gem 2>&1 | head -12 | cut -c1-300
done; done; done
