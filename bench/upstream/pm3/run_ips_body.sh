#!/usr/bin/env bash
# The body scripts rf1_ips.rb and pm3_ips.rb, YJIT on Ruby 4.0.10, core 2, 5 rounds of main / branch / main (A/A);
# the body shows the best main and branch output. Run with nothing else on the orb.
set -u
cd "$(dirname "$0")/../../.."
export PATH=$HOME/.local/bin:$PATH
R="mise exec ruby@4.0.10 --"
for item in rf1:rails-rf1 pm3:rails-pm3; do
  id=${item%%:*} branch=${item#*:}
  out=bench/upstream/$id/body/${id^^}-ips-body; mkdir -p $out
  for r in 1 2 3 4 5; do
    for side in main:rails-main branch:$branch main2:rails-main; do
      RAILS=$HOME/w/${side#*:} taskset -c 2 $R ruby --yjit bench/upstream/$id/${id}_ips.rb > $out/r$r-${side%%:*}.txt 2>&1
    done
  done
done
