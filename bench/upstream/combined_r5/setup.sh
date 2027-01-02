#!/usr/bin/env bash
# setup.sh LANE APPS...: one app at a time, clean environment.
cd /home/user/workspace/repo
main=789de24219c651d2d425fbf6b7985708c5047858
rb=$HOME/.local/share/mise/installs/ruby/4.1.0/bin
run() { env -i HOME="$HOME" USER=user LANG=C.UTF-8 PATH="$rb:$HOME/.local/bin:$HOME/.cargo/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" "$@"; }
for app in "$@"; do
  extra=(); case $app in writebook|mastodon|lobsters) extra=(--ruby-overlays fixtures/corpus/frontier-master);; esac
  run script/census setup --rails $main --ruby 4.1.0 --apps $app "${extra[@]}" > /tmp/setup-$app.log 2>&1
  echo "$app exit $?" >> ~/w/out/ready
done; sleep infinity
