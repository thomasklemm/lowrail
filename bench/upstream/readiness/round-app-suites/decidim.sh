#!/bin/bash
# decidim.sh [ID]: the six modules' specs as Decidim's CI runs them (from each module's directory, no system specs), one
# module after the other, in 6 processes. With ID it runs that example. The modules' test ids all start with ./spec, so
# the module name is put into the runner's JSON results (which the runner tells apart by the process ID they start with).
set -u
root=$PWD
module() {
  local m=$1; shift
  touch "$root/tmp-readiness-stamp"
  (cd "$root/decidim-$m" && [ "$m" != api ] || export DECIDIM_BULLET_UNUSED_EAGER=true; cd "$root/decidim-$m" && "$@") || rc=1
  find "$READINESS_RSPEC_DIR" -name '*.json' ! -name '*-*-*' | while read -r f; do
    sed -E "s#\"(id|file_path)\":\"\./spec/#\"\1\":\"./decidim-$m/spec/#g" "$f" > "${f%.json}-$m.json" && rm "$f"
  done
}
rc=0
if [ $# -gt 0 ]; then
  id=${1#./decidim-}; m=${id%%/*}
  module "$m" rspec "./${id#*/}"
else
  # not parallel:create, which boots the app: on main that needs the database (enum_array_uses_column_type)
  db=${READINESS_TREE}_test_app; psql=(psql -h 127.0.0.1 -U postgres -q -v ON_ERROR_STOP=1 -d postgres)
  "${psql[@]}" -Atc "select 1 from pg_database where datname = '${db}_tpl'" | grep -q 1 || "${psql[@]}" -c "alter database ${db}_test rename to ${db}_tpl" || exit 1
  for n in "" 2 3 4 5 6; do "${psql[@]}" -c "drop database if exists ${db}_test$n" -c "create database ${db}_test$n template ${db}_tpl" || exit 1; done
  rm -rf spec/decidim_dummy_app/tmp/storage # 3 GB of uploads per run
  for m in core admin api participatory_processes proposals meetings; do
    module $m parallel_test --type rspec -n 6 --pattern spec/ --exclude-pattern 'spec/(system|tasks/decidim_tasks_shakapacker_spec.rb)'
  done
fi
exit $rc
