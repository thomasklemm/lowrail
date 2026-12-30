#!/usr/bin/env bash
# merge.sh OUT MERGED  Links OUT/APP/LABEL/APP-MODE.json to MERGED/LABEL/APP-MODE.json for census15/compare.rb.
# MERGED must not exist. An arm that has not finished leaves its app out of that mode.
set -eu
out=$(cd "$1" && pwd) merged=$2
mkdir -- "$merged"
for app in "$out"/*/; do
  app=$(basename "$app")
  for prefix in c a s; do
    for mode in interpreter yjit zjit; do
      files=()
      for arm in old old2 m m2; do files+=("$out/$app/$prefix$arm/$app-$mode.json"); done
      ls "${files[@]}" >/dev/null 2>&1 || continue
      for arm in old old2 m m2; do
        mkdir -p "$merged/$prefix$arm"
        ln -s "$out/$app/$prefix$arm/$app-$mode.json" "$merged/$prefix$arm/"
      done
    done
  done
done
