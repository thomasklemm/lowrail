#!/usr/bin/env bash
set -e
# flatware-rspec 2.4.0, the latest, declares ruby < 4.1; it is a test-group gem the census never loads.
sed -i "/^ *gem 'flatware-rspec'/d" Gemfile
! grep -q flatware-rspec Gemfile
