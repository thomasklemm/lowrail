# frozen_string_literal: true

# ruby in_app.rb APP RAILS_SPEC SCRIPT OUTPUT  Runs SCRIPT APP OUTPUT in the census copy of APP on that Rails.
load File.expand_path("../../../script/census", __dir__)
app, spec, script, output = ARGV
bin = Census.ruby_bin("4.1.0")
rails = Census.resolve_rails(spec)
gemfile = Census.variant("census", app, rails, bin)
Census.sh(Census.env_for(app, bin, rails, gemfile).merge("CENSUS_MODE" => "interpreter"), "bundle", "exec", "ruby", script, app, output,
  chdir: Census.app_dir("census", app))
