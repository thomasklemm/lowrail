# frozen_string_literal: true

# Boot runs over census copies (script/census setup --corpus censusbm):
#   ruby boot.rb --out DIR --ruby NAME=BIN --config NAME=RUBY:MODE[:zjit-config] --apps LIST
#     [--kinds plain=5,phases=2,callgrind=2] [--jobs 4] [--valgrind PREFIX]
# Each run is phases.rb in its own process with the census environment. One app
# copy never runs two processes at once; apps run in parallel (--jobs), so use
# --jobs 1 for the CPU-time (plain) runs. Callgrind runs write one dump per phase
# change to /tmp; each run's dumps are summed into OUT/.../APP-callgrind-N.cg.json
# and deleted. A Valgrind log with a brk overflow rejects the run.
require "optparse"
require "json"
require "digest"
load File.expand_path("../../../script/census", __dir__)

opts = { rubies: {}, configs: {}, kinds: { "plain" => 5, "phases" => 2, "callgrind" => 2 }, jobs: 4,
  corpus: "censusbm", rails: "8b77cc819b9cae8474619b499094fe1fe0df9460", valgrind: File.expand_path("~/vg-brk512") }
OptionParser.new do |o|
  o.on("--out DIR") { opts[:out] = File.expand_path(_1) }
  o.on("--ruby NAME=BIN") { |v| k, b = v.split("=", 2); opts[:rubies][k] = Census.ruby_bin(b) }
  o.on("--config NAME=RUBY:MODE[:config-zjit]") { |v| k, r = v.split("=", 2); opts[:configs][k] = r.split(":") }
  o.on("--apps LIST") { opts[:apps] = _1.split(",") }
  o.on("--kinds LIST") { |v| opts[:kinds] = v.split(",").to_h { |kv| k, n = kv.split("="); [k, Integer(n)] } }
  o.on("--jobs N", Integer) { opts[:jobs] = _1 }
  o.on("--corpus NAME") { opts[:corpus] = _1 }
  o.on("--valgrind PREFIX") { opts[:valgrind] = _1 }
end.parse!

HERE = __dir__
rails = Census.resolve_rails(opts[:rails])
Census.check_services(opts[:apps])

# The Callgrind client request extension, built per Ruby.
ext = opts[:rubies].to_h do |name, bin|
  dir = "/tmp/bootcg-#{name}"
  FileUtils.mkdir_p(dir)
  so = File.join(dir, "bootcg.so")
  unless File.exist?(so)
    cfg = JSON.parse(Census.capture(File.join(bin, "ruby"), "-rjson", "-e",
      "print JSON.generate(RbConfig::CONFIG.slice('LDSHARED', 'rubyhdrdir', 'rubyarchhdrdir'))"))
    system(*cfg["LDSHARED"].split, "-fPIC", "-O2", "-I#{cfg["rubyhdrdir"]}", "-I#{cfg["rubyarchhdrdir"]}",
      "-I#{opts[:valgrind]}/include", File.join(HERE, "bootcg.c"), "-o", so, exception: true)
  end
  [name, dir]
end

gemfiles = {}
opts[:apps].product(opts[:rubies].keys).each do |app, rname|
  gemfiles[[app, rname]] = Census.variant(opts[:corpus], app, rails, opts[:rubies][rname])
end

def cg_total(path)
  line = File.foreach(path).find { _1.start_with?("totals: ") } || File.foreach(path).find { _1.start_with?("summary: ") }
  raise "missing Callgrind totals: #{path}" unless line
  Integer(line.split.fetch(1))
end

jobs = Queue.new
opts[:apps].each { jobs << _1 }
failed = Queue.new
Array.new([opts[:jobs], opts[:apps].size].min) do
  Thread.new do
    while (app = (jobs.pop(true) rescue nil))
      dir_app = Census.app_dir(opts[:corpus], app)
      warmed = {}
      opts[:kinds].each do |kind, reps|
        opts[:configs].each do |cname, (rname, mode, zjit_config)|
          bin = opts[:rubies].fetch(rname)
          env = Census.env_for(app, bin, rails, gemfiles[[app, rname]]).merge("CENSUS_MODE" => mode)
          env["BOOT_CONFIG_ZJIT"] = "1" if zjit_config
          # CodeTriage's rack-timeout (15 s) would fail a request slowed by Valgrind; never firing changes no path.
          env["RACK_TIMEOUT_SERVICE_TIMEOUT"] = "3600"
          flags = mode == "zjit" && !zjit_config ? ["--zjit"] : []
          dir = File.join(opts[:out], cname)
          FileUtils.mkdir_p(dir)
          ruby = [File.join(bin, "ruby"), *flags, "-I", ext.fetch(rname), File.join(HERE, "phases.rb")]
          unless warmed[rname]
            # Untimed: warms Bootsnap's caches for this Ruby.
            warm = File.join("/tmp", "boot-warm-#{cname}-#{app}.json")
            File.delete(warm) if File.exist?(warm)
            Census.sh(env, *ruby, "plain", app, warm, chdir: dir_app, log: File.join(dir, "#{app}-warm.log"))
            warmed[rname] = true
          end
          (1..reps).each do |rep|
            out = File.join(dir, "#{app}-#{kind}-#{rep}.json")
            next if File.exist?(out)
            log = out.sub(/\.json\z/, ".log")
            begin
              if kind == "callgrind"
                cgdir = "/tmp/bootcg-runs/#{cname}-#{app}-#{rep}"
                FileUtils.rm_rf(cgdir)
                FileUtils.mkdir_p(cgdir)
                vlog = File.join(cgdir, "valgrind.log")
                cmd = [File.join(opts[:valgrind], "bin/valgrind"), "--verbose", "--tool=callgrind", "--dump-line=no",
                  "--dump-instr=no", *("--smc-check=all" if mode != "interpreter"),
                  "--callgrind-out-file=#{cgdir}/cg.out", "--log-file=#{vlog}", *ruby, "callgrind", app, out]
                Census.sh(env, "bash", "-c", 'ulimit -d unlimited; exec "$@"', "--", *cmd, chdir: dir_app, log: log)
                vtext = File.read(vlog)
                raise "brk overflow in #{vlog}" if vtext.match?(/brk segment overflow|Cannot map memory to grow brk segment/)
                result = JSON.parse(File.read(out))
                labels = result.fetch("dumps")
                parts = Dir[File.join(cgdir, "cg.out.*")].sort_by { Integer(_1[/\.(\d+)\z/, 1]) }
                raise "#{parts.size} dumps for #{labels.size} labels" unless parts.size == labels.size
                sums = Hash.new(0)
                parts.each_with_index { |part, i| sums[labels[i]] += cg_total(part) }
                exit_ir = File.exist?(File.join(cgdir, "cg.out")) ? cg_total(File.join(cgdir, "cg.out")) : nil
                File.write(out.sub(/\.json\z/, ".cg.json"), JSON.pretty_generate(
                  ir: sums.sort_by { -_2 }.to_h, exit_ir: exit_ir, dumps: parts.size,
                  valgrind: vtext[/Valgrind-[\d.]+[^\n]*/], brk_checked: true))
                FileUtils.rm_rf(cgdir)
              else
                Census.sh(env, *ruby, kind, app, out, chdir: dir_app, log: log)
              end
            rescue RuntimeError => e
              warn "#{app} #{cname} #{kind} #{rep}: #{e.message}"
              failed << out
            end
          end
        end
      end
    end
  end
end.each(&:join)
failures = Array.new(failed.size) { failed.pop }
abort "failed: #{failures.join(", ")}" if failures.any?
puts "done"
