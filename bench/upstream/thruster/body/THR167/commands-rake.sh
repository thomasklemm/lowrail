#!/usr/bin/env bash
# Which rake task runs `make dist`? The PR body says `rake release`; CONTRIBUTING.md says `rake package`.
# Usage: UP=/path/to/thruster-clone OUT=/path/to/out ./commands-rake.sh   (needs ruby with bundler and rake)
set -uo pipefail
: "${UP:?}" "${OUT:?}"
W=$(mktemp -d); git -C "$UP" archive pr167 | tar -x -C "$W"; cd "$W"
printf 'source "https://rubygems.org"\ngemspec\ngem "rake"\n' > Gemfile; bundle install >/dev/null
{
  ruby -v; echo "== CONTRIBUTING.md, Publishing a release"; sed -n '/^## Publishing a release/,/Push gems/p' CONTRIBUTING.md
  echo "== rake -P (prerequisites; indented lines are what the task depends on)"
  bundle exec rake -P 2>&1 | grep -A5 -E '^rake (package|gem|release|build|build:native)$'
  echo "== rake -n release / package (dry run, which commands would run)"
  bundle exec rake -n release 2>&1 | grep -E 'make dist|Execute' | head -20
  echo "-- package:"; bundle exec rake -n package 2>&1 | grep -E 'make dist|Execute \(dry run\) (build:native|gem)$' | head
} 2>&1 | tee "$OUT/rake-release-vs-package.txt"
