#!/bin/bash
# acts_probe.sh CHECKOUT RUBY RAILS
cd $1; BUNDLE_GEMFILE=$HOME/work/acts_gemfiles/$2-$3/Gemfile mise exec ruby@$2 -- bundle exec ruby -I lib $(dirname "$(readlink -f "$0")")/acts_probe.rb 2>&1
