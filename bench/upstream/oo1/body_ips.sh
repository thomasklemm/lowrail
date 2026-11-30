#!/usr/bin/env bash
# OO1 benchmark-ips for the body: oo1_body.rb, best of 3 base/candidate/base rounds on CPU 14 (its SMT sibling idle),
# 4.0.10 no JIT and YJIT, then master 0d399335b7 ZJIT.
cd "$(dirname "$0")/../../.."
r4=$("$HOME/.local/bin/mise" where ruby@4.0.10)/bin/ruby
for m in interp yjit; do
  $r4 script/upstream-bench --out bench/upstream/oo1/body/ips-4.0.10-$m --base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 \
    --gems activesupport --ruby $r4 --modes "" --ips 3 --ips-mode $m --core 14 --names main,branch bench/upstream/oo1/oo1_body.rb
done
$r4 script/upstream-bench --out bench/upstream/oo1/body/ips-master-zjit --base ~/w/rails-oo1-base --candidate ~/w/rails-oo1 \
  --gems activesupport --ruby ~/rubies/master-0d399335b7/bin/ruby --modes "" --ips 3 --ips-mode zjit --core 14 --names main,branch bench/upstream/oo1/oo1_body.rb
