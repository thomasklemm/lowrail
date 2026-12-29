#!/bin/bash
# association tests on sqlite3_mem with and without the has_many :through fix
export BUNDLE_PATH=/tmp/kw/gems ARCONN=${ARCONN:-sqlite3_mem} PGHOST=127.0.0.1 PGUSER=postgres
for t in jobbase thrfix; do
  mkdir -p /tmp/kw/thr-$t; cat /tmp/kw/fix/aj/Gemfile /tmp/kw/extra > /tmp/kw/thr-$t/Gemfile; sed "s#bisect/jobfix#bisect/$t#" /tmp/kw/fix/aj/Gemfile.lock > /tmp/kw/thr-$t/Gemfile.lock
  export RAILS=$HOME/src/bisect/$t BUNDLE_GEMFILE=/tmp/kw/thr-$t/Gemfile; cd $RAILS/activerecord
  mise exec ruby@4.1.0 -- bundle install --quiet
  mise exec ruby@4.1.0 -- bundle exec ruby -W0 -Itest -Ilib -e 'ARGV.each { load _1 }' $(ls test/cases/associations/*_test.rb test/cases/autosave_association_test.rb test/cases/associations_test.rb test/cases/nested_attributes_test.rb) > /tmp/kw/thr-$t-$ARCONN.log 2>&1
  echo "$t $ARCONN: $(grep -aE '^[0-9]+ runs' /tmp/kw/thr-$t-$ARCONN.log)"; grep -aE "^bin/rails test|LoadError" /tmp/kw/thr-$t-$ARCONN.log | sort | head -8
done
