# Runs count_requests.rb in one census copy with script/census's environment for that app (run with Ruby 4.0.9):
#   ruby count.rb CORPUS APP RUBY_BIN OUT.json
# The caller restores the database first (census14z/db.sh restore APP).
load File.expand_path("../../../script/census", __dir__)
corpus, app, bin, out = ARGV
rails = Census.state(corpus, app).fetch("base")
gemfile = Census.variant(corpus, app, rails, bin)
env = Census.env_for(app, bin, rails, gemfile).merge("CENSUS_MODE" => "interpreter")
ok = system(env, "bundle", "exec", "ruby", File.join(__dir__, "count_requests.rb"), app, File.expand_path(out),
  chdir: Census.app_dir(corpus, app))
exit(ok ? 0 : 1)
