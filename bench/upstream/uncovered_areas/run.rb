#!/usr/bin/env ruby
# frozen_string_literal: true

# run.rb OUT COMMAND AREA APP MODE RUN [ARM]   COMMAND probe, profile, counts or wall; RUN names the repeat.
# KEY=VALUE arguments (CENSUS_ONLY=..., SURVEY_ROUNDS=..., an app's variables) go to the app process.
# Copies come from script/census setup; RAILS and RUBY pick another commit or Ruby.
vars, args = ARGV.partition { _1.match?(/\A[A-Z_0-9]+=/) }
vars = vars.to_h { _1.split("=", 2) }
ruby = vars.delete("RUBY") || "4.1.0"
rails = vars.delete("RAILS")
core = vars.delete("CORE")
load File.expand_path("../../../script/cpu-census", __dir__)
out, command, area, app, mode, run, arm = args
mode = Census::MODES.fetch(mode)
bin = Census.ruby_bin(ruby)
rails = rails ? Census.resolve_rails(rails) : Census.state("census", app).fetch("base")
Census.check_services([app])
# lograge before 0.16.0 doesn't remove Rails main's own lines, so every app that logs through it takes the release that does.
lograge = Census.resolve_rails("roidrage/lograge@v0.16.0", nil)
gemfile = Census.variant("census", app, rails, bin, area == "logging" ? { "lograge" => lograge } : {})
json = File.join(File.expand_path(out), "#{[(command if %w[wall counts].include?(command)), area, app, mode, arm, run].compact.join("-")}.json")
exit if File.exist?(json)
FileUtils.mkdir_p(File.dirname(json))
env = Census.env_for(app, bin, rails, gemfile).merge("CENSUS_MODE" => mode, "SURVEY_AREA" => area, "SURVEY_ARM" => arm,
  "RUBY_GC_HEAP_INIT_BYTES" => "67108864")
# Logs as generated, except where the arm is the census's :fatal.
if area == "logging" && arm != "fatal"
  env.merge!("CENSUS_LOGGING" => "generated", "RAILS_LOG_LEVEL" => nil)
end
harness = File.join(__dir__, "harness.rb")
cmd = [File.join(bin, "ruby"), "-rbundler/setup", *Census::FLAGS.fetch(mode), harness, command, app, json]
cmd = ["taskset", "-c", core, *cmd] if core
if %w[profile counts].include?(command)
  env["CENSUS_CPU_EXT"] = CpuCensus.extension(bin, File.expand_path(out))
  cmd = [File.join(CpuCensus.prefix, "bin/valgrind"), "--tool=callgrind", "--instr-atstart=no", "--collect-atstart=yes",
    "--max-threads=2000", "--callgrind-out-file=/tmp/survey-%p.out", *cmd]
end
env.merge!(vars)
ok = system(env, "sh", "-c", 'ulimit -d unlimited; exec "$@"', "sh", *cmd, chdir: Census.app_dir("census", app),
  out: json.sub(/\.json\z/, ".log"), err: %i[child out])
puts "#{File.basename(json)} #{ok && File.exist?(json) ? "ok" : "FAILED"} #{Time.now.utc.strftime("%T")}"
