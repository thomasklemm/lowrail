# frozen_string_literal: true

# Prints `export` lines with script/census's environment for one TD1 app copy,
# so Puma, prepare and the probes run with the census bundle and settings.
# Usage: ruby bench/upstream/td1/env.rb APP. TD1_RUBY (a Ruby prefix) and TD1_CORPUS pick
# the build and the copies (default: Ruby 4.1.0 and corpus censustd41).
# Read before script/census loads: its MeasurementEnv.isolate! drops unknown variables.
ruby_prefix = ENV.fetch("TD1_RUBY", "~/rubies/v4.1.0-149c31e378")
corpus = ENV.fetch("TD1_CORPUS", "censustd41")
load File.expand_path("../../../script/census", __dir__)
require "shellwords"

app = ARGV.fetch(0)
bin = File.join(File.expand_path(ruby_prefix), "bin")
rails = Census.send(:state, corpus, app).fetch("base")
dir = Census.send(:app_dir, corpus, app)
gemfile = File.join(dir, "Gemfile.census-#{rails.fetch("sha")[0, 12]}#{Census.send(:ruby_suffix, bin)}")
abort "no bundled Gemfile #{gemfile}" unless File.exist?(gemfile)
Census.send(:env_for, app, bin, rails, gemfile).each do |k, v|
  puts v.nil? ? "unset #{k}" : "export #{k}=#{Shellwords.escape(v)}"
end
puts "cd #{Shellwords.escape(dir)}"
