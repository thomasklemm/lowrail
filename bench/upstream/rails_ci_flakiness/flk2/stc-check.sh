#!/bin/bash
# usage: stc-check.sh RAILS_DIR LABEL ; runs the browser-dependent railties tests with downloads blocked
export PATH=/tmp/r410/inst/bin:/usr/local/bin:/usr/bin:/bin BUNDLE_WITHOUT=job:cable:storage:lint:mdl:view:doc:rubocop
export SE_CACHE_PATH=$(mktemp -d) HTTP_PROXY=http://127.0.0.1:9 HTTPS_PROXY=http://127.0.0.1:9 http_proxy=http://127.0.0.1:9 https_proxy=http://127.0.0.1:9 NO_PROXY=
cd $1/railties
which chrome google-chrome chromedriver chromium
echo "== $2 system_test_case"; bundle exec ruby -Itest -Ilib test/application/system_test_case_test.rb 2>&1 | grep -E 'runs,|^(Failure|Error)|#test_|Unable|Expected|Actual'
echo "== $2 active_job_adapter"; bundle exec ruby -Itest -Ilib test/application/active_job_adapter_test.rb 2>&1 | grep -E 'runs,|#test_' | sort | uniq -c
echo "== $2 runner"; bundle exec ruby -Itest -Ilib test/application/test_runner_test.rb -i '/system_test|reset_sessions/' 2>&1 | grep -E 'runs,|#test_' | sort | uniq -c
