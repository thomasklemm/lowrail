# The h9 ZJIT CASA failure: runs the harness's list (each workload three times) under --zjit with CENSUS_DEBUG=1,
# which prints every exception raised in app code. Run with Ruby 4.0.9: ruby h9_casa_debug.rb RUBY_BIN [FLAGS...]
load File.expand_path("../../../script/census", __dir__)
bin, *flags = ARGV
rails = Census.state("censusz14", "casa").fetch("base")
gemfile = Census.variant("censusz14", "casa", rails, bin)
env = Census.env_for("casa", bin, rails, gemfile).merge("CENSUS_MODE" => "zjit", "CENSUS_DEBUG" => "1")
exit system(env, "bundle", "exec", "ruby", "--zjit", *flags, Census::HARNESS, "list", "casa", chdir: Census.app_dir("censusz14", "casa"))
