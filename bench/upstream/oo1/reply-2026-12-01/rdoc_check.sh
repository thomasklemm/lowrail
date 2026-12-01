#!/usr/bin/env bash
# rdoc_check.sh NAME ALIASLINE: Rails' API generator (sdoc "api" format, as Rails::API::Task configures it) on
# ordered_options.rb with the given alias line; prints the methods listed for OrderedOptions.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src=/home/user/w/rails-oo1/activesupport/lib/active_support/ordered_options.rb
work=$here/rdoc-$1; rm -rf "$work"; mkdir -p "$work/lib/active_support"
sed -E "s|^    alias_method :_get, :\[\].*|$2|" "$src" > "$work/lib/active_support/ordered_options.rb"
grep -n 'alias_method :_get\|protected :_get' "$work/lib/active_support/ordered_options.rb"
cd "$work"
BUNDLE_GEMFILE=$here/Gemfile.rdoc BUNDLE_PATH=$HOME/w/bundle-rdoc mise exec ruby@4.0.9 -- bundle exec ruby \
  -I /home/user/w/rails-oo1/railties/lib -r rails/api/generator -e 'RDoc::RDoc.new.document(ARGV)' -- \
  -q -o doc -e UTF-8 --markup=markdown -f api -T rails lib > rdoc.log 2>&1 || { cat rdoc.log; exit 1; }
f=doc/classes/ActiveSupport/OrderedOptions.html
echo "keywords: $(grep -o '<meta name="keywords" content="[^"]*"' $f)"
echo "_get anchors: $(grep -c 'method-i-_get' $f)  [] section: $(grep -c 'id="method-i-5B-5D"' $f)  aliased-as _get: $(grep -c 'Also aliased as' $f)"
grep -o 'Instance [A-Za-z]* methods' $f | sort | uniq -c
