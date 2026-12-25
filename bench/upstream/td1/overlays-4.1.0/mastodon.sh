#!/usr/bin/env bash
# flatware-rspec 2.4.0 (the latest) declares ruby < 4.1. It is a test-group gem production never loads; dropping
# it lets the census variant resolve on 4.1.0 (the non-frozen bundle install then drops it from the lock).
set -e
sed -i "/^ *gem 'flatware-rspec'/d" Gemfile
! grep -q flatware-rspec Gemfile
