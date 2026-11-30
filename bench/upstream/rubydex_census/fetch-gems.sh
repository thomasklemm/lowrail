#!/bin/bash
# Unpack every gem in the GEM sections of the census apps' Gemfile.lock files into GEMSRC/src/NAME-VERSION (default /home/user/workspace/gemsrc).
# Git-sourced gems (Rails from main in campfire, fizzy, writebook) are not fetched, so their constants stay unresolved.
cd /home/user/workspace/repo/.corpus
awk '/^GEM$/{g=1;next} /^[A-Z]/{g=0} g && /^    [A-Za-z0-9_.-]+ \(/{sub(/^ +/,""); print}' rdx-*/Gemfile.lock | sed -E 's/^([^ ]+) \(([^)]+)\)$/\1-\2/' | sort -u > /home/user/workspace/gemsrc/list.txt
wc -l < /home/user/workspace/gemsrc/list.txt
fetch() {
  g=$1; d=/home/user/workspace/gemsrc/src/$g
  [ -d "$d" ] && return
  f=/home/user/workspace/gemsrc/pkg/$g.gem
  curl -sfL -o "$f" "https://rubygems.org/downloads/$g.gem" || { echo "MISS $g"; rm -f "$f"; return; }
  mkdir -p "$d" && tar -xOf "$f" data.tar.gz | tar -xz -C "$d" 2>/dev/null || echo "BAD $g"
  rm -f "$f"
}
export -f fetch
xargs -P 12 -I{} bash -c 'fetch {}' < /home/user/workspace/gemsrc/list.txt
echo done
