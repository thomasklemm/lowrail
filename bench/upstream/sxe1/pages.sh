#!/usr/bin/env bash
# pages.sh CHECKOUT...: runs pages.rb on each checkout in $RAILS_CHECKOUTS; RELOAD, API and EDITOR_URL pass through.
here=$(cd "$(dirname "$0")" && pwd)
gems=$(ls -d "$(ruby -e 'print Gem.dir')"/gems/{globalid,rails-dom-testing,rails-html-sanitizer}-*/lib | tr '\n' ':')
for v in "$@"; do echo "== $v"; ruby -W0 -I"$(echo "$RAILS_CHECKOUTS/$v"/*/lib | tr ' ' :):$gems" "$here/pages.rb" 2>"/tmp/pages-$v.err" || tail -5 "/tmp/pages-$v.err"; done
