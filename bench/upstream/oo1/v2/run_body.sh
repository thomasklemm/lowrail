#!/usr/bin/env bash
# OO1 per-call body numbers on the a1.xxlarge orb: oo1_body2.rb, Rails main against the branch.
# benchmark-ips first, alone on CPU 14 (its sibling idle), best of 3 rounds per mode; then Callgrind.
# Ruby 4.0.10 is one build with YJIT and ZJIT (build_4010_zjit.sh); master 0d399335b7 for ZJIT reference.
cd "$(dirname "$0")/../../../.."
out=bench/upstream/oo1/v2/body
[ -e $out ] && exec sleep infinity # a service restart after the run must not rerun it
mkdir -p $out
r4=$HOME/rubies/4.0.10-zjit/bin/ruby rm=$HOME/rubies/master-0d399335b7/bin/ruby
drv=$("$HOME/.local/bin/mise" where ruby@4.0.10)/bin/ruby
common=(--base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 --gems activesupport --names main,branch bench/upstream/oo1/oo1_body2.rb)
for m in interp yjit zjit; do
  $drv script/upstream-bench --out $out/ips-4.0.10-$m --ruby $r4 --modes "" --ips 3 --ips-mode $m --core 14 "${common[@]}"
done
$drv script/upstream-bench --out $out/ips-master-zjit --ruby $rm --modes "" --ips 3 --ips-mode zjit --core 14 "${common[@]}"
$drv script/upstream-bench --out $out/cg-4.0.10 --ruby $r4 --valgrind ~/w/valgrind-brk512 --modes interp,yjit,zjit "${common[@]}" &
$drv script/upstream-bench --out $out/cg-master-0d399335b7 --ruby $rm --valgrind ~/w/valgrind-brk512 --modes zjit "${common[@]}" &
wait
echo BODYDONE > $out/done
exec sleep infinity
