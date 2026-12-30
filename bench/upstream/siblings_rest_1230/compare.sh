#!/usr/bin/env bash
# compare.sh SCRIPT: runs it on 8-1-stable and main (checkouts in $RAILS_CHECKOUTS/stable and base) and prints the difference.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd); name=$(basename "$1" .rb)
# Gems that depend on Active Support, so that RubyGems doesn't look for an installed one.
gems=$(ls -d "$(ruby -e 'print Gem.dir')"/gems/{globalid,rails-dom-testing,rails-html-sanitizer}-*/lib | tr '\n' ':')
for v in stable base ${EXTRA:-}; do
  ruby -W0 -I"$(echo "$RAILS_CHECKOUTS/$v"/*/lib | tr ' ' :):$gems" "$here/$name.rb" > "$here/runs/$name-$v.txt" 2>"/tmp/$name-$v.err" || { echo "$v failed"; tail -n 5 "/tmp/$name-$v.err"; }
done
diff "$here/runs/$name-stable.txt" "$here/runs/$name-base.txt"
