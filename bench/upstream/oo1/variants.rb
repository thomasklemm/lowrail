# Bundles a census copy for a second Rails commit (the OO1 branch), next to the base variant that setup made.
#   ruby bench/upstream/oo1/variants.rb CORPUS APP RAILS_SPEC RUBY
# Prints the variant Gemfile and refuses when its dependencies outside Rails differ from the base lock.
load File.expand_path("../../../script/census", __dir__)
corpus, app, spec, ruby = ARGV
bin = Census.ruby_bin(ruby)
rails = Census.resolve_rails(spec)
base = Census.state(corpus, app).fetch("base")
gemfile = Census.variant(corpus, app, rails, bin)
base_lock = File.join(Census.app_dir(corpus, app), "Gemfile.census-#{base.fetch("sha")[0, 12]}#{Census.ruby_suffix(bin)}.lock")
same = Census.lock_outside_rails(gemfile + ".lock") == Census.lock_outside_rails(base_lock)
abort "#{app}: dependencies outside Rails differ from #{base_lock}" unless same
puts gemfile
