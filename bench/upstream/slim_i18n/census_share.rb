# frozen_string_literal: true

# i18n's part of request CPU per app, from the gem request census receipts (docs/upstream/gem-request-census.md,
# 2026-11-03, Ruby 4.0.7, Rails 1105756f42): ruby census_share.rb DIR [yjit|interpreter]
# DIR holds p/ and p2/. Excludes I/O wait and the harness, as gems_all.rb does.
require "json"
dir, mode = ARGV
mode ||= "yjit"
GEM = "gem:i18n"
def share(w) = w["owners"].fetch(GEM, 0).fdiv(w["samples"] - w["wait"] - w["owners"].fetch("harness", 0))
rows = %w[p p2].to_h do |label|
  [label, Dir[File.join(dir, label, "*-#{mode}.json")].sort.flat_map { |f| d = JSON.parse(File.read(f)); d["workloads"].map { |w| [d["app"], w] } }]
end
by = rows["p2"].group_by(&:first)
twin = rows["p"].group_by(&:first)
printf("%-20s %9s %8s %8s %9s %9s %10s\n", "app (#{mode})", "workloads", "share", "twin", "max", "us/op", "objects/op")
mean = ->(xs) { xs.sum / xs.size }
by.map { |app, ws| [app, ws.map(&:last)] }.sort_by { |_, ws| -mean.(ws.map { share(_1) }) }.each do |app, ws|
  us = ws.map { |w| w["cpu_us_per_op"] * w["owners"].fetch(GEM, 0).fdiv(w["samples"] - w["wait"]) }
  printf("%-20s %9d %7.2f%% %7.2f%% %8.2f%% %9.1f %10.1f\n", app, ws.size, 100 * mean.(ws.map { share(_1) }),
    100 * mean.(twin[app].map { |_, w| share(w) }), 100 * ws.map { share(_1) }.max, mean.(us),
    mean.(ws.map { |w| w["objects"]["owners"].fetch(GEM, 0).fdiv(w["objects_ops"]) }))
end
all = rows["p2"].map { |_, w| share(w) }.sort
printf("all %d workloads: mean %.2f%% (twin %.2f%%), median %.2f%%, p90 %.2f%%, over 2%%: %d\n", all.size, 100 * mean.(all),
  100 * mean.(rows["p"].map { |_, w| share(w) }), 100 * all[all.size / 2], 100 * all[(all.size * 0.9).floor], all.count { _1 > 0.02 })
puts "i18n methods by share of request CPU (leafmost i18n frame, C calls folded in), top 14:"
tally = Hash.new(0.0)
rows["p2"].each { |_, w| t = w["samples"] - w["wait"] - w["owners"].fetch("harness", 0); w["methods"].each { |k, v| tally[k] += v.fdiv(t) / rows["p2"].size if k.include?("i18n/") } }
tally.sort_by { -_2 }.first(14).each { |k, v| printf("  %6.3f%%  %s\n", 100 * v, k) }
puts "the methods the candidates touch, share of request CPU: mean, top apps"
["I18n.interpolate_hash", "I18n::Backend::Fallbacks#resolve_entry", "I18n::Backend::Fallbacks#translate", "I18n::Backend::Base#translate_localization_format"].each do |m|
  per = by.to_h { |app, ws| [app, mean.(ws.map { |_, w| w["methods"].sum { |k, v| k.end_with?(" #{m}") ? v : 0 }.fdiv(w["samples"] - w["wait"] - w["owners"].fetch("harness", 0)) })] }
  overall = rows["p2"].sum { |_, w| w["methods"].sum { |k, v| k.end_with?(" #{m}") ? v : 0 }.fdiv(w["samples"] - w["wait"] - w["owners"].fetch("harness", 0)) } / rows["p2"].size
  printf("  %6.3f%%  %-55s %s\n", 100 * overall, m, per.sort_by { -_2 }.first(4).map { |a, v| format("%s %.2f%%", a, 100 * v) }.join(", "))
end
