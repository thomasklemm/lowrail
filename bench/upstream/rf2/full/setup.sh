#!/usr/bin/env bash
# RF2 full run (2026-12-01): Rails trees main (eeab6b0037), L (c1424a200d, = main + ../shape-L-c1424a200d.diff),
# H2 and U (main + ../shape-H2-8721dc55a6.diff or ../shape-U-087a3fa4de.diff, committed locally; U only for the
# census and the job cells), and one request-floor app copy per tree but U (plus its
# :fatal copy) with the Gemfile path pointing at that tree, bundled for Ruby 4.0.10 and master 0d399335b7.
# Run after bench/upstream/zjit_gap_bet/setup.sh ruby, script/bench-valgrind ~/w/valgrind-brk512 and
# bench/upstream/request_floor/setup.sh eeab6b0037676b31eac6bb7dc4c74f29ca339033 (~/w/floorapp, ~/w/floorapp-fatal).
#   bench/upstream/rf2/full/setup.sh [trees|apps|bundle-master]...
set -euo pipefail
MAIN=eeab6b0037676b31eac6bb7dc4c74f29ca339033
L=c1424a200d3ed8688c9ebe0d6ba28b00ffb23c4d
root=$(cd "$(dirname "$0")/../../../.." && pwd)
export PATH=$HOME/.local/bin:$PATH
MASTER=$HOME/rubies/master-0d399335b7/bin
steps=("$@"); [ ${#steps[@]} -gt 0 ] || steps=(trees apps bundle-master)
for step in "${steps[@]}"; do
  case $step in
  trees)
    for t in main L H2 U; do
      [ -d ~/w/rails-$t ] || git -C "$root/.corpus/rails" worktree add -q --detach ~/w/rails-$t $MAIN
    done
    (cd ~/w/rails-L && { git cat-file -e $L^{commit} 2>/dev/null || git fetch -q --depth 2 https://github.com/thomasklemm/rails thomasklemm/rf2-preview; } &&
      git checkout -q --detach $L)
    for s in H2:shape-H2-8721dc55a6 U:shape-U-087a3fa4de; do
      t=${s%%:*}
      [ "$(git -C ~/w/rails-$t rev-parse HEAD)" = $MAIN ] || continue
      (cd ~/w/rails-$t && git apply "$root/bench/upstream/rf2/${s#*:}.diff" &&
        git -c user.name="Thomas Klemm" -c user.email=github@tklemm.eu -c commit.gpgsign=false commit -qam "RF2 ${s#*:}")
    done
    for t in main L H2 U; do echo "rails-$t $(git -C ~/w/rails-$t rev-parse HEAD)"; done
    ;;
  apps)
    for t in ${APP_TREES:-main L H2}; do
      for v in "" -fatal; do
        dst=~/w/floor-$t$v
        rm -rf "$dst" && cp -r ~/w/floorapp$v "$dst"
        sed -i "s|path: \"/home/user/w/rails-main\"|path: \"$HOME/w/rails-$t\"|" "$dst/Gemfile"
        sed -i "s|remote: /home/user/w/rails-main\$|remote: $HOME/w/rails-$t|" "$dst/Gemfile.lock"
        (cd "$dst" && mise exec ruby@4.0.10 -- bundle install --quiet)
        echo "$dst: $(grep -m1 'path:' "$dst/Gemfile" | xargs) / lock $(grep -m1 'remote:' "$dst/Gemfile.lock")"
      done
    done
    ;;
  bundle-master)
    for t in ${APP_TREES:-main L H2}; do for v in "" -fatal; do
      (cd ~/w/floor-$t$v && PATH=$MASTER:$PATH bundle install --quiet)
      echo "floor-$t$v (master): lock $(grep -m1 'remote:' ~/w/floor-$t$v/Gemfile.lock)"
    done; done
    ;;
  esac
done
