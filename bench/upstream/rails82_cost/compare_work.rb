# frozen_string_literal: true

# ruby compare_work.rb DIR [APP...]  Per workload: what differs between 8.1.4.1 and main, and between the two 8.1.4.1
# runs (marked AA: that field is not stable by itself).
require "json"
dir, *apps = ARGV
apps = Dir["#{dir}/*-main.json"].map { File.basename(_1, "-main.json") }.sort if apps.empty?
apps.each do |app|
  old, new, twin = %w[s81 main s81b].map { JSON.parse(File.read("#{dir}/#{app}-#{_1}.json")) }
  meta = %w[load_defaults cache_store adapter log_level event_debug]
  puts "## #{app}: #{old.values_at(*meta).inspect}#{" -> #{new.values_at(*meta).inspect}" if old.values_at(*meta) != new.values_at(*meta)}"
  by = [old, new, twin].map { |r| r["workloads"].to_h { [_1["workload"], _1] } }
  # The workloads flip between two texts and insert rows, so those letters and ids depend on earlier runs.
  by.each { |rows| rows.each_value { |w| w["body"] = w["body"]&.gsub(/(Cens[a-z]+(?: [a-z]+)*) [AB]\b/, '\1 ?')&.gsub(/_\d{6,}/, "_N") } }
  puts "  workloads differ: #{by[0].keys - by[1].keys} / #{by[1].keys - by[0].keys}" if by[0].keys != by[1].keys
  (by[0].keys & by[1].keys).each do |name|
    a, b, t = by.map { _1[name] }
    out = []
    %w[status type cache views].each do |k|
      out << "#{k}: #{(a[k] == t[k] ? "" : "AA ")}#{k == "cache" || k == "views" ? "#{(a[k] - b[k]).inspect[0, 300]} -> #{(b[k] - a[k]).inspect[0, 300]}" : "#{a[k]} -> #{b[k]}"}" if a[k] != b[k]
    end
    if a["body"] != b["body"]
      i = (0...a["body"].size).find { a["body"][_1] != b["body"][_1] } || a["body"].size
      from = [i - 30, 0].max
      out << "body: #{"AA " if a["body"] != t["body"]}#{a["body"].size} -> #{b["body"].size} at #{i}: #{a["body"][from, 90].inspect} | #{b["body"][from, 90].inspect}"
    end
    x, y = a["sql"].reject { _1["name"] == "SCHEMA" }, b["sql"].reject { _1["name"] == "SCHEMA" }
    sx, sy = x.map { _1.values_at("cached", "sql") }, y.map { _1.values_at("cached", "sql") }
    if sx != sy
      aa = t["sql"].map { _1.values_at("cached", "sql") } != a["sql"].map { _1.values_at("cached", "sql") }
      out << "sql: #{"AA " if aa}#{sx.size / 2.0} -> #{sy.size / 2.0} queries"
      (sx.tally.to_a - sy.tally.to_a).each { |(c, s), n| out << "    - #{n}x #{"CACHE " if c}#{s[0, ENV.fetch("WIDTH", "260").to_i]}" }
      (sy.tally.to_a - sx.tally.to_a).each { |(c, s), n| out << "    + #{n}x #{"CACHE " if c}#{s[0, ENV.fetch("WIDTH", "260").to_i]}" }
    end
    puts "  #{name}: #{out.empty? ? "same (#{sx.size / 2.0} queries)" : ""}"
    out.each { puts "    #{_1}" }
  end
end
