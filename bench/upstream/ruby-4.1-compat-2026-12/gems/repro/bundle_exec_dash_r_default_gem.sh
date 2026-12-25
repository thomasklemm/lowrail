#!/usr/bin/env bash
# `bundle exec ruby -rjson` with an older json locked: Ruby 4.0 loads the locked
# json; Ruby 4.1 (preview2, master) activates the default json first, because
# command-line -r now runs before RUBYOPT's -rbundler/setup. nokogiri's
# TestVersionInfo runs exactly this (`ruby -Ilib -rjson -e ...`).
#   usage: bundle_exec_dash_r_default_gem.sh RUBY_BIN_DIR
set -eu
export PATH=$1:$PATH
dir=$(mktemp -d); cd "$dir"
printf 'source "https://rubygems.org"\ngem "json", "2.21.2"\n' > Gemfile
BUNDLE_PATH=$dir/b bundle install --quiet
ruby -v
BUNDLE_PATH=$dir/b bundle exec ruby -rjson -e 'puts "json #{JSON::VERSION}"' 2>&1 | head -3
BUNDLE_PATH=$dir/b bundle exec ruby -e 'require "json"; puts "json #{JSON::VERSION} (require in -e)"'
rm -rf "$dir"
