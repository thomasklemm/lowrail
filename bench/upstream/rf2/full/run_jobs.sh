#!/usr/bin/env bash
# RF2 full run, Active Job: rf2_job_info.rb and rf2_job_warn.rb (one enqueue and one execute of a serialized job,
# logger at info or warn) through upstream-bench, Rails trees ~/w/rails-main against ~/w/rails-{L,H2,U} (setup.sh
# trees), interp and yjit on 4.0.10 (cell 4010), zjit on master 0d399335b7 (cell zjit). One upstream-bench per cell,
# all in parallel; starts are staggered so their bundle installs don't race on one gem directory.
#   bench/upstream/rf2/full/run_jobs.sh [4010|zjit]...   (default both; SHAPES default "L H2 U")
set -u
cd "$(dirname "$0")/../../../.."
export PATH=$HOME/.local/bin:$PATH
OUT=${OUT:-/tmp/rf2full/jobs}
mkdir -p $OUT
cells=("$@"); [ ${#cells[@]} -gt 0 ] || cells=(4010 zjit)
for cell in "${cells[@]}"; do
  case $cell in
    4010) ruby=4.0.10; modes=interp,yjit ;;
    zjit) ruby=$HOME/rubies/master-0d399335b7/bin/ruby; modes=zjit ;;
  esac
  for shape in ${SHAPES:-L H2 U}; do
    for level in info warn; do
      mise exec ruby@4.0.10 -- script/upstream-bench --gems activesupport,activemodel,activejob,actionpack,actionview,railties \
        --valgrind $HOME/w/valgrind-brk512 -n 500 --warmup 1000 --names main,$shape --ruby $ruby --modes $modes \
        --base $HOME/w/rails-main --candidate $HOME/w/rails-$shape \
        --out $OUT/$shape-$level-$cell bench/upstream/rf2/rf2_job_$level.rb > $OUT/$shape-$level-$cell.log 2>&1 &
      sleep 20
    done
  done
done
wait
