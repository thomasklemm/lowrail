# main, 8.1, main, 8.1 in time; prints TSV
export PATH=/tmp/r410/inst/bin:/usr/local/bin:/usr/bin:/bin BUNDLE_WITHOUT=job:cable:storage:lint:mdl:view:doc:rubocop
h=$(cd "$(dirname "$0")" && pwd); cd /tmp/now
for mode in yjit interp; do f=; [ $mode = yjit ] && f=--yjit
for p in main:/tmp/c82-main rel81:/tmp/rel-81 mainB:/tmp/c82-main rel81B:/tmp/rel-81; do
RAILS_TREE=${p#*:} MODE=$mode LABEL=${p%%:*} ONLY="${ONLY:-^(find|where load 20|dup|dom_id|marshal|lease_connection|with_connection|transaction|nested transaction|update unchanged|left_joins count|has_many build|has_many post_ids|eager_load limit joined order|eager_load distinct pluck|eager_load maximum|job enqueue|mail deliver_later|select_all|ids|joins through|button_to|to_query)$}" bundle exec ruby -W0 $f $h/time82.rb
done; done
