#!/bin/bash
# kw_run.sh aj|sq : suites with (fix) and without (base) the fix, Ruby 4.1.0
export BUNDLE_PATH=/tmp/kw/gems
R="mise exec ruby@4.1.0 --"
sum() { grep -aE "^[0-9]+ (runs|tests)" "$1" || { echo "no summary:"; tail -8 "$1"; }; }
for l in base fix; do
  export RAILS=$HOME/src/bisect/job$l SQ=$HOME/src/bisect/sq-$l BUNDLE_GEMFILE=/tmp/kw/$l/$1/Gemfile
  if [ $1 = aj ]; then
    for a in async inline queue_classic resque sneakers backburner test; do
      cd $RAILS/activejob; log=/tmp/kw/$l/aj-$a.log; $R bundle exec rake test:$a > $log 2>&1; echo "$l activejob $a: $(sum $log)"
    done
    cd $RAILS/actionmailer; log=/tmp/kw/$l/mailer.log; $R bundle exec rake test > $log 2>&1; echo "$l actionmailer: $(sum $log)"
  else
    cd $SQ; export TARGET_DB=sqlite RAILS_ENV=test
    $R bundle exec bin/rails db:reset > /tmp/kw/$l/sq-db.log 2>&1 || tail -5 /tmp/kw/$l/sq-db.log
    for i in 1 2; do log=/tmp/kw/$l/sq-$i.log; $R bundle exec bin/rails test > $log 2>&1; echo "$l solid_queue run $i: $(sum $log)"; done
  fi
done
echo DONE
