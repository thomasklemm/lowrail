# Tables from count_requests.rb output: per workload (total, ok, denied per request) and per call site.
#   ruby census_table.rb DIR/*.json > census-table.md
require "json"
TYPES = %w[iseq cfunc attrset ivar bmethod zsuper alias undef notimplemented optimized missing refined]
runs = ARGV.map { JSON.parse(File.read(_1)) }

def owner(path)
  case path
  when %r{/rails-\h+/(\w+)/} then "Rails #{$1}"
  when %r{/gems/([^/]+?)-\d[^/]*/} then $1
  when %r{/bundler/gems/([^/]+?)-\h+/} then $1
  when %r{/lib/ruby/\d[^/]*/([^/.]+)} then "stdlib #{$1}"
  when /\A<internal:(\w+)/ then "core #{$1}"
  else "app"
  end
end

def short(path) = path.sub(%r{.*/rails-\h+/}, "").sub(%r{.*/gems/}, "").sub(%r{.*/lib/ruby/\d[^/]*/}, "").sub(%r{.*/\.corpus/censusz14-[^/]+/}, "")

puts "## Per workload (calls per request after warm-up)", "",
  "| app | workload | protected sends | ok | denied | sites |", "| --- | --- | ---: | ---: | ---: | ---: |"
sites = Hash.new { |h, k| h[k] = { calls: 0.0, max: 0.0, apps: {}, workloads: 0, denied: 0.0 } }
totals = Hash.new(0.0)
runs.each do |run|
  app = run["app"]
  run["workloads"].each do |w|
    next puts("| #{app} | #{w["workload"]} | error: #{w["error"]} | | | |") if w["error"]
    n = w["n"].to_f
    ok = w["sites"].sum { _1["ok"] } / n
    denied = w["sites"].sum { _1["denied"] } / n
    totals[app] += ok + denied
    puts "| #{app} | #{w["workload"]} | #{(ok + denied).round(1)} | #{ok.round(1)} | #{denied.round(1)} | #{w["sites"].size} |"
    w["sites"].each do |s|
      k = [short(s["path"]), s["line"], s["callee"], TYPES[s["def_type"]], owner(s["path"])]
      c = (s["ok"] + s["denied"]) / n
      e = sites[k]
      e[:calls] += c; e[:max] = c if c > e[:max]; e[:apps][app] = true; e[:workloads] += 1; e[:denied] += s["denied"] / n
    end
  end
end
workloads = runs.sum { |r| r["workloads"].count { !_1["error"] } }
puts "", "## Per app", "", "| app | workloads | protected sends per request (mean over workloads) |", "| --- | ---: | ---: |"
runs.each { |r| k = r["workloads"].count { !_1["error"] }; puts "| #{r["app"]} | #{k} | #{(totals[r["app"]] / k).round(1)} |" }
puts "", "## Per call site (#{sites.size} sites, #{workloads} workloads)", "",
  "Calls per request: summed over workloads / mean per workload that reaches the site / the largest workload.", "",
  "| site | callee | method type | owner | calls/request sum / mean / max | denied sum | workloads | apps |",
  "| --- | --- | --- | --- | --- | ---: | ---: | --- |"
sites.sort_by { |k, e| [-e[:apps].size, -e[:calls]] }.each do |(path, line, callee, type, own), e|
  puts "| `#{path}:#{line}` | `#{callee}` | #{type} | #{own} | #{e[:calls].round(1)} / #{(e[:calls] / e[:workloads]).round(1)} / #{e[:max].round(1)} | " \
    "#{e[:denied].round(1)} | #{e[:workloads]} | #{e[:apps].size} (#{e[:apps].keys.join(", ")}) |"
end

# count.patch v2: distinct caller self classes per (site, receiver class), and per shared call cache the misses a
# replay of proto's and proto2's caller-class guard takes (calls whose caller class is not the remembered one).
exit unless runs.any? { |r| r["workloads"].any? { _1["caches"] } }
multi = Hash.new { |h, k| h[k] = { max: 0, apps: {} } }
runs.each do |run|
  run["workloads"].each do |w|
    w.fetch("sites", []).each do |s|
      (s["callers"] || []).each do |recv, n|
        next if n < 2
        e = multi[[short(s["path"]), s["line"], s["callee"], recv]]
        e[:max] = n if n > e[:max]; e[:apps][run["app"]] = true
      end
    end
  end
end
puts "", "## Sites where more than one caller class reaches one receiver class", ""
if multi.empty?
  puts "None: every (site, receiver class) pair saw one caller self class in every workload."
else
  puts "| site | callee | receiver class | caller classes (max per workload) | apps |", "| --- | --- | --- | ---: | --- |"
  multi.sort_by { -_2[:max] }.each { |(p, l, c, r), e| puts "| `#{p}:#{l}` | `#{c}` | `#{r}` | #{e[:max]} | #{e[:apps].keys.join(", ")} |" }
end
puts "", "## Replayed guard misses per shared call cache", "",
  "Per workload and request: protected sends, misses of proto's one-class guard and of proto2's second-chance guard " \
  "(a miss takes master's path plus the cache update), and the caches with more than one caller class.", "",
  "| app | workload | sends | proto misses | proto2 misses | caches | caches with >1 caller class |", "| --- | --- | ---: | ---: | ---: | ---: | ---: |"
worst = Hash.new { |h, k| h[k] = [0.0, 0.0, 0.0, 0, {}] }
runs.each do |run|
  run["workloads"].each do |w|
    next unless w["caches"]
    n = w["n"].to_f
    cs = w["caches"]
    puts "| #{run["app"]} | #{w["workload"]} | #{(cs.sum { _1["calls"] } / n).round(1)} | #{(cs.sum { _1["miss_proto"] } / n).round(2)} | " \
      "#{(cs.sum { _1["miss_proto2"] } / n).round(2)} | #{cs.size} | #{cs.count { _1["caller_classes"] > 1 }} |"
    cs.each do |c|
      e = worst[[c["receiver"], c["callee"]]]
      e[0] += c["calls"] / n; e[1] += c["miss_proto"] / n; e[2] += c["miss_proto2"] / n
      e[3] = c["caller_classes"] if c["caller_classes"] > e[3]; e[4][run["app"]] = true
    end
  end
end
puts "", "Caches by proto misses (summed per request over workloads):", "",
  "| receiver class | callee | sends | proto misses | proto2 misses | caller classes (max) | apps |", "| --- | --- | ---: | ---: | ---: | ---: | --- |"
worst.select { _2[1] > 0 }.sort_by { -_2[1] }.first(30).each do |(r, c), e|
  puts "| `#{r}` | `#{c}` | #{e[0].round(1)} | #{e[1].round(2)} | #{e[2].round(2)} | #{e[3]} | #{e[4].keys.join(", ")} |"
end
