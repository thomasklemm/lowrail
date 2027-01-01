#!/usr/bin/env bash
# build.sh: eleven Rubies, same configure options, equal-length paths, one after another.
set -euo pipefail
git=$HOME/src/ruby-git; rb=$HOME/rb
export PATH="$($HOME/.local/bin/mise where ruby@4.0.7)/bin:$HOME/.cargo/bin:$PATH"
unset RUBYOPT
BASE=7bc5bc38c75eccea7475307a0adc71525b039ffc
HEAD=b89d6f7828462fcf266c27f17c89be728ea74026
MASTER=70bf1e6a5b400329daf82541f57fa22bb5600ecb
OLDBASE=274cfe719ad275bcd66bd8c7201ff871e217c9a2
OLDHEAD=5fc1871eec45270a068d2ecba6654eef979c5f6e
REL=a704b7cd95a42cc0cf5f307137bf3aac0285b915
wt() { [ -d "$rb/src/$1" ] || git -C $git worktree add --quiet --detach "$rb/src/$1" "$2"; }
wt base-a $BASE; wt base-b $BASE; wt head-x $HEAD
wt mast-a $MASTER; wt mast-b $MASTER; wt merged $MASTER
wt oldpat $BASE; wt nov-ba $OLDBASE; wt nov-hd $OLDHEAD; wt rel410 $REL
id=(-c user.name=bench -c user.email=bench@localhost)
if [ "$(git -C $rb/src/merged rev-parse HEAD)" = $MASTER ]; then
  git -C $rb/src/merged "${id[@]}" merge --quiet --no-edit $HEAD; fi
# November's patch (5fc1871eec, vm_backtrace.c and the benchmark only) on today's merge base
if [ "$(git -C $rb/src/oldpat rev-parse HEAD)" = $BASE ]; then
  git -C $git diff $OLDBASE $OLDHEAD -- vm_backtrace.c benchmark | git -C $rb/src/oldpat apply --3way --index
  git -C $rb/src/oldpat "${id[@]}" commit --quiet -m "November patch on the December base"; fi
for n in ${*:-base-a base-b head-x mast-a mast-b merged oldpat nov-ba nov-hd rel410}; do
  [ -x $rb/ins/$n/bin/ruby ] && continue
  echo "== $n $(git -C $rb/src/$n rev-parse HEAD) $(date -u +%T)"
  ( cd $rb/src/$n; [ -x configure ] || ./autogen.sh
    mkdir -p $rb/bld/$n; cd $rb/bld/$n
    $rb/src/$n/configure --prefix=$rb/ins/$n --enable-yjit --enable-zjit --disable-install-doc
    make -j16; make install ) > $rb/$n.log 2>&1 || { echo "FAILED $n"; tail -5 $rb/$n.log; exit 1; }
  $rb/ins/$n/bin/ruby -v
done
echo ALL-BUILT
