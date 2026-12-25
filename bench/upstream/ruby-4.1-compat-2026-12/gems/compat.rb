# Ruby 4.1 gem compatibility runner (docs/upstream/ruby-4.1-gems-2026-12.md).
#
#   ruby compat.rb run GEM...     install, load and suite on every label (resumable)
#   ruby compat.rb jit GEM...     add the master --zjit and --yjit suite passes
#   ruby compat.rb queue FILE N   run the gems listed in FILE, N gems at a time
#
# For each gem: the latest rubygems.org release is installed with its dependencies
# into a fresh GEM_HOME per Ruby and required; the gem's repository is cloned at
# the release tag and its own suite runs with its own lockfile (when the repository
# commits none, the one resolved on 4.0.10 is used for every Ruby). Each Ruby gets
# its own checkout and bundle path. Overrides live in overrides.rb.
require "json"
require "open3"
require "fileutils"
require "net/http"
require_relative "overrides"

ROOT = File.expand_path(ENV.fetch("COMPAT_ROOT", "~/src/compat"))
RUBIES = {
  "r4010" => File.expand_path("~/.local/share/mise/installs/ruby/4.0.10/bin"),
  "preview2" => File.expand_path("~/rubies/preview2/bin"),
  "master" => File.expand_path("~/rubies/master/bin"),
  "r410" => File.expand_path("~/rubies/4.1.0/bin"),
}
# Labels a run covers and the build the JIT passes use; the census gems ran on r4010 and r410.
LABELS = ENV.fetch("COMPAT_LABELS", "r4010,preview2,master").split(",")
JIT_BASE = ENV.fetch("COMPAT_JIT_BASE", "master")
JIT = { "zjit" => "--zjit", "yjit" => "--yjit" }
SUITE_TIMEOUT = 2400

def sh(cmd, log:, chdir: ROOT, env: {}, timeout: SUITE_TIMEOUT)
  FileUtils.mkdir_p(File.dirname(log))
  t = Time.now
  status = nil
  File.open(log, "w") do |f|
    f.puts "$ #{cmd}"
    f.flush
    pid = Process.spawn(env, "timeout", "-k", "30", timeout.to_s, "bash", "-c", cmd,
                        chdir: chdir, out: f, err: f, pgroup: true)
    _, st = Process.wait2(pid)
    status = st.exitstatus
  end
  [status, (Time.now - t).round]
end

def api(path)
  JSON.parse(Net::HTTP.get(URI("https://rubygems.org/api/v1/#{path}")))
end

def meta(gem)
  path = "#{ROOT}/meta/#{gem}.json"
  return JSON.parse(File.read(path)) if File.exist?(path)
  info = api("gems/#{gem}.json")
  o = OVERRIDES.fetch(gem, {})
  repo = o[:repo] || [info["source_code_uri"], info["homepage_uri"], info["bug_tracker_uri"]].compact
    .map { |u| u[%r{github\.com/[\w.-]+/[\w.-]+}] }.compact.first&.sub(/\.git\z/, "")
  m = { "gem" => gem, "version" => o[:version] || info["version"], "repo" => repo }
  FileUtils.mkdir_p(File.dirname(path))
  File.write(path, JSON.pretty_generate(m))
  m
end

def find_tag(m)
  url = "https://#{m['repo']}"
  tags = `git ls-remote --tags #{url} 2>/dev/null`.lines.map { |l| l.split("\t")[1].strip.sub("refs/tags/", "").sub(/\^\{\}\z/, "") }.uniq
  v, n = m["version"], m["gem"]
  cands = [OVERRIDES.dig(n, :tag), "v#{v}", v, "#{n}-#{v}", "#{n}-v#{v}", "#{n}/v#{v}", "#{n}/#{v}", "#{n}@#{v}",
           "release-#{v}", "v#{v.tr('.', '_')}", "#{n}_#{v.tr('.', '_')}"].compact
  cands.find { |c| tags.include?(c) }
end

def prepare(gem)
  m = meta(gem)
  src = "#{ROOT}/src/#{gem}"
  unless File.exist?("#{src}/.prepared")
    raise "no repository for #{gem}" unless m["repo"]
    tag = find_tag(m)
    FileUtils.rm_rf(src)
    ref = tag ? "--branch #{tag}" : ""
    system("git clone -q --depth 1 #{ref} https://#{m['repo']} #{src}", exception: true)
    m["tag"] = tag
    m["commit"] = `git -C #{src} rev-parse HEAD`.strip
    o = OVERRIDES.fetch(gem, {})
    sub = o[:dir] || begin
      g = Dir.glob("#{src}/{,*/,*/*/}#{gem}.gemspec").min_by(&:size)
      g ? File.dirname(g).delete_prefix(src).delete_prefix("/") : ""
    end
    m["dir"] = sub
    m["lockfile"] = File.exist?(File.join(src, sub, "Gemfile.lock")) ? "repository" : "resolved on 4.0.10"
    File.write("#{ROOT}/meta/#{gem}.json", JSON.pretty_generate(m))
    FileUtils.touch("#{src}/.prepared")
  end
  m.merge(JSON.parse(File.read("#{ROOT}/meta/#{gem}.json")))
end

def env_for(label, extra = {})
  bin = RUBIES.fetch(label)
  bundler = `#{bin}/ruby -e 'print Gem::Specification.find_all_by_name("bundler").map(&:version).max'`
  { "PATH" => "#{bin}:/usr/lib/postgresql/17/bin:#{ENV['HOME']}/.cargo/bin:/usr/local/bin:/usr/bin:/bin",
    "BUNDLE_PATH" => "#{ROOT}/bundle/#{label}", "BUNDLER_VERSION" => bundler, "GEM_HOME" => nil, "GEM_PATH" => nil,
    "BUNDLE_GEMFILE" => nil, "RUBYOPT" => nil, "BUNDLE_FORCE_RUBY_PLATFORM" => nil, "MAKEFLAGS" => "-j2", "CARGO_BUILD_JOBS" => "2",
    "NOKOGIRI_USE_SYSTEM_LIBRARIES" => "1", "CI" => "true", "TZ" => "UTC", "LANG" => "C.UTF-8" }.merge(extra)
end

def result_path(gem, label) = "#{ROOT}/runs/#{gem}/#{label}/result.json"

# Released gem: install with dependencies into a fresh GEM_HOME, then require it.
def install_and_load(gem, m, label, dir)
  home = "#{dir}/gemhome"
  FileUtils.rm_rf(home)
  default_dir = `#{RUBIES[label]}/ruby -e 'print Gem.default_dir'`
  env = env_for(label, "GEM_HOME" => home, "GEM_PATH" => "#{home}:#{default_dir}", "BUNDLER_VERSION" => nil)
  reqs = Array(OVERRIDES.dig(gem, :require) || [gem, gem.tr("-", "/"), gem.tr("-", "_")].uniq)
  inst, isecs = sh("gem install --no-document #{gem} -v #{m['version']}", log: "#{dir}/install.log", env: env)
  File.write("#{dir}/load.rb", <<~RUBY)
    gem #{gem.dump}, #{m['version'].dump}
    #{OVERRIDES.dig(gem, :prelude)}
    req = #{reqs.inspect}.find do |r|
      require r
      true
    rescue LoadError => e
      raise unless e.path == r
      false
    end
    abort "no require path for #{gem}" unless req
    puts "loaded #{gem} \#{Gem.loaded_specs[#{gem.dump}].version} via \#{req}"
  RUBY
  load, = sh("ruby #{dir}/load.rb", log: "#{dir}/load.log", env: env, timeout: 300)
  { "install" => inst, "install_secs" => isecs, "load" => load }
end

def suite_cmd(gem, wd)
  o = OVERRIDES.fetch(gem, {})
  return o[:cmd] if o[:cmd]
  lock = File.exist?("#{wd}/Gemfile.lock") ? File.read("#{wd}/Gemfile.lock") : ""
  tasks = `cd #{wd} && grep -hoE "(task|desc|Rake::TestTask|RSpec::Core::RakeTask|Rake::ExtensionTask)[^\\n]*" Rakefile rakelib/*.rake tasks/*.rake 2>/dev/null`
  compile = tasks =~ /ExtensionTask|:compile|"compile"/ ? "bundle exec rake compile && " : ""
  test = if Dir.exist?("#{wd}/spec") && lock =~ /^    rspec(-core)? /
    "bundle exec rspec"
  elsif Dir.exist?("#{wd}/test") && tasks =~ /TestTask|task[ (]+:?["']?test/
    "bundle exec rake test"
  elsif Dir.exist?("#{wd}/spec")
    "bundle exec rake spec"
  else
    "bundle exec rake test"
  end
  compile + test
end

def run(gem)
  m = prepare(gem)
  serial = OVERRIDES.dig(gem, :serial)
  threads = LABELS.map do |label|
    t = Thread.new do
      next if File.exist?(result_path(gem, label))
      dir = "#{ROOT}/runs/#{gem}/#{label}"
      FileUtils.rm_rf(dir)
      FileUtils.mkdir_p(dir)
      wtree = "#{ROOT}/work/#{label}/#{gem}"
      FileUtils.rm_rf(wtree)
      FileUtils.mkdir_p(File.dirname(wtree))
      system("cp", "-a", "#{ROOT}/src/#{gem}", wtree, exception: true)
      wd = File.join(wtree, m["dir"])
      res = { "gem" => gem, "version" => m["version"], "label" => label,
              "ruby" => `#{RUBIES[label]}/ruby -v`.strip }.merge(install_and_load(gem, m, label, dir))
      if m["lockfile"] != "repository"
        lock = "#{ROOT}/locks-generated/#{gem}.lock"
        if label == "r4010"
          sh("bundle lock", log: "#{dir}/lock.log", chdir: wd, env: env_for(label))
          FileUtils.mkdir_p(File.dirname(lock))
          FileUtils.cp("#{wd}/Gemfile.lock", lock) if File.exist?("#{wd}/Gemfile.lock")
        else
          600.times { break if File.exist?(lock) || File.exist?(result_path(gem, "r4010")); sleep 2 }
          FileUtils.cp(lock, "#{wd}/Gemfile.lock") if File.exist?(lock)
        end
      end
      env = env_for(label, OVERRIDES.dig(gem, :env) || {})
      if (pre = OVERRIDES.dig(gem, :pre_bundle))
        res["pre_bundle"] = pre
        sh(pre, log: "#{dir}/pre_bundle.log", chdir: wd, env: env)
      end
      res["bundle"], res["bundle_secs"] = sh("bundle install -j4", log: "#{dir}/bundle.log", chdir: wd, env: env)
      cmd = suite_cmd(gem, wd)
      res["cmd"] = cmd
      if res["bundle"] == 0
        sh(OVERRIDES.dig(gem, :setup), log: "#{dir}/setup.log", chdir: wd, env: env) if OVERRIDES.dig(gem, :setup)
        res["suite"], res["suite_secs"] = sh(cmd, log: "#{dir}/suite.log", chdir: wd, env: env)
      end
      File.write(result_path(gem, label), JSON.pretty_generate(res))
    end
    t.join if serial
    t
  end
  threads.each(&:join)
end

def jit(gem)
  m = prepare(gem)
  wd = File.join("#{ROOT}/work/#{JIT_BASE}/#{gem}", m["dir"])
  base = JSON.parse(File.read(result_path(gem, JIT_BASE)))
  return unless base["bundle"] == 0
  JIT.each do |name, opt|
    next if name == "yjit" && !OVERRIDES.dig(gem, :yjit)
    label = "#{JIT_BASE}-#{name}"
    next if File.exist?(result_path(gem, label))
    dir = "#{ROOT}/runs/#{gem}/#{label}"
    FileUtils.mkdir_p(dir)
    env = env_for(JIT_BASE, (OVERRIDES.dig(gem, :env) || {}).merge("RUBYOPT" => opt))
    cmd = suite_cmd(gem, wd)
    check = %(ruby -e 'puts "zjit=\#{RubyVM::ZJIT.enabled?} yjit=\#{RubyVM::YJIT.enabled?}"')
    st, secs = sh("#{check}; #{cmd}", log: "#{dir}/suite.log", chdir: wd, env: env)
    File.write(result_path(gem, label), JSON.pretty_generate("gem" => gem, "label" => label, "cmd" => cmd,
      "rubyopt" => opt, "suite" => st, "suite_secs" => secs))
  end
end

case ARGV.shift
when "run" then ARGV.each { |g| run(g) }
when "jit" then ARGV.each { |g| jit(g) }
when "queue"
  file, n = ARGV[0], (ARGV[1] || 2).to_i
  q = Queue.new
  File.readlines(file, chomp: true).map { |l| l.sub(/#.*/, "").split }.reject(&:empty?).each { |g, flag| q << [g, flag] }
  n.times.map do
    Thread.new do
      while (g, flag = (q.pop(true) rescue nil))
        log = "#{ROOT}/runs/queue.log"
        File.open(log, "a") { |f| f.puts "#{Time.now.utc} start #{g}" }
        ok = system(RbConfig.ruby, __FILE__, "run", g, out: "#{ROOT}/runs/#{g}.driver.log", err: [:child, :out])
        ok &&= system(RbConfig.ruby, __FILE__, "jit", g, out: "#{ROOT}/runs/#{g}.driver.log", err: [:child, :out]) if flag == "jit"
        File.open(log, "a") { |f| f.puts "#{Time.now.utc} done #{g} #{ok}" }
      end
    end
  end.each(&:join)
end
