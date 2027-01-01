# frozen_string_literal: true

# Ranks sites.rb's output. Shares are percent of a request's samples: every workload weighs the same inside an app and
# every app the same overall (ce2-X counts as more workloads of X). The census client and harness are left out.
#   ruby rank.rb REDUCED.json kinds|mechanisms|generic|machinery|lines|methods|entries|inclusive|callers [LIMIT] [REGEXP]
# callers: who runs the sites that match REGEXP. inclusive: a method and everything below it.
# generic: call sites that leave compiled code through a generic send, by the call machinery they run there.
require "json"

CLIENT = %r{/gems/rack-test-|bench/upstream|/gems/rack-[\d.]+/lib/rack/mock}
MACHINERY = %w[dispatch interp].freeze
Site = Struct.new(:method, :path, :insn, :line, :how)

def parse(text)
  name, insn, line, *how = text.split(" | ")
  method, path = name.split("@", 2)
  path = path.to_s.sub(/:\d+\z/, "").sub(%r{\A.*/bundler/gems/rails-\h+/}, "RAILS/").sub(%r{\A.*/gems/}, "GEM/").sub(%r{\A.*/\.corpus/[^/]+/}, "APP/").sub(%r{\A.*/lib/ruby/4\.1\.0/}, "RUBY/")
  Site.new(method, path, insn, line, how.last.to_s.delete_prefix("gen_send_"))
end

file, what, limit, filter = ARGV
limit = Integer(limit || 40)
filter = Regexp.new(filter || "")
runs = JSON.parse(File.read(file))
cache = Hash.new { |h, k| h[k] = parse(k) }
apps = runs.group_by { _1["app"].delete_prefix("ce2-") }
shares = Hash.new { |h, k| h[k] = Hash.new(0.0) }
apps.each do |app, list|
  windows = list.flat_map { _1["windows"] }.select { _1["samples"] > 500 }
  windows.each do |w|
    rows = w["rows"].reject { |site, *| cache[site].path.match?(CLIENT) }
    total = rows.sum(&:last)
    add = ->(key, n) { shares[key][app] += 100.0 * n / total / windows.size }
    if what == "inclusive"
      w["inclusive"].each { |text, n| site = cache[text]; add.([site.path, site.method], n) if "#{site.path} #{site.method}".match?(filter) }
      next
    elsif what == "callers"
      w["callers"].each do |text, from, n|
        site = cache[text]
        next unless "#{site.path}:#{site.line} #{site.method}".match?(filter)
        from = cache[from]
        add.(["#{from.path}:#{from.line}", from.method, "->", site.method], n)
      end
      next
    end
    rows.each do |text, kind, entry, n|
      site = cache[text]
      rails = site.path.start_with?("RAILS/")
      key = case what
      when "kinds" then [kind]
      when "mechanisms" then (["#{site.insn} #{site.how}"] if MACHINERY.include?(kind))
      when "generic" then (["#{site.path}:#{site.line}", site.method, "#{site.insn} #{site.how} #{entry}"] if kind != "c" && kind != "gc" && entry.match?(/\Arb_vm_(opt_send|send|invoke)/))
      when "machinery" then (["#{site.path}:#{site.line}", site.method, "#{site.insn} #{site.how} #{entry}"] if MACHINERY.include?(kind))
      when "lines" then ["#{site.path}:#{site.line}", site.method]
      when "methods" then [site.path, site.method]
      when "entries" then ["#{site.path}:#{site.line}", site.method, entry, kind]
      end
      next if key.nil? || !key.join(" ").match?(filter)
      add.(key, n)
    end
  end
end
names = apps.keys
puts [*names.map { _1[0, 8].rjust(8) }, "    mean", "apps>=.05"].join(" ")
shares.map { |k, v| [k, v, v.values.sum / names.size] }.sort_by { -_3 }.first(limit).each do |k, v, mean|
  puts [*names.map { format("%8.3f", v.fetch(_1, 0)) }, format("%8.3f", mean), format("%3d", v.count { |_, x| x >= 0.05 }), k.join("  ")].join(" ")
end
puts format("%s total %.2f%% mean", what, shares.sum { |_, v| v.values.sum / names.size })
