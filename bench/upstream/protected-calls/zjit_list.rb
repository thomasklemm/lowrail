# Runs the harness's list (each workload three times) for one app under --zjit outside Valgrind, to tell a Ruby crash
# from a Valgrind one. Run with Ruby 4.0.9: ruby zjit_list.rb APP RUBY_BIN [FLAGS...]
load File.expand_path("../../../script/census", __dir__)
app, bin, *flags = ARGV
rails = Census.state("censusz14", app).fetch("base")
gemfile = Census.variant("censusz14", app, rails, bin)
env = Census.env_for(app, bin, rails, gemfile).merge("CENSUS_MODE" => "zjit")
exit system(env, "bundle", "exec", "ruby", "--zjit", *flags, Census::HARNESS, "list", app, chdir: Census.app_dir("censusz14", app))
