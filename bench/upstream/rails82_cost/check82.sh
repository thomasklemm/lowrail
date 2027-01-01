export PATH=/tmp/r410/inst/bin:/usr/local/bin:/usr/bin:/bin BUNDLE_WITHOUT=job:cable:storage:lint:mdl:view:doc:rubocop
here=$(cd "$(dirname "$0")" && pwd); cd /tmp/now/activerecord
for mode in "" --yjit; do for pair in main:/tmp/c82-main rel81:/tmp/rel-81 rin1:/tmp/c82-rin1 rin1v:/tmp/c82-rin1v mainB:/tmp/c82-main rel81B:/tmp/rel-81; do
  r=${pair#*:}; I=; for c in activerecord activemodel activesupport actionview; do I="$I -I$r/$c/lib"; done
  TREE=$r LABEL=${pair%%:*} bundle exec ruby -W0 $mode $I "$here/check82.rb"
done; done
