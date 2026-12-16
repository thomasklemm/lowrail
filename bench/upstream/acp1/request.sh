#!/usr/bin/env bash
set -euo pipefail

# From the repository root, after censusacp setup.
s=$PWD/.amp/in/orb-backup
source bench/upstream/census14/heap.sh
export PATH=$s/r$1/install/bin:$PATH VALGRIND_PREFIX=$s/vgc
export ACP_BASE=$s/rails ACP_INIT=$s/init ACP_LABEL=censusacp
sampler=b2013a25bb5a
if [[ $1 == m ]]; then sampler=d3e29063d787; ACP_LABEL=censusacpm; fi
export CENSUS_CPU_EXT=$s/pages/sampler-$sampler/census_cpu_sampler.so
export CENSUS_MODE=$2 CENSUS_WARMUP=200 CENSUS_REQUESTS=5 CENSUS_CPU_INTERVAL=536870912
export CENSUS_ONLY='perform SendSingleTriageEmailJob'
export LD_PRELOAD=$s/acp.so
out=$s/raw/whole/$1-$2
mkdir -p "$out"
for variant in base init base2; do
  ruby -e 'load "script/census"
    app = "codetriage"
    label = ENV.fetch("ACP_LABEL")
    dir = Census.app_dir(label, app)
    env = Census.env_for(app, File.dirname(RbConfig.ruby), Census.state(label, app)["base"], Dir[dir + "/Gemfile.census-*"].reject { _1.end_with?(".lock") }.fetch(0))
    mode = ENV.fetch("CENSUS_MODE")
    flags = mode == "interpreter" ? [] : ["--#{mode}"]
    out, variant = ARGV
    exec(env, ENV.fetch("VALGRIND_PREFIX") + "/bin/valgrind", "--tool=callgrind", "--instr-atstart=no", "--max-threads=2000",
      "--smc-check=all", "--callgrind-out-file=#{out}/#{variant}.cg", RbConfig.ruby, *flags, "-rbundler/setup", File.expand_path("bench/upstream/acp1/request.rb"),
      app, "#{out}/#{variant}.json", variant, chdir: dir)' "$out" "$variant" > "$out/$variant.log" 2>&1
done
