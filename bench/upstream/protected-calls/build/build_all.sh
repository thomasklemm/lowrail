#!/usr/bin/env bash
# builds the five Rubies of the protected-calls study in parallel
P=/home/user/workspace/repo/.amp/in/orb-backup/protected
for pair in ruby-master:master ruby-count:count ruby-proto:proto h9:h9; do
  src=${pair%%:*}; name=${pair##*:}
  ( bash $P/build.sh ~/w/$src ~/rubies/$name-fb69fe293b > /tmp/logs/build-$name.log 2>&1; echo "exit $?" >> /tmp/logs/build-$name.log ) &
done
wait
echo BUILDS DONE
