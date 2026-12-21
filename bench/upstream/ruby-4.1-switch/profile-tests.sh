#!/usr/bin/env bash
# lowrail-profile tests (CI's profile job) on one Ruby, per Rails and mode. Usage: profile-tests.sh RUBY_PREFIX OUTDIR
set -uo pipefail
prefix=$1; out=$2; mkdir -p "$out"
cd /home/user/workspace/repo/gem
for rails in 7.2.4 8.0.5.2 8.1.4.1; do
  export GEM_HOME="$HOME/r41gems/$(basename "$prefix")-rails-$rails" GEM_PATH= PATH="$prefix/bin:$HOME/r41gems/$(basename "$prefix")-rails-$rails/bin:/usr/bin:/bin" LOWRAIL_RAILS=$rails
  if [ ! -e "$GEM_HOME/.done" ]; then
    gem install --no-document rails -v "$rails" > "$out/gems-$rails.log" 2>&1 && gem install --no-document sqlite3 bcrypt minitest:5.27.0 rspec-core >> "$out/gems-$rails.log" 2>&1 && touch "$GEM_HOME/.done" || { echo "rails $rails: gem install FAILED"; continue; }
  fi
  for mode in interp yjit zjit; do
    case $mode in interp) opt= ;; yjit) opt=--yjit ;; zjit) opt=--zjit ;; esac
    log="$out/rails-$rails-$mode.log"
    RUBYOPT=$opt ruby -Ilib -Itest -e 'ARGV.select { _1.end_with?(".rb") }.each { require File.expand_path("test/#{_1}") }; ARGV.reject! { _1.end_with?(".rb") }' -- \
      profile_test.rb profile_record_test.rb profile_cli_test.rb profile_report_test.rb profile_env_test.rb profile_compare_test.rb profile_package_test.rb workloads_test.rb load_hooks_test.rb --verbose --seed=1729 > "$log" 2>&1
    echo "rails $rails $mode: $(RUBYOPT=$opt ruby -e 'print RUBY_DESCRIPTION') :: $(grep -E '^[0-9]+ runs' "$log" | tail -1)"
  done
done
echo DONE
