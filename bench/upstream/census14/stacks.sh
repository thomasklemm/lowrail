#!/usr/bin/env bash
# Sampled stacks on main 439aad5ac9 for census 14's hot sites, one cpu-census run
# per workload (CENSUS_CPU_STACKS keeps one window), then callers.rb per pattern.
# Diagnostic labels s14-*, not census labels. CORPUS: census14s for SQLite apps
# while the census runs; census for the PostgreSQL apps afterwards.
set -u
cd /home/user/workspace/repo
export PATH=$HOME/.local/bin:$PATH
. bench/upstream/census14/heap.sh
MAIN=rails/rails@439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7
OUT=.lowrail/private/cpu-stacks14
DATA=docs/upstream/data/rails-main-census-14/callers
mkdir -p $OUT $DATA
while IFS='|' read -r corpus app workload patterns; do
  [ -z "$app" ] && continue
  slug=$(echo "$app-$workload" | tr -c 'A-Za-z0-9\n' '-' | tr -s '-')
  stacks=$PWD/$OUT/$slug.json
  if [ ! -e "$stacks" ]; then
    CENSUS_CPU_STACKS=$stacks mise exec ruby@4.0.10 -- script/cpu-census run --corpus "$corpus" --ruby 4.0.10 --out $OUT \
      --label "s14-$slug" --rails $MAIN --apps "$app" --modes interp --jobs 1 --only "$workload"
  fi
  for pat in $patterns; do
    mise exec ruby@4.0.10 -- ruby bench/upstream/census12/callers.rb "$stacks" "$pat" 2
  done > $DATA/$slug.txt
done < "${1:-/dev/stdin}"
