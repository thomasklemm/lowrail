#!/usr/bin/env bash
# usage: noprism_app.sh LABEL   copy of the fresh 8.1.4.1 app (newapp.sh v410 8.1.4.1, plus the boom route) with Fizzy-era irb and rdoc and no RuboCop, so no gem pulls in prism
here=$(cd "$(dirname "$0")" && pwd)
rl=$1; . ~/src/runs/env.sh $rl; unset BUNDLER_VERSION BUNDLE_PATH; export GEM_HOME=$HOME/src/newapp-gems-$rl PATH=$HOME/src/newapp-gems-$rl/bin:$PATH
src=~/src/newapps/v410-8.1.4.1 app=~/src/newapps/$rl-8.1.4.1-noprism
rm -rf $app; cp -r $src $app; cd $app; rm -f Gemfile.lock
sed -i '/rubocop-rails-omakase/d; /brakeman/d; /bundler-audit/d' Gemfile
cat >> Gemfile <<'G'
gem "irb", "1.14.3"
gem "rdoc", "6.10.0"
gem "minitest", "~> 5.27"
G
bundle install > /tmp/noprism-$rl.log 2>&1 || { tail -5 /tmp/noprism-$rl.log; exit 1; }
echo "ruby=$(ruby -e 'print RUBY_VERSION') prism_in_lock=$(grep -c '^    prism ' Gemfile.lock)"
bin/rails runner $here/debug_page_spans.rb 2>&1 | tail -3
