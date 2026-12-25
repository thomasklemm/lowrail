#!/usr/bin/env bash
# Installs each development-only blocker found in the gem suites, on one Ruby,
# into a scratch GEM_HOME, and prints the exit status and the first compiler error.
#   usage: blockers.sh RUBY_BIN_DIR
set -u
export PATH=$1:$PATH
home=$(mktemp -d)
export GEM_HOME=$home GEM_PATH=$home:$(ruby -e 'print Gem.default_dir')
ruby -v
for g in eventmachine:1.2.7 bluecloth:2.2.0 byebug:11.1.3 byebug:13.0.0 lipgloss:0.2.3 parsanol:1.8.20.2 stackprof:0.2.27 stackprof:0.2.28; do
  out=$(MAKEFLAGS=-j4 gem install --no-document --ignore-dependencies "$g" 2>&1)
  st=$?
  err=$(printf '%s\n' "$out" | grep -m1 -E 'error:|Could not|required_ruby_version|requires Ruby' | cut -c1-150)
  printf '%-22s exit=%s %s\n' "$g" "$st" "$err"
done
rm -rf "$home"
