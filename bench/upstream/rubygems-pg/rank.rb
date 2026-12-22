# frozen_string_literal: true

require "json"

def counts(workload)
  lines = Hash.new(0.0)
  workload.fetch("sites").each do |site|
    file = site.fetch("file")
    next unless file.start_with?("RAILS/activerecord/lib/")
    lines["#{file.delete_prefix('RAILS/activerecord/lib/')}:#{site.fetch('line')}"] += site.fetch("objects_per_op")
  end
  lines
end

def rank(mode, name, pair)
  a, b = pair.map do |workloads|
    totals = Hash.new(0.0)
    workloads.each { |w| counts(w).each { |line, n| totals[line] += n } }
    totals
  end
  total = pair.flatten.sum { |w| w.fetch("gc_enabled_objects_per_op").sort.fetch(1) }
  (a.keys | b.keys).sort_by { |line| [-(a[line] + b[line]), line] }.each do |line|
    n = a[line] + b[line]
    puts [mode, name, line, *[n / 2, (a[line] - b[line]).abs, total / 2].map { (_1 / pair.first.size).round(3) },
      (100 * n / total).round(4)].join("\t")
  end
end

puts %w[mode workload line objects AA_spread total percent].join("\t")
ARGV.each_slice(2) do |paths|
  runs = paths.map { JSON.parse(File.read(_1)) }
  abort "mismatched A/A" unless runs.size == 2 && runs.map { _1.values_at("app", "mode", "ruby", "rails", "adapter", "lock_sha256") }.uniq.one?
  pair = runs.map { _1.fetch("workloads") }
  mode = runs.first.fetch("mode")
  pair.transpose.each do |a, b|
    abort "workload mismatch" unless a.fetch("workload") == b.fetch("workload")
    warn "#{mode}: SQL drift: #{a['workload']}" unless a.fetch("sql") == b.fetch("sql")
    rank(mode, a.fetch("workload"), [[a], [b]])
  end
  rank(mode, "requests", pair.map { |ws| ws.reject { _1.fetch("kind") == "job" } })
end
