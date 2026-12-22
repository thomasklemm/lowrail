#!/usr/bin/env bash
# usage: newapp.sh RUBYLABEL RAILSVER   default `rails new` app on a released Rails, then the steps a user runs
rl=$1 v=$2
. ~/src/runs/env.sh $rl
unset BUNDLER_VERSION
unset BUNDLE_PATH; export GEM_HOME=$HOME/src/newapp-gems-$rl; export PATH=$GEM_HOME/bin:$PATH
out=$HOME/src/runs/newapp/$rl-$v; rm -rf $out; mkdir -p $out
app=$HOME/src/newapps/$rl-$v; rm -rf $app; mkdir -p $(dirname $app)
step() { name=$1; shift; s=$(date +%s); ( "$@" ) > $out/$name.log 2>&1; st=$?; echo "$name status=$st secs=$(( $(date +%s)-s ))" >> $out/summary.txt; return $st; }
step gem-install gem install rails -v $v --no-document || exit 1
step new rails _${v}_ new $app || exit 1
cd $app
step scaffold bin/rails g scaffold Post title:string body:text published:boolean
step db bin/rails db:prepare
step test bin/rails test
step eager bin/rails runner 'Rails.application.eager_load!; puts Post.create!(title: "x", body: "y").to_json; puts ActiveSupport::JSON.decode(%q({"a":1})); puts Post.all.as_json.to_json'
step assets env SECRET_KEY_BASE_DUMMY=1 RAILS_ENV=production bin/rails assets:precompile
port=$((3100 + RANDOM % 800))
bin/rails server -p $port > $out/server.log 2>&1 & pid=$!
for i in $(seq 1 60); do curl -sf -o /dev/null http://127.0.0.1:$port/up && break; sleep 1; done
step request bash -c "curl -sf http://127.0.0.1:$port/posts -o /dev/null -w '%{http_code}\n' && curl -sf http://127.0.0.1:$port/posts.json"
kill $pid; wait $pid 2>/dev/null
cp Gemfile.lock $out/Gemfile.lock
echo DONE >> $out/summary.txt
