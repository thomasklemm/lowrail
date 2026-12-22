# frozen_string_literal: true

require "fileutils"
require "json"
require "tmpdir"

root = File.expand_path("..", __dir__)
env = ENV.slice("PATH", "HOME", "USER").merge("DUMMY_SECRET" => "invented", "GH_TOKEN" => "invented",
  "CENSUS_WARMUP" => "37", "SEED" => "private", "AMP_SECRET_ENV_NAMES" => "SEED",
  "RUBY_GC_HEAP_3_INIT_SLOTS" => "20000", "RUBY_GC_HEAP_INIT_BYTES" => "33554432")
check = 'abort if ENV.values_at("GH_TOKEN", "DUMMY_SECRET", "SEED").any? || ENV["CENSUS_WARMUP"] != "37"'
check += '; abort unless ENV.values_at("RUBY_GC_HEAP_3_INIT_SLOTS", "RUBY_GC_HEAP_INIT_BYTES") == %w[20000 33554432]'
Dir.mktmpdir do |dir|
  probe = File.join(dir, "probe.rb")
  File.write(probe, check)
  run = ->(*cmd) { system(env, *cmd, chdir: root, unsetenv_others: true, exception: true) }
  run.call(RbConfig.ruby, "script/upstream-bench", "--worker", "objects", probe)
  run.call("bash", "-c", 'root=$PWD; source script/measurement_env.sh; exec "$@"', "bash", RbConfig.ruby, probe)
  %w[census cpu-census ruby-differential gem-differential rails-main-boot profile-hotlines].each do |tool|
    run.call(RbConfig.ruby, "-e", 'load ARGV.shift; system(*ARGV, exception: true)', "script/#{tool}", RbConfig.ruby, probe)
  end

  FileUtils.mkdir_p(["lib", "harness"].map { File.join(dir, _1) })
  FileUtils.touch(File.join(dir, "lib/harness.rb"))
  harness = File.join(dir, "harness/calls.rb")
  FileUtils.cp(File.join(root, "bench/upstream/ruby_bench_cfunc_calls.rb"), harness)
  env["CFUNC_CALLS_JSON"] = File.join(dir, "calls.json")
  run.call(RbConfig.ruby, "-r#{harness}", "-e", 'def ENV.inspect = raise; run_benchmark(1) { ENV["DUMMY_SECRET"]; 1.to_s }')
  calls = JSON.parse(File.read(env["CFUNC_CALLS_JSON"])).fetch("per_itr")
  abort unless calls.values_at("ENV.[]", "Integer#to_s") == [1, 1]
end
