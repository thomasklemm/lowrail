#!/bin/bash
# explore.sh JITFLAG -> Ir per read for each variant and case (N=2000 minus N=0)
R=$(~/.local/bin/mise where ruby@4.0.10)/bin/ruby; T=$HOME/w/rails-oo1-base
C=$(dirname $(ls -d ~/.local/share/mise/installs/ruby/4.0.10/lib/ruby/gems/4.0.0/gems/concurrent-ruby-1.3.8/lib/concurrent-ruby/concurrent))
G=$(~/.local/bin/mise where ruby@4.0.10)/lib/ruby/gems/4.0.0
VG=~/w/valgrind-brk512/bin/valgrind
ir() { VARIANT=$1 CASE="$2" N=$3 GEM_PATH=$G RUBYLIB=$T/activesupport/lib $VG --tool=callgrind --toggle-collect=rb_ary_cycle --smc-check=all --callgrind-out-file=/dev/null $R $JF $(dirname "$0")/explore.rb 2>&1 | grep -o 'Collected : [0-9]*' | grep -o '[0-9]*$'; }
JF=$1
for c in "view.asset_host" "c3[:asset_host]" "base.asset_host" "base[:asset_host]"; do
  line="$c"
  for v in ${VARIANTS:-0 1 2}; do a=$(ir $v "$c" 0); b=$(ir $v "$c" 2000); line="$line  v$v=$(( (b-a)/2000 ))"; done
  echo "$line"
done
