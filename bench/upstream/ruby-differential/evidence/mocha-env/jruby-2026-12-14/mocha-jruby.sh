#!/bin/bash
# usage: mocha-jruby.sh REF  -> runs mocha suite on JRuby 10.1.3.0 at REF
set -o pipefail
export JAVA_HOME=~/.local/share/mise/installs/java/temurin-21.0.13.1+2.0.LTS PATH=~/jruby-dl/jruby-10.1.3.0/bin:$PATH
export GEM_HOME=~/.gem-jruby BUNDLE_PATH=~/.gem-jruby
cd ~/up/mocha && git checkout -q "$1" && git log -1 --oneline
bundle install --quiet --gemfile=Gemfile >/dev/null 2>&1 || bundle install --gemfile=Gemfile
RUBYOPT="--enable-frozen-string-literal" bundle exec rake test 2>&1 | tee /tmp/mocha-jruby-$1.log | tail -15
echo "warnings: $(grep -c 'warning:' /tmp/mocha-jruby-$1.log)"
