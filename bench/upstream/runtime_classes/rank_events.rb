# frozen_string_literal: true

# Ranks events.rb logs: events per operation by kind, class and the first gem, Rails or app line on the stack.
#   ruby rank_events.rb MODE OUT_DIR [--by-workload] [--min N]
#   ruby rank_events.rb MODE OUT_DIR --kinds   per app: events per operation by kind
require "json"

mode, out, *flags = ARGV
by_workload = flags.include?("--by-workload")
kinds_only = flags.include?("--kinds")
min = flags.include?("--min") ? Float(flags[flags.index("--min") + 1]) : 0.05

def short(frame)
  frame.sub(%r{\A.*/bundler/gems/rails-\h+/}, "RAILS/").sub(%r{\A.*/gems/}, "").sub(%r{\A.*/\.corpus/census-}, "APP/")
    .sub(%r{\A.*/lib/ruby/\d\.\d\.\d/}, "RUBY/")
end

rows = Hash.new { |h, k| h[k] = Hash.new(0.0) }
kinds = Hash.new { |h, k| h[k] = Hash.new(0.0) }
Dir[File.join(out, "*-#{mode}/index.json")].sort.each do |path|
  index = JSON.parse(File.read(path))
  ops = index.fetch("ops")
  index["workloads"].each do |workload|
    file = File.join(File.dirname(path), "#{workload["index"]}.tsv")
    next unless File.exist?(file)
    File.foreach(file, chomp: true) do |line|
      kind, klass, detail, _n, *frames = line.split("\t")
      # shape and cache events on the measuring client itself are not the app's.
      frame = frames.find { |f| !f.start_with?("<internal:") && !f.include?("/lib/ruby/4.1.0/") }
      frame ||= frames.first || "?"
      next if frame.match?(%r{/bench/upstream/|/rack-test-|/rack/mock})
      detail = "" if %w[cme_invalidate ccs_invalidate method_cache_clear].include?(kind)
      name = by_workload ? "#{index["app"]}:#{workload["workload"]}" : index["app"]
      share = 1.0 / ops / (by_workload ? 1 : index["workloads"].size)
      rows[[kind, klass, detail, short(frame)]][name] += share
      kinds[index["app"]][kind] += share unless by_workload
    end
  end
end

if kinds_only
  names = kinds.values.flat_map(&:keys).uniq.sort
  puts (["app"] + names).join("\t")
  kinds.each { |app, counts| puts ([app] + names.map { counts[_1].round(2) }).join("\t") }
  exit
end
rows.select { |_, apps| apps.values.max >= min }.sort_by { |_, apps| [-apps.size, -apps.values.sum] }.each do |(kind, klass, detail, site), apps|
  puts [apps.size, kind, klass, detail, site, apps.sort_by { -_2 }.map { |a, n| "#{a} #{n.round(2)}" }.join(", ")].join("\t")
end
