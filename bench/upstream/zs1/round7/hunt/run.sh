#!/bin/bash
# usage: run.sh file.rb ...  -> compares interpreter vs zjit thresholds
R=~/build/zs1/ruby
for f in "$@"; do
  base=$(timeout 60 $R --disable-gems -W0 "$f" 2>&1)
  for opt in "--zjit --zjit-call-threshold=1" "--zjit --zjit-call-threshold=2" "--zjit"; do
    out=$(timeout 60 $R --disable-gems -W0 $opt "$f" 2>&1)
    if [ "$out" == "$base" ]; then echo "MATCH  $f [$opt]"; else echo "DIFF   $f [$opt]"; echo "--- interp:"; echo "$base" | head -20; echo "--- zjit:"; echo "$out" | head -20; fi
  done
done
