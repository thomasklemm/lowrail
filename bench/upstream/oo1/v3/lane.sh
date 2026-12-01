#!/usr/bin/env bash
# One whole-request Callgrind lane for OO1 round 3: one app copy, one Ruby and mode, fresh processes in the order
# base, head, head, base (the two base runs and the two head runs are the A/A), each from the database the setup
# left (storage/ is restored before every process).
#   lane.sh OUT CORPUS APP RUBY MODE 'WORKLOAD,WORKLOAD,...'
# OO1_HEAD replaces the head commit (the layout control, sham.sh). OO1_REDIS_DB gives the lane its own Redis database
# (REDIS_URL), emptied before every process, for apps that cache in Redis.
# Output: OUT/APP-MODE-RUBY/{base1,head1,head2,base2}.json, their Callgrind dumps (.cg.PID.N) and logs.
set -uo pipefail
out=$1 corpus=$2 app=$3 ruby=$4 mode=$5 only=$6
root=/home/user/workspace/repo
base=eeab6b0037676b31eac6bb7dc4c74f29ca339033 head=${OO1_HEAD:-a8d730f34b0c3ea1321034cb8710c9a883e25734}
copy=$root/.corpus/$corpus-$app
dir=$out/$app-$mode-$ruby
mkdir -p "$dir"
case $mode in interp) flags=() ;; yjit) flags=(--yjit) ;; zjit) flags=(--zjit --zjit-exec-mem-size=512 --zjit-mem-size=1024) ;; esac
[ -d "$copy/storage.pristine" ] || cp -a "$copy/storage" "$copy/storage.pristine"
for run in base1 head1 head2 base2; do
  json=$dir/$run.json
  [ -f "$json" ] && continue
  sha=$base; [ "${run%?}" = head ] && sha=$head
  rm -rf "$copy/storage" && cp -a "$copy/storage.pristine" "$copy/storage"
  [ -n "${OO1_REDIS_DB:-}" ] && redis-cli -n "$OO1_REDIS_DB" flushdb > /dev/null
  s=$(date +%s)
  (cd "$root" && ulimit -d unlimited && env -u RUBYOPT -u GEM_HOME -u GEM_PATH -u RAILS_LOG_LEVEL \
    PATH="$HOME/rubies/$ruby/bin:$PATH" RUBY_YJIT_ENABLE=0 RUBY_ZJIT_ENABLE=0 CENSUS_LOGGING=generated \
    RUBY_GC_HEAP_INIT_BYTES=33554432 ${OO1_REDIS_DB:+REDIS_URL=redis://localhost:6379/$OO1_REDIS_DB} OO1_CORPUS=$corpus OO1_APP=$app OO1_ONLY="$only" OO1_SHA=$sha OO1_OUT="$json" \
    "$HOME/w/valgrind-brk512/bin/valgrind" --tool=callgrind --instr-atstart=no --smc-check=all-non-file \
    --callgrind-out-file="$dir/$run.cg.%p" --log-file="$dir/$run.valgrind.log" \
    "$HOME/rubies/$ruby/bin/ruby" -I "$HOME/w/cgext-oo1-$ruby" "${flags[@]}" bench/upstream/oo1/v3/request_ir.rb \
    > "$dir/$run.log" 2>&1)
  echo "$(date -u +%T) $app $mode $ruby $run exit $? $(( $(date +%s) - s ))s"
  for f in "$dir/$run.cg."*; do [[ $f =~ \.cg\.[0-9]+$ ]] && rm -f "$f"; done # the exit dump, not a client dump
done
