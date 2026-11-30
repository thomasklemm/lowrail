# frozen_string_literal: true

# Runs a script inside a census 14z app copy (corpus censusz14) with the census environment, interpreter mode.
#   ruby in_app.rb APP RUBY SCRIPT [ARGS...]   (census13r/run_in_app.rb with the corpus as a parameter)
load File.expand_path("../../../script/census", __dir__)
app, ruby, script, *args = ARGV
rails = Census.resolve_rails("439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7")
bin = Census.ruby_bin(ruby)
gemfile = Census.variant("censusz14", app, rails, bin)
env = Census.env_for(app, bin, rails, gemfile).merge("CENSUS_MODE" => ENV.fetch("CENSUS_MODE", "interpreter"))
Census.sh(env, "bundle", "exec", File.join(bin, "ruby"), *ENV.fetch("RUBYFLAGS", "").split, File.expand_path(script), app, *args,
  chdir: Census.app_dir("censusz14", app))
