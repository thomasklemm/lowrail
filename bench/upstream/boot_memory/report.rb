# frozen_string_literal: true

# Tables for docs/upstream/rails-boot-memory-2026-11-30.md from boot.rb and cow.rb outputs:
#   ruby report.rb BOOT_DIR COW_DIR > tables.md
require "json"

boot_dir, cow_dir = ARGV
APPS = %w[blog casa codetriage hackatime pingcrm react-starter-kit redprints-cfp writebook].freeze
GROUPS = {
  "Ruby start (VM, RubyGems)" => %w[ruby_start probe],
  "Bundler.setup" => %w[bundler_setup],
  "Bundler.require" => %w[bundler_require],
  "Other requires (rails/all, config/application.rb)" => %w[app_requires],
  "Initializers (Rails)" => %w[initializers_rails initialize],
  "Initializers (gems)" => %w[initializers_gems],
  "config/initializers" => %w[config_initializers initializers_app],
  "on_load hooks" => %w[on_load],
  "Zeitwerk eager load" => %w[eager_load_zeitwerk],
  "Framework eager_load!" => %w[eager_load_framework],
  "TZInfo eager_load!" => %w[tzinfo],
  "i18n load" => %w[i18n_load],
  "Routes draw" => %w[routes_draw],
  "Routes compile" => %w[routes_compile],
  "Schema and columns" => %w[schema_load db_connect],
  "Attribute methods" => %w[attribute_methods],
  "Templates compile" => %w[template_compile],
  "Callback chains compile" => %w[callbacks_compile],
}.freeze

def read(path) = File.exist?(path) ? JSON.parse(File.read(path)) : nil
def fmt_g(n) = n ? format("%.2f G", n / 1e9) : "–"
def fmt_m(n) = n ? format("%.0f M", n / 1e6) : "–"
def fmt_k(n) = n ? format("%.0f k", n / 1e3) : "–"
def pct(a, b) = a && b && b != 0 ? format("%.1f%%", 100.0 * a / b) : "–"
def aa(a, b) = a && b ? format("%.3f%%", 100.0 * (a - b).abs / [a, b].min) : "–"

def cg(dir, app, rep) = read(File.join(dir, "#{app}-callgrind-#{rep}.cg.json"))&.fetch("ir")

def seg_sum(ir, seg) = ir.sum { |k, v| k.start_with?("#{seg}/") ? v : 0 }

def boot_table(dir, label)
  rows = APPS.filter_map do |app|
    c1 = cg(dir, app, 1)
    c2 = cg(dir, app, 2)
    p1 = read(File.join(dir, "#{app}-phases-1.json"))
    p2 = read(File.join(dir, "#{app}-phases-2.json"))
    next unless c1 || p1
    b1 = c1 && seg_sum(c1, "boot")
    b2 = c2 && seg_sum(c2, "boot")
    fr = c1 && seg_sum(c1, "first_request")
    cyc1 = c1 && seg_sum(c1, "cycle1")
    cyc3 = c1 && seg_sum(c1, "cycle3")
    ob = p1 && p1.dig("marks", "boot", "objects")
    ob2 = p2 && p2.dig("marks", "boot", "objects")
    of = p1 && (p1.dig("marks", "first_request", "objects") - ob)
    gc = p1 && "#{p1.dig("marks", "boot", "gcs")}"
    "| #{app} | #{fmt_g(b1)} (#{aa(b1, b2)}) | #{fmt_k(ob)} (#{aa(ob, ob2)}) | #{gc} | #{fmt_m(fr)} | #{fmt_k(of)} | #{fmt_m(cyc1)} / #{fmt_m(cyc3)} | #{p1&.fetch("models")} / #{p1&.fetch("routes")} |"
  end
  ["#### #{label}", "",
   "| App | Boot Ir (A/A) | Boot objects (A/A) | GCs | First request Ir | First request objects | Cycle 1 / cycle 3 Ir | Models / routes |",
   "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |", *rows, ""]
end

def phase_table(dir, label, metric)
  data = APPS.filter_map do |app|
    if metric == :ir
      c1 = cg(dir, app, 1) or next
      total = seg_sum(c1, "boot") + seg_sum(c1, "first_request")
      vals = GROUPS.transform_values { |cats| cats.sum { |c| c1.fetch("boot/#{c}", 0) + c1.fetch("first_request/#{c}", 0) } }
      vals["First request (rest)"] = c1.fetch("first_request/first_request", 0) + c1.fetch("first_request/probe", 0)
    else
      p1 = read(File.join(dir, "#{app}-phases-1.json")) or next
      ph = p1["phases"]
      total = p1.dig("marks", "first_request", "objects")
      vals = GROUPS.transform_values { |cats| cats.sum { |c| ph["boot"].dig(c, "objects").to_i + ph["first_request"].dig(c, "objects").to_i } }
      vals["First request (rest)"] = ph["first_request"].dig("first_request", "objects").to_i + ph["first_request"].dig("probe", "objects").to_i
      vals["Ruby start (VM, RubyGems)"] = p1.dig("marks", "boot", "objects") - ph["boot"].sum { _2["objects"] } # before the probe ran
    end
    [app, total, vals]
  end
  return [] if data.empty?
  keys = data.first[2].keys
  ["#### #{label}", "",
   "| Phase | #{data.map(&:first).join(" | ")} |", "| --- |#{" ---: |" * data.size}",
   *keys.map { |k| "| #{k} | #{data.map { |_, t, v| pct(v[k], t) }.join(" | ")} |" },
   "| **Total** | #{data.map { |_, t, _| metric == :ir ? fmt_g(t) : fmt_k(t) }.join(" | ")} |", ""]
end

# Work done on first use after boot (first request and the first workload
# cycle), which a preforked server repeats in every worker.
def lazy_table(dir, label)
  cats = %w[attribute_methods schema_load db_connect template_compile callbacks_compile on_load]
  rows = APPS.filter_map do |app|
    c1 = cg(dir, app, 1) or next
    p1 = read(File.join(dir, "#{app}-phases-1.json"))
    vals = cats.map do |c|
      ir = %w[first_request cycle1].sum { |s| c1.fetch("#{s}/#{c}", 0) }
      ob = p1 ? %w[first_request cycle1].sum { |s| p1.dig("phases", s, c, "objects").to_i } : nil
      "#{fmt_m(ir)} / #{fmt_k(ob)}"
    end
    "| #{app} | #{vals.join(" | ")} | #{fmt_m(seg_sum(c1, "cycle3"))} |"
  end
  ["#### #{label}", "", "| App | #{cats.join(" | ")} | One warm cycle (cycle 3) |", "| --- |#{" ---: |" * (cats.size + 1)}", *rows, ""]
end

out = []
if boot_dir
  Dir[File.join(boot_dir, "*")].sort.each do |dir|
    name = File.basename(dir)
    out += boot_table(dir, "Boot to first request: #{name}")
    out += phase_table(dir, "Share of boot + first request instructions by phase: #{name}", :ir)
    out += phase_table(dir, "Share of boot + first request allocations by phase: #{name}", :objects)
    out += lazy_table(dir, "Lazy work in the first request and first workload cycle (Ir / objects): #{name}")
  end
end

if cow_dir && Dir.exist?(cow_dir)
  rows = []
  Dir[File.join(cow_dir, "*", "*", "*", "summary.json")].sort.each do |path|
    s = JSON.parse(File.read(path))
    m = s.dig("master", "smaps", "s0")
    ws = s["worker"].values
    avg = ->(k, snap) { ws.sum { _1.dig("smaps", snap, k) } / ws.size / 1024.0 }
    priv = %w[copied_by_worker copied_before_s0 new orphaned_by_others copied_or_faulted_after_s0]
    region = lambda do |name|
      ws.sum { |w| w.dig("classes_kb", "s2").select { |r, _| r.start_with?(name) }.sum { |_, h| priv.sum { h[_1].to_i } } } / ws.size / 1024.0
    end
    rows << [s["app"], s["config"], s["arm"], s["rep"], m["Rss"] / 1024.0, avg.("Rss", "s2"), avg.("Pss", "s2"),
      avg.("Private_Dirty", "s0"), avg.("Private_Dirty", "s1"), avg.("Private_Dirty", "s2"),
      region.("ruby-heap"), region.("malloc-main"), region.("anon"), region.("jit")]
  end
  # Compact view: per app and configuration, private dirty after 2,000 requests per arm, mean of the reps
  # with the two reps' spread (the A/A).
  agg = rows.group_by { |r| [r[0], r[1]] }
  arms = %w[plain warmup prefork]
  out << "#### Private dirty per worker after 2,000 requests (MB; mean of reps, rep spread in brackets)" << ""
  out << "| App | Config | Worker RSS (plain) | #{arms.join(" | ")} | warmup − plain | prefork − plain |"
  out << "| --- | --- | ---: |#{" ---: |" * (arms.size + 2)}"
  agg.sort.each do |(app, cfg), rs|
    by = arms.to_h { |a| [a, rs.select { _1[2] == a }.map { _1[9] }] }
    mean = ->(a) { by[a].empty? ? nil : by[a].sum / by[a].size }
    cell = ->(a) { by[a].empty? ? "–" : format("%.1f [%.1f]", mean.(a), by[a].max - by[a].min) }
    diff = ->(a) { mean.(a) && mean.("plain") ? format("%+.1f", mean.(a) - mean.("plain")) : "–" }
    rss = rs.select { _1[2] == "plain" }.map { _1[5] }
    out << "| #{app} | #{cfg} | #{rss.empty? ? "–" : format("%.0f", rss.sum / rss.size)} | #{arms.map(&cell).join(" | ")} | #{diff.("warmup")} | #{diff.("prefork")} |"
  end
  out << ""
  out << "#### Copy-on-write: per worker after 1,000 and 2,000 requests (MB, mean over workers)" << ""
  out << "| App | Config | Arm | Rep | Master RSS | Worker RSS | Worker PSS | Private dirty at boot | after 1,000 | after 2,000 | Ruby heap | malloc main | other anon | JIT code |"
  out << "| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"
  rows.each { |r| out << "| #{r[0..3].join(" | ")} | #{r[4..].map { format("%.1f", _1) }.join(" | ")} |" }
  out << ""
end
puts out
