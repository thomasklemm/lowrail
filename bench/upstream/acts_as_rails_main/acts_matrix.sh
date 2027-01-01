#!/bin/bash
# acts_matrix.sh CHECKOUT LABEL : runs the whole suite per Ruby/Rails pair, outside the checkout's own gemfiles
src=$1; label=$2; out=$HOME/work/acts_runs/$label; mkdir -p $out
RAILS=$HOME/work/rails
run() {
  ruby=$1; rails=$2; shift 2
  d=$HOME/work/acts_gemfiles/$ruby-$rails; mkdir -p $d
  if [ ! -f $d/Gemfile ]; then
    { echo 'source "https://rubygems.org"'
      if [ $rails = main ]; then echo "gem 'activerecord', path: '$RAILS'"; echo "gem 'activemodel', path: '$RAILS'"; echo "gem 'activesupport', path: '$RAILS'"
      else echo "gem 'activerecord', '~> $rails.0'"; fi
      echo "gem 'ruby2_keywords'; gem 'rspec', '~> 3'; gem 'coveralls', require: false; gem 'rake'"
      for g in "$@"; do echo "gem $g"; done; } > $d/Gemfile
  fi
  export BUNDLE_GEMFILE=$d/Gemfile
  (cd $d && mise exec ruby@$ruby -- bundle install --quiet) > $out/$ruby-$rails.bundle 2>&1 || { echo "$ruby $rails BUNDLE FAILED: $(grep -vE '^\s*$' $out/$ruby-$rails.bundle | head -3 | tr '\n' ' ')"; return; }
  (cd $src && mise exec ruby@$ruby -- bundle exec rspec -I lib --no-color) > $out/$ruby-$rails.log 2>&1
  echo "$ruby $rails $(cd $d; grep -E '^    activerecord \(' Gemfile.lock | tr -d ' ') | $(grep -E 'examples?,' $out/$ruby-$rails.log) | $(grep -E '^rspec ' $out/$ruby-$rails.log | sed 's/ #.*//' | tr '\n' ' ') $(grep -m1 -E 'NoMethodError|LoadError|error.*occurred outside' $out/$ruby-$rails.log)"
}
OLD="'sqlite3','~>1.4'"; CR="'concurrent-ruby','<1.3.5'"
OLD27="'sqlite3','~>1.4','<1.7'"
run 2.7.8 6.0 "$OLD27" "$CR" "'psych','3.3.2'"
run 2.7.8 6.1 "$OLD27" "$CR" "'psych','3.3.2'"
run 2.7.8 7.0 "$OLD27" "$CR" "'psych','3.3.2'"
run 3.2.2 6.0 "$OLD" "$CR"
run 3.2.2 6.1 "$OLD" "$CR"
run 3.2.2 7.0 "$OLD" "$CR"
run 3.2.2 7.1 "$OLD"
run 3.2.2 7.2 "$OLD"
run 3.3.14 8.0 "'sqlite3','~>2.1'"
run 4.1.0 8.1 "'sqlite3','~>2.1'"
run 4.1.0 main "'sqlite3','~>2.1'"
run 3.3.14 main "'sqlite3','~>2.1'"
