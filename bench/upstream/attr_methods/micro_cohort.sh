# Micro CPU cohort: N fresh models (18 attributes) define their attribute methods, per process; arms main, cand, main (A/A).
# Needs ~/micro-main and ~/micro-cand, each a Gemfile with activesupport/activemodel/activerecord from that Rails tree.
# usage: attrdef_cohort.sh RUBYBIN CORE REPS "modes..."  -> lines: mode tree us/attr objs/attr
R=$1; CORE=$2; REPS=$3; MODES=$4
for i in $(seq $REPS); do for m in $MODES; do for d in main cand main; do
  f=""; [ "$m" = interp ] || f="--$m"
  out=$(cd ~/micro-$d && PATH=$R:$PATH N=400 taskset -c $CORE ruby $f ~/workspace/repo/bench/upstream/attr_methods/micro.rb)
  echo "$m $d $out"
done; done; done
