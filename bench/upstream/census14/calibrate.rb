# frozen_string_literal: true

# ruby calibrate.rb LABELS_DIR RECEIPTS_DIR FLOOR_MASTER_DIR
require_relative "budgets"
require_relative "clusters"

labels, receipts, floor = ARGV
clusters = { "OO1" => "InheritableOptions parent reads (OO1)", "IES1" => "IsolatedExecutionState reads",
             "ACP1" => "Arel collectors (Composite, PlainString, Bind)", "MEC1" => "MessageEncryptor (MK1)" }
puts "run\tapp\tworkload\trule\tbudget_%\tIr/op\tretained_cluster_%"
["", "2"].each do |twin|
  label = "c14m#{twin}"
  data = CensusBudgets.label("#{labels}/#{label}-interpreter.json.gz")
  runs = CensusBudgets.workloads(data, "#{receipts}/a14m#{twin}")
  runs.each do |run, w, sites|
    CensusBudgets.shares(w, sites, Hash.new([]), true) do |key, _, _, budget|
      next unless budget
      rule = key[2]
      pattern = CLUSTERS.fetch(clusters.fetch(rule.split.first))
      cost = w["methods"].sum { |_, method, _, ir, _| pattern.match?(method) ? ir : 0 }
      puts [label, run["app"], w["workload"], rule, budget.round(5), w["ir_per_op"], (100.0 * cost / w["ir_per_op"]).round(5)].join("\t")
    end
  end
end

# The floor keeps stacks rather than compact methods. Count each stack once.
%w[interpreter yjit zjit].product(%w[a b]).each do |mode, twin|
  path = "#{floor}/floorapp-fatal-#{mode}-#{twin}.json"
  w = JSON.parse(File.read(path)).fetch("workloads").find { _1["workload"] == "GET /ok" }
  raise "not flat: #{path}" unless w.fetch("jit_flat")
  frames = w.fetch("frames")
  ids = frames.each_index.select { frames[_1][1] == "ActionView::Template.validate_formats" }
  raise "missing validation: #{path}" if ids.empty?
  samples = w.fetch("stacks")
  hits = samples.sum { |stack, n| stack.any? { |i, _| ids.include?(i) } ? n : 0 }
  budget = 100.0 * hits / samples.sum(&:last)
  puts [File.basename(path), "floor", w["workload"], "RF1 wildcard", budget.round(5), w["ir_per_req"], "NA"].join("\t")
end
