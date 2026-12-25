# frozen_string_literal: true

# Prints `export` lines with script/census's environment for one TD1 app copy,
# so Puma, prepare and the probes run with the census bundle and settings.
# Usage: ruby bench/upstream/td1/env.rb APP [CORPUS]
load File.expand_path("../../../script/census", __dir__)
require "shellwords"

app = ARGV.fetch(0)
corpus = ARGV.fetch(1, "censustd1")
bin = File.expand_path("~/rubies/master-a296ea14e8/bin")
rails = Census.send(:state, corpus, app).fetch("base")
dir = Census.send(:app_dir, corpus, app)
gemfile = Dir[File.join(dir, "Gemfile.census-#{rails.fetch("sha")[0, 12]}-ruby-*")].reject { _1.end_with?(".lock") }.first or abort "no bundled Gemfile in #{dir}"
Census.send(:env_for, app, bin, rails, gemfile).each do |k, v|
  puts v.nil? ? "unset #{k}" : "export #{k}=#{Shellwords.escape(v)}"
end
puts "cd #{Shellwords.escape(dir)}"
