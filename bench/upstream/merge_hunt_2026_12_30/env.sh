# Source this in Bash. It expects rails/rails checkouts in ~/src: rails (full history), r81 (8-1-stable),
# rpar and rbis (moved by probe) and rmain (main).
export PATH=$HOME/.local/share/mise/installs/ruby/4.1.0/bin:$PATH
export BUNDLE_VERSION=system
libs() { local t=$1; for f in activesupport activemodel activerecord activejob actionpack actionview actionmailer railties activestorage; do printf -- '-I %s/%s/lib ' $t $f; done; }
on() { local t=$1; shift; ruby $RFLAGS -W0 $(libs $t) "$@"; }
at() { git -C ~/src/$1 checkout -q --detach $2; }
# probe MERGE FILE: run FILE on 8-1-stable, before MERGE, at MERGE and on main
probe() { local m=$1 f=$2; at rpar $m^1; at rbis $m; for t in r81 rpar rbis rmain; do on ~/src/$t $f > /tmp/p-$t.txt 2>&1; done
 for t in rpar rbis rmain; do echo "--- r81 vs $t"; diff /tmp/p-r81.txt /tmp/p-$t.txt; done; }
# d MERGE...: the library diff of each merge
d() { for h in "$@"; do echo "######## $h $(git -C ~/src/rails log -1 --format=%b $h | sed '/^\s*$/d' | head -1)"; git -C ~/src/rails diff -U6 $h^1 $h -- ':(glob)*/lib/**' ':(glob)*/app/**' | grep -v '^index '; done; }
