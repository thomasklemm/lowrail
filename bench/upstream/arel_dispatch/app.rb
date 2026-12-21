# frozen_string_literal: true

load "script/census"
app, mode, script, *args = ARGV
dir = Census.app_dir("censusvisit", app)
rails = Census.state("censusvisit", app).fetch("base")
gemfile = File.join(dir, "Gemfile.census-#{rails.fetch('sha')[0, 12]}")
env = Census.env_for(app, File.dirname(RbConfig.ruby), rails, gemfile)
env["CENSUS_MODE"] = mode
exec(env, RbConfig.ruby, *Census::FLAGS.fetch(mode), "-rbundler/setup", File.join(__dir__, script), app, *args, chdir: dir)
