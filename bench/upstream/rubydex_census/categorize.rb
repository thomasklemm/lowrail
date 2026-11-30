# frozen_string_literal: true

# Second pass over APP.classified.json: one category per candidate.
#   dynamic   - its unqualified name is read through a receiver rubydex can't resolve
#               (`impl::NAME`, `klass::NAME`, `self.class::NAME`, `self::NAME`) somewhere in the app: a polymorphic
#               constant, live at runtime but without a static reference (generic, fixable in a dead-code query)
#   rails:*   - a file Rails or its test runner loads by convention (controllers, helpers, mailers, migrations, tests,
#               config, validators, ...): live through Rails, not through a Ruby reference
#   view/config/js - named only in templates, YAML/JSON or JavaScript
#   other     - none of the above: real dead code or an unexplained gap; sampled by hand
#   ruby categorize.rb CENSUS_DIR CORPUS_ROOT
require "json"

census, corpus = ARGV
RAILS = {
  "controller" => %r{\A(?:[^/]+/)*app/controllers/}, "helper" => %r{\A(?:[^/]+/)*app/helpers/},
  "mailer" => %r{\A(?:[^/]+/)*app/mailers/|_mailer_preview\.rb}, "channel" => %r{\A(?:[^/]+/)*app/channels/},
  "migration" => %r{\A(?:[^/]+/)*db/(?:migrate|post_migrate|seeds|schema)}, "test" => %r{\A(?:[^/]+/)*(?:test|spec)/},
  "config" => %r{\A(?:[^/]+/)*config/}, "job" => %r{\A(?:[^/]+/)*app/(?:jobs|workers|sidekiq)/},
  "validator" => /_validator\.rb\z/, "plugin" => %r{\Aplugins/[^/]+/plugin\.rb}, "task" => %r{lib/tasks/|\.rake\z},
  "mailbox" => %r{app/mailboxes/}, "component" => %r{app/(?:components|views)/},
}.freeze
DYNAMIC = /(?:\b[a-z_][A-Za-z0-9_]*[?!]?|\bself\.class|\bself|[\])])::([A-Z][A-Za-z0-9_]*)/

total = Hash.new(0)
Dir[File.join(census, "*.classified.json")].sort.each do |path|
  app = File.basename(path, ".classified.json")
  dynamic = Hash.new { |h, k| h[k] = [] }
  Dir.glob("**/*.{rb,rake}", base: File.join(corpus, "rdx-#{app}")).each do |rel|
    next if rel.start_with?("vendor/", "node_modules/", "tmp/")
    File.foreach(File.join(corpus, "rdx-#{app}", rel)).with_index(1) do |line, no|
      line.scrub.scan(DYNAMIC) { |(name)| dynamic[name] << "#{rel}:#{no}: #{line.strip[0, 120]}" }
    end
  end
  rows = JSON.parse(File.read(path))
  counts = Hash.new(0)
  rows.each do |r|
    short = r["name"].split("::").last
    loc = r["locations"].first.to_s
    rails = RAILS.find { |_, re| loc.match?(re) }&.first
    r["category"] =
      if dynamic.key?(short) then r["dynamic"] = dynamic[short].first(3); "dynamic"
      elsif rails then "rails:#{rails}"
      elsif %w[view config js].include?(r["bucket"]) then r["bucket"]
      else "other"
      end
    counts[r["category"]] += 1
    total[r["category"]] += 1
  end
  File.write(path, JSON.pretty_generate(rows))
  puts "#{app}: #{rows.size} #{counts.sort_by { -_2 }.map { "#{_1}=#{_2}" }.join(" ")}"
end
puts "total: #{total.values.sum} #{total.sort_by { -_2 }.map { "#{_1}=#{_2}" }.join(" ")}"
