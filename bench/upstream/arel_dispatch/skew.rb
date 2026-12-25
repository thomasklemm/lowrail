# frozen_string_literal: true

require "json"

dir, archive = ARGV
puts %w[twin app workload visits census_fallbacks targets top hits top3_hits adjacent_pairs repeats same_sequence].join("\t")
apps = File.readlines(File.join(archive, "gates.tsv"), chomp: true).filter_map do |line|
  app, _, lock, *gates = line.split("\t")
  app if lock == "same" && gates == ["pass/pass"] * 4
end
apps.uniq.sort_by { "#{_1}-zjit.json" }.each do |app|
  twins = %w[a a2].map { JSON.parse(File.read(File.join(dir, _1, "#{app}.json"))) }
  runs = %w[sites sites2].map { JSON.parse(File.read(File.join(archive, "master", _1, "#{app}-zjit.json"))) }
  twins.map { _1.fetch("rows") }.transpose.each do |pair|
    pair.each_with_index do |row, i|
      name, requests = row.fetch_values("workload", "requests")
      raise name unless requests.size == 5 && pair.first.fetch("workload") == name
      census = runs[i]
      raise app unless twins[i].fetch_values("app", "revision", "rails") == census.fetch_values("app", "revision", "rails")
      counts = census.fetch("workloads").find { _1.fetch("workload") == name }.fetch("counts")
      fallbacks = counts.fetch("site:send_fallback_send_not_optimized_method_type_optimized:visit@RAILS/activerecord/lib/arel/visitors/visitor.rb:37+25", 0)
      names = requests.flatten(1).map(&:last)
      freq = names.tally.sort_by { |target, n| [-n, target] }
      adjacent = requests.sum { [_1.size - 1, 0].max }
      repeats = requests.sum { |r| r.each_cons(2).count { |a, b| a.last == b.last } }
      puts [i.zero? ? "a" : "a2", app, name, names.size, fallbacks, freq.size, freq.dig(0, 0), freq.dig(0, 1) || 0,
        freq.first(3).sum(&:last), adjacent, repeats, pair.first == pair.last].join("\t")
    end
  end
end
