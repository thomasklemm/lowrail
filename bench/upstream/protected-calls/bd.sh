#!/usr/bin/env bash
# bd.sh OUTDIR : benchmark-driver wall time for vm_call_protected.yml, pinned to one core (CPU ${CPU:-2}),
# --repeat-count 10 with ruby/ruby's make benchmark output options (--output=markdown --output-compare -v), interpreter and --zjit: master vs proto, master vs proto2, and the A/A master vs master. Run on an otherwise idle orb.
here=$(cd "$(dirname "$0")" && pwd); out=$1; mkdir -p "$out"
export PATH=$("$HOME/.local/bin/mise" where ruby@4.0.9)/bin:$PATH
M=~/rubies/master-fb69fe293b/bin/ruby P=~/rubies/proto-fb69fe293b/bin/ruby P2=~/rubies/proto2-fb69fe293b/bin/ruby
run() { # NAME EXEC1 EXEC2
  local name=$1; shift
  taskset -c "${CPU:-2}" benchmark-driver "$here/vm_call_protected.yml" --repeat-count 10 --output=markdown --output-compare -v -e "$1" -e "$2" > "$out/$name.txt" 2>&1
  echo "$name exit $?"
}
for mode in interp zjit; do
  f=; [ $mode = zjit ] && f=" --zjit"
  run "$mode-master-proto" "master::$M$f" "proto::$P$f"
  run "$mode-master-proto2" "master::$M$f" "proto2::$P2$f"
  run "$mode-aa" "master::$M$f" "master2::$M$f"
done
