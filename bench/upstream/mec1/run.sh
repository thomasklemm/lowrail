#!/usr/bin/env bash
set -euo pipefail
# From the root after script/census setup --apps blog --corpus censusmecPIN
s=$PWD/.amp/in/orb-backup
source bench/upstream/census14/heap.sh
export PATH=$1/bin:$PATH VALGRIND_PREFIX=$s/vgc CENSUS_MODE=$3
export MEC_LABEL=censusmec$2 MEC_APP=${5:-blog}
mkdir -p "$s/raw/$2"
if [[ $3 != count ]]; then
  export CENSUS_CPU_EXT=$(ruby -e 'load "script/cpu-census"; puts CpuCensus.extension(File.dirname(RbConfig.ruby), ARGV.first)' "$s" | tail -1)
fi
ruby -e 'load "script/census"
  app = ENV.fetch("MEC_APP")
  label = ENV.fetch("MEC_LABEL")
  dir = Census.app_dir(label, app)
  env = Census.env_for(app, File.dirname(RbConfig.ruby), Census.state(label, app)["base"], Dir[dir + "/Gemfile.census-*"].reject { _1.end_with?(".lock") }.fetch(0))
  mode = ENV.fetch("CENSUS_MODE")
  if mode == "count"
    env["CENSUS_MODE"] = "interpreter"
    exec(env, RbConfig.ruby, "-rbundler/setup", File.expand_path("bench/upstream/mec1/count.rb"), ARGV.last, chdir: dir)
  end
  flags = mode == "interpreter" ? [] : ["--#{mode}"]
  exec(env, ENV.fetch("VALGRIND_PREFIX") + "/bin/valgrind", "--tool=callgrind", "--instr-atstart=no", "--max-threads=2000",
    "--smc-check=all", "--callgrind-out-file=/dev/null", RbConfig.ruby, *flags, "-rbundler/setup", File.expand_path("bench/upstream/mec1/price.rb"), chdir: dir)' "${4:-default}" > "$s/raw/$2/$3-${4:-default}${5:+-$5}.jsonl"
