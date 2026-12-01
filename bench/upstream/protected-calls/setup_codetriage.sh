#!/usr/bin/env bash
# CodeTriage gap: bluecloth 2.2.0 does not build on Ruby master, so it is counted on Ruby 4.0.10 (a704b7cd95) with
# count.patch (applies unchanged there), census 14's setup (bench/upstream/census14/setup.sh) on Rails main 439aad5ac9.
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
mise exec ruby@4.0.9 -- script/census setup --corpus census14ct --ruby ~/rubies/count-4.0.10 \
  --rails 439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7 --apps codetriage
echo "setup exit $?"
mise exec ruby@4.0.9 -- ruby bench/upstream/protected-calls/count.rb census14ct codetriage ~/rubies/count-4.0.10/bin \
  "${OUT:-/tmp/pc}/census/codetriage-4.0.10.json"
echo "count exit $?"
