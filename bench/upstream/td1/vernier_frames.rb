# frozen_string_literal: true

# Frames of a TD1 Vernier profile (Firefox format, wall mode), restricted to
# samples inside a request (TD1::Middleware#call on the stack), on any thread.
#
#   ruby vernier_frames.rb PROFILE.json [--min 1.0] [--json OUT] [--app APP]
#
# Prints the thread states of request time (running, GC, stalled on the GVL,
# idle = off CPU: database, Redis, sockets, locks), the self time of every
# frame at or over --min percent of request time with its owner (Rails
# component, gem, Ruby core or stdlib, app), the self time per owner, and the
# inclusive time of a list of entry points. A cfunc's self time is also
# charged to the first Ruby-defined frame below it ("caller owner").
require "json"

path = ARGV.fetch(0)
min = (ARGV.index("--min") && ARGV[ARGV.index("--min") + 1] || "1.0").to_f
json_out = ARGV.index("--json") && ARGV[ARGV.index("--json") + 1]
j = JSON.parse(File.read(path))
cats = j["meta"]["categories"].map { _1["name"] }

def owner(file)
  return "Ruby core" if file.nil? || file.empty? || file.start_with?("<internal:", "<cfunc>")
  return "Rails/#{$1}" if file =~ %r{/bundler/gems/rails-[0-9a-f]+/([a-z_]+)/}
  return "Ruby stdlib/#{File.basename(file, ".rb")}" if file =~ %r{/lib/ruby/\d+\.\d+\.\d+/} && file !~ %r{/gems/}
  return $1 if file =~ %r{/gems/(?:\d+\.\d+\.\d+[^/]*/)?(?:bundler/)?gems/([^/]+?)-(?:\d[^/]*|[0-9a-f]{12})/}
  return "app" if file =~ %r{/\.corpus/census[^/]*/(?!vendor/)}
  return "app vendor/#{$1}" if file =~ %r{/\.corpus/census[^/]*/vendor/(?:[^/]+/)*?([^/]+)/lib/}
  return "TD1 probe" if file.include?("bench/upstream/td1")
  return "Ruby core" if file.start_with?("/home/user/rubies/")
  "other (#{file[0, 60]})"
end

total = 0
states = Hash.new(0)
self_w = Hash.new(0)
incl_w = Hash.new(0)
owner_w = Hash.new(0)
caller_owner_w = Hash.new(0)
outside_app = 0
threads_used = []
meta_by_key = {}

j["threads"].each do |th|
  threads_used << th["name"]
  s = th["samples"]
  st = th["stackTable"]
  ft = th["frameTable"]
  fu = th["funcTable"]
  str = th["stringArray"]
  func_of_frame = ft["func"]
  key_of_func = fu["name"].each_index.map do |f|
    name = str[fu["name"][f]]
    file = fu["fileName"][f] && str[fu["fileName"][f]]
    k = "#{name}\t#{owner(file)}"
    meta_by_key[k] ||= { "name" => name, "owner" => owner(file), "file" => file.to_s.sub(%r{.*/(gems|bundler/gems)/}, ""), "line" => fu["lineNumber"][f] }
    k
  end
  middleware = fu["name"].each_index.select { str[fu["name"][_1]] == "TD1::Middleware#call" }
  # Per stack: its frames from leaf to root (memoized walk).
  frames_cache = {}
  frames = lambda do |sk|
    frames_cache[sk] ||= begin
      list = []
      while sk
        list << func_of_frame[st["frame"][sk]]
        sk = st["prefix"][sk]
      end
      list
    end
  end
  s["length"].times do |i|
    sk = s["stack"][i]
    next unless sk
    w = s["weight"] ? s["weight"][i] : 1
    fr = frames.(sk)
    unless fr.any? { middleware.include?(_1) }
      outside_app += w if fr.any? { str[fu["name"][_1]] == "Puma::Server#process_client" }
      next
    end
    total += w
    cat = cats[st["category"][sk]]
    state = case cat when "Idle" then "idle (off CPU)" when "Stalled" then "stalled (GVL wait)" when "GC" then "GC" else "running" end
    states[state] += w
    leaf = key_of_func[fr.first]
    self_w["#{state == "running" ? "" : "[#{state}] "}#{leaf}"] += w
    owner_w[meta_by_key[leaf]["owner"]] += w if state == "running" || state == "GC"
    if state == "running" && meta_by_key[leaf]["owner"] == "Ruby core"
      ruby_frame = fr.find { meta_by_key[key_of_func[_1]]["owner"] != "Ruby core" }
      caller_owner_w[ruby_frame ? meta_by_key[key_of_func[ruby_frame]]["owner"] : "Ruby core"] += w
    else
      caller_owner_w[meta_by_key[leaf]["owner"]] += w if state == "running"
    end
    fr.map { key_of_func[_1] }.uniq.each { incl_w[_1] += w }
  end
end

pct = ->(w) { 100.0 * w / total }
report = {
  "profile" => path, "threads" => threads_used, "request_samples" => total, "outside_app_in_puma" => outside_app,
  "states" => states.transform_values { pct.(_1).round(2) },
  "self" => self_w.sort_by { -_2 }.select { pct.(_2) >= min }.map { |k, w|
    state, key = k.start_with?("[") ? k.split("] ", 2).then { [_1[0][1..], _1[1]] } : ["running", k]
    m = meta_by_key.fetch(key)
    m.merge("state" => state, "self_pct" => pct.(w).round(2), "incl_pct" => pct.(incl_w[key]).round(2))
  },
  "owners_self" => owner_w.sort_by { -_2 }.map { [_1, pct.(_2).round(2)] },
  "owners_caller" => caller_owner_w.sort_by { -_2 }.map { [_1, pct.(_2).round(2)] },
  "inclusive_top" => incl_w.sort_by { -_2 }.first(150).map { |k, w| meta_by_key[k].merge("incl_pct" => pct.(w).round(2)) },
}
File.write(json_out, JSON.pretty_generate(report)) if json_out

puts "# #{path}"
puts
puts "Request samples: #{total} (threads: #{threads_used.uniq.join(", ")}); in Puma outside the app call: #{format("%.1f%%", pct.(outside_app))} of request samples"
puts
puts "| State | Share of request time |"
puts "| --- | ---: |"
report["states"].sort_by { -_2 }.each { puts "| #{_1} | #{format("%.1f%%", _2)} |" }
puts
puts "| Frame (self) | State | Self | Inclusive | Owner | Location |"
puts "| --- | --- | ---: | ---: | --- | --- |"
report["self"].each do |f|
  puts "| `#{f["name"]}` | #{f["state"]} | #{format("%.1f%%", f["self_pct"])} | #{format("%.1f%%", f["incl_pct"])} | #{f["owner"]} | #{f["file"]}:#{f["line"]} |"
end
puts
puts "Self time by owner (running and GC): " + report["owners_self"].first(15).map { "#{_1} #{format("%.1f%%", _2)}" }.join(", ")
puts
puts "Running time by caller owner (cfunc time charged to its Ruby caller): " + report["owners_caller"].first(15).map { "#{_1} #{format("%.1f%%", _2)}" }.join(", ")
