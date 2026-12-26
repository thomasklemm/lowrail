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
require_relative "vernier_profile"

path = ARGV.fetch(0)
min = (ARGV.index("--min") && ARGV[ARGV.index("--min") + 1] || "1.0").to_f
json_out = ARGV.index("--json") && ARGV[ARGV.index("--json") + 1]
prof = VernierProfile.new(path)
cats = prof.categories

total = 0
states = Hash.new(0)
self_w = Hash.new(0)
incl_w = Hash.new(0)
owner_w = Hash.new(0)
caller_owner_w = Hash.new(0)
core_callers = Hash.new { |h, k| h[k] = Hash.new(0) }
outside_app = 0
threads_used = []
meta_by_key = {}

prof.threads.each do |th|
  key_of_func = th.func_name.each_index.map do |f|
    own = VernierProfile.owner(th.func_file[f])
    k = "#{th.func_name[f]}\t#{own}"
    meta_by_key[k] ||= { "name" => th.func_name[f], "owner" => own, "file" => VernierProfile.short(th.func_file[f]), "line" => th.func_line[f] }
    k
  end
  middleware = th.func_name.each_index.select { th.func_name[_1] == "TD1::Middleware#call" }
  used = false
  th.stacks.each_with_index do |sk, i|
    next unless sk
    w = th.weights[i]
    fr = th.frames_of.(sk)
    unless fr.any? { middleware.include?(_1) }
      outside_app += w if fr.any? { th.func_name[_1] == "Puma::Server#process_client" }
      next
    end
    used = true
    total += w
    cat = cats[th.category_of.(sk)]
    state = case cat when "Idle" then "idle (off CPU)" when "Stalled" then "stalled (GVL wait)" when "GC" then "GC" else "running" end
    states[state] += w
    # Idle and Stalled samples end in a pseudo-frame; the frame that blocked is the next one.
    real = fr.drop_while { %w[Idle Stalled].include?(th.func_name[_1].to_s) || th.func_name[_1].to_s.start_with?("(") }
    real = fr if real.empty?
    leaf = key_of_func[real.first]
    self_w["#{state == "running" ? "" : "[#{state}] "}#{leaf}"] += w
    owner_w[meta_by_key[leaf]["owner"]] += w if state == "running" || state == "GC"
    if state == "running" && meta_by_key[leaf]["owner"] == "Ruby core"
      ruby_frame = real.find { meta_by_key[key_of_func[_1]]["owner"] != "Ruby core" }
      caller_owner_w[ruby_frame ? meta_by_key[key_of_func[ruby_frame]]["owner"] : "Ruby core"] += w
      core_callers[leaf][ruby_frame ? key_of_func[ruby_frame] : leaf] += w
    elsif state == "running"
      caller_owner_w[meta_by_key[leaf]["owner"]] += w
    end
    real.map { key_of_func[_1] }.uniq.each { incl_w[_1] += w }
  end
  threads_used << th.name if used
end

pct = ->(w) { 100.0 * w / total }
report = {
  "profile" => path, "threads" => threads_used, "request_samples" => total, "outside_app_in_puma" => outside_app,
  "states" => states.transform_values { pct.(_1).round(2) },
  "self" => self_w.sort_by { -_2 }.select { pct.(_2) >= min }.map { |k, w|
    state, key = k.start_with?("[") ? k.split("] ", 2).then { [_1[0][1..], _1[1]] } : ["running", k]
    m = meta_by_key.fetch(key)
    callers = state == "running" ? core_callers[key].sort_by { -_2 }.first(3).map { |c, cw| "#{meta_by_key[c]["name"]} (#{meta_by_key[c]["owner"]}) #{format("%.1f%%", pct.(cw))}" } : []
    m.merge("state" => state, "self_pct" => pct.(w).round(2), "incl_pct" => pct.(incl_w[key]).round(2), "callers" => callers)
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
puts "| Frame (self) | State | Self | Inclusive | Owner | Location | Top callers outside Ruby core |"
puts "| --- | --- | ---: | ---: | --- | --- | --- |"
report["self"].each do |f|
  puts "| `#{f["name"]}` | #{f["state"]} | #{format("%.1f%%", f["self_pct"])} | #{format("%.1f%%", f["incl_pct"])} | #{f["owner"]} | #{f["file"]}:#{f["line"]} | #{f["callers"].join("; ")} |"
end
puts
puts "Self time by owner (running and GC): " + report["owners_self"].first(15).map { "#{_1} #{format("%.1f%%", _2)}" }.join(", ")
puts
puts "Running time by caller owner (cfunc time charged to its Ruby caller): " + report["owners_caller"].first(15).map { "#{_1} #{format("%.1f%%", _2)}" }.join(", ")
