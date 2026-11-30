# Runs attrfork.rb for each app in interleaved rounds: base, head, base again (the A/A), each a fresh boot with
# WORKERS forked workers, on one pinned core. The census environment of each app comes from script/census.
#
#   ruby run.rb --ruby BIN --out DIR --apps a,b --base SHA12 --head SHA12 [--rounds N] [--workers N] [--core C] [--zjit]
require "optparse"
require "json"
require "fileutils"
load File.expand_path("../../../script/census", __dir__)

opts = { rounds: 5, workers: 3, core: 3, zjit: false }
OptionParser.new do |o|
  o.on("--ruby BIN") { opts[:ruby] = _1 }
  o.on("--out DIR") { opts[:out] = _1 }
  o.on("--apps LIST") { opts[:apps] = _1.split(",") }
  o.on("--base SHA12") { opts[:base] = _1 }
  o.on("--head SHA12") { opts[:head] = _1 }
  o.on("--suffix S", "Gemfile variant suffix of a master Ruby (-ruby-REV)") { opts[:suffix] = _1 }
  o.on("--rounds N", Integer) { opts[:rounds] = _1 }
  o.on("--workers N", Integer) { opts[:workers] = _1 }
  o.on("--core C") { opts[:core] = _1 }
  o.on("--zjit") { opts[:zjit] = true }
end.parse!(ARGV)

opts[:out] = File.expand_path(opts.fetch(:out))
FileUtils.mkdir_p(opts[:out])
script = File.expand_path("attrfork.rb", __dir__)
opts.fetch(:rounds).times do |round|
  opts.fetch(:apps).each do |app|
    dir = Census.app_dir("censusbm", app)
    [["base", opts.fetch(:base)], ["head", opts.fetch(:head)], ["base2", opts.fetch(:base)]].each do |arm, sha12|
      gemfile = File.join(dir, "Gemfile.census-#{sha12}#{opts[:suffix]}")
      sha = File.read(gemfile + ".lock")[%r{^GIT\n  remote: \S*rails[^\n]*\n  revision: (\h{40})\n(?:  [^\n]*\n)*?    rails \(}, 1] or
        raise "no Rails revision in #{gemfile}.lock"
      env = Census.env_for(app, opts.fetch(:ruby), { "sha" => sha }, gemfile)
      env.merge!("ATTR_CONFIG_ZJIT" => "1", "CENSUS_MODE" => "zjit") if opts[:zjit]
      out = File.join(opts[:out], "#{app}.#{arm}.jsonl")
      log = File.join(opts[:out], "#{app}.#{arm}.log")
      ok = system(env, "taskset", "-c", opts.fetch(:core).to_s, File.join(opts.fetch(:ruby), "ruby"), script, app,
        opts.fetch(:workers).to_s, out, chdir: dir, out: [log, "a"], err: [log, "a"])
      raise "#{app} #{arm} round #{round} failed, see #{log}" unless ok
      puts "#{Time.now.utc.strftime("%H:%M:%S")} round #{round + 1} #{app} #{arm}"
    end
  end
end
