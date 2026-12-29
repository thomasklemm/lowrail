#!/bin/bash
# rubygems.org's webhook tests against main (cand) and main plus the fix, in a database of their own
W=~/src/readiness/round-app-suites-2026-12-29; cd $W/suites/rubygems/cand
export BUNDLE_PATH=$W/bundle/rubygems.org ECO_GEMFILE=Gemfile ECO_BUMPS='{"datadog" => "2.50.0"}' BUNDLE_WITHOUT=avo:development
export RAILS_ENV=test DB_HOST=127.0.0.1 PARALLEL_WORKERS=1 DISABLE_DATABASE_ENVIRONMENT_CHECK=1
export DATABASE_URL="postgres://postgres@127.0.0.1:5432/rubygems_kw?prepared_statements=false"
for l in cand fix; do
  export ECO_RAILS=$W/rails-cand; [ $l = fix ] && export ECO_RAILS=$HOME/src/bisect/jobfix
  export BUNDLE_GEMFILE=$PWD/Gemfile.eco-$l; R="mise exec ruby@4.1.0 -- bundle exec"
  $R bin/rails db:drop db:create db:schema:load > /tmp/kw/rg-$l-db.log 2>&1 || tail -5 /tmp/kw/rg-$l-db.log
  $R bin/rails runner 'puts "#{Rails.version} #{ActiveJob::Base.instance_method(:initialize).source_location.first}"' 2>/dev/null | tail -1
  $R bin/rails test test/jobs/notify_web_hook_job_test.rb test/models/web_hook_test.rb test/functional/api/v1/web_hooks_controller_test.rb > /tmp/kw/rg-$l.log 2>&1
  echo "$l: $(grep -aE '^[0-9]+ (runs|tests)' /tmp/kw/rg-$l.log) fetch-for-nil: $(grep -ac "undefined method 'fetch' for nil" /tmp/kw/rg-$l.log)"
  grep -a "^bin/rails test" /tmp/kw/rg-$l.log
done
