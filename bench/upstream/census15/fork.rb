# frozen_string_literal: true

load File.expand_path("../../../script/cpu-census", __dir__)
out = File.expand_path(ARGV.shift)
slots = ARGV.delete("--slots")
bin = Census.ruby_bin("4.0.10")
ext = CpuCensus.extension(bin, out)
ARGV.each do |app|
  corpus = "censusboot15"
  if slots
    main = Census.resolve_rails("366f37fa3af23b715e095a8c29f178012afba846")
    old = Census.resolve_rails("cf898c1cb6f3d4421ed93930db848ef0a1f63462")
  else
    main = Census.state(corpus, app).fetch("base")
    old = Census.resolve_rails("439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7")
  end
  locks = []
  { m: main, old: old, m2: main, old2: old }.each do |label, rails|
    gemfile = Census.variant(corpus, app, rails, bin)
    locks << Census.lock_outside_rails(gemfile + ".lock")
    abort "dependencies differ" unless locks.uniq.one?
    env = Census.env_for(app, bin, rails, gemfile).merge("CENSUS_CPU_EXT" => ext)
    Census.sh(env, "#{CpuCensus.prefix}/bin/valgrind", "--tool=callgrind", "--instr-atstart=no",
      "--callgrind-out-file=/tmp/cpu-worker-%p.out", "#{bin}/ruby", "-rbundler/setup", "#{__dir__}/worker.rb",
      app, "#{out}/#{app}-#{label}.json", chdir: Census.app_dir(corpus, app))
  end
end
