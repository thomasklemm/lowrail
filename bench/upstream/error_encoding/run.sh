#!/usr/bin/env bash
# run.sh RAILS_CHECKOUT OUTPUT: app.rb in both environments and with both loggers.
set -uo pipefail
app=$(dirname "$0")/app.rb; lib=$(echo "$1"/*/lib | tr ' ' :); out=$(mktemp)
for mode in "production default" "development default" "production stdout"; do
  set -- "$1" "$2" $mode
  if [ "$4" = stdout ]; then export LOGGER=stdout LOG_FILE=$out; else unset LOGGER LOG_FILE; fi
  JSON=1 ENVIRONMENT=$3 ruby -W0 -I"$lib" "$app" 2>&1 >"$out" | grep -aE '^Rails|page='
done > "$2"
rm -f "$out"
