# frozen_string_literal: true

require "json"

root = ARGV.fetch(0)
puts %w[ruby mode operation mean_Ir AA_Ir].join("\t")
%w[40 m].product(%w[interpreter yjit zjit]).each do |pin, mode|
  windows = %w[a b].map do |arm|
    path = "#{root}/#{pin}/#{mode}-#{arm}.jsonl"
    rows = File.readlines(path).map { JSON.parse(_1) }
    raise path unless rows.first[2].empty? == (mode == "interpreter")
    rows.grep(Hash).to_h do |row|
      ok = row.fetch("jit_flat") && row.fetch("gc_runs").zero?
      warn "Rejected #{path}: #{row['workload']}" unless ok
      [row.fetch("workload"), ok ? row.fetch("ir_per_op") : nil]
    end
  end
  raise unless windows.first.keys == windows.last.keys
  report = lambda do |label, *terms|
    costs = windows.map do |w|
      values = terms.map { |term| w.fetch(term.delete_prefix("-")) }
      next if values.include?(nil)
      terms.zip(values).sum { |term, value| term.start_with?("-") ? -value : value }
    end
    result = costs.include?(nil) ? %w[NA NA] : [(costs.sum / 2).round(2), (costs.first - costs.last).abs.round(2)]
    puts [pin, mode, label, *result].join("\t")
  end
  windows.first.each_key { |key| report.call(key, key) }
  report.call("select", "serializer", "-jar")
  report.call("build", "setup", "-jar")
  report.call("write", "default.pair", "-default.read")
  report.call("openssl", "gcm.read", "gcm.write")
  report.call("wrapper", "fallback", "-direct")
  report.call("catch", "fallback", "-empty_list")
  report.call("keywords+dispatch", "empty_list", "-direct")
  report.call("upgrade", "rotated.pair", "-codetriage.pair")
  results = JSON.parse(File.read("#{root}/dispatch#{pin}/results.json")).fetch("instructions")
  %w[yield inline].each do |control|
    cell = results.fetch("#{mode.sub('interpreter', 'interp')} #{control}")
    raise unless mode == "interpreter" || cell.fetch("jit").fetch("flat")
    puts [pin, mode, "#{control} saving", (cell.fetch("base") - cell.fetch("candidate")).round(2),
      (cell.fetch("base1") - cell.fetch("base2")).abs.round(2)].join("\t")
  end
end
