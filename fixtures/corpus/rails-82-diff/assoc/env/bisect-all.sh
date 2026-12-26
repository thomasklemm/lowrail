#!/bin/bash
# bisect-all.sh CHECK...: git bisect each check between the merge base and the main pin in ~/src/assoc-bis
for k in "$@"; do
  cd ~/src/assoc-bis
  git bisect reset >/dev/null 2>&1
  git bisect start 6bbb7b4a3a 8ae3d84277 >/dev/null 2>&1
  git bisect run ~/src/assoc/bis-wrap.sh $k > /tmp/bisect-$k.log 2>&1
  sha=$(grep -oE "^[0-9a-f]{40} is the first 'bad' commit" /tmp/bisect-$k.log | cut -c1-10)
  echo "$k: ${sha:-none} $(git log -1 --format=%s ${sha:-HEAD}) (skips: $(grep -c '^skip:' /tmp/bisect-$k.log))"
  git bisect reset >/dev/null 2>&1
done
