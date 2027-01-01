# main and lease-owner.patch in turn, four runs a side, both modes
export PATH=/tmp/r410/inst/bin:/usr/local/bin:/usr/bin:/bin BUNDLE_WITHOUT=job:cable:storage:lint:mdl:view:doc:rubocop
h=$(cd "$(dirname "$0")" && pwd); cd /tmp/now
for m in yjit interp; do f=; [ $m = yjit ] && f=--yjit
for i in 1 2 3 4; do for t in main lease; do RAILS_TREE=/tmp/c82-$t MODE=$m LABEL=$t$i ONLY='^(lease_connection|with_connection|transaction|find)$' bundle exec ruby -W0 $f $h/time82.rb; done; done; done
