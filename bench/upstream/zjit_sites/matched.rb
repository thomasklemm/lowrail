# frozen_string_literal: true

require_relative "rank"

abort "usage: matched.rb RELEASE MASTER" unless ARGV.size == 2
builds = ARGV.product(%w[stock sites])
files = builds.flat_map do |dir, label|
  [label, label + "2"].map { |name| Dir.children(File.join(dir, name)).grep(/-zjit\.json\z/).sort }
end
raise "unmatched app sets" unless files.uniq.one? && !files.first.empty?

pins = {}
cohort = Set.new
puts %w[app workload lock release-stock release-sites master-stock master-sites].join("\t")
files.first.each do |file|
  app = file.delete_suffix("-zjit.json")
  config = nil
  locks = Set.new
  decisions = builds.map do |dir, label|
    twins = [label, label + "2"].map { JSON.parse(File.read(File.join(dir, _1, file))) }
    twins.each do |t|
      raise "wrong app" unless t.fetch("app") == app
      raise "OOM" unless t.fetch("boot").fetch("compile_error_out_of_memory").zero?
      pin = t.fetch_values("revision", "binary", "rails", "warmup")
      pins[[dir, label]] ||= pin
      raise "mixed builds" unless pins[[dir, label]] == pin
      locks << t.fetch("lock")
      identity = t.fetch_values("rails", "warmup") + t.fetch("workloads").map { _1.fetch_values("workload", "kind", "ops") }
      config ||= identity
      raise "different inputs: #{app}" unless identity == config
    end
    rows = {}
    ZjitSites.pairs(twins, app, stock: label == "stock") do |pair|
      name = pair.first.fetch("workload")
      raise "duplicate workload" if rows.key?(name)
      rows[name] = pair.map { ZjitSites.flat?(_1) ? "pass" : "fail" }.join("/")
    end
    rows
  end
  decisions.first.each_key do |name|
    gates = decisions.map { _1.fetch(name) }
    puts [app, name, locks.one? ? "same" : "different", *gates].join("\t")
    cohort << [app, name] if locks.one? && gates.all?("pass/pass")
  end
end
raise "expected two pins" unless pins.values.map(&:first).uniq.size == 2
raise "expected four binaries" unless pins.values.map { _1[1] }.uniq.size == 4
ARGV.each do |dir|
  raise "unmatched revision" unless pins.fetch([dir, "stock"]).first == pins.fetch([dir, "sites"]).first
  File.open(File.join(dir, "matched.tsv"), "w") do |io|
    ZjitSites.rank(%w[sites sites2].map { File.join(dir, _1) }, cohort: cohort, output: io)
  end
end
