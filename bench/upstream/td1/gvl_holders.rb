# frozen_string_literal: true

# GVL and lock analysis of a multi-threaded TD1 Vernier profile.
#
#   ruby gvl_holders.rb PROFILE.json [--json OUT]
#
# 1. Who holds the GVL while request threads wait for it: for every sample in
#    which a request thread is stalled (waiting for the GVL), the leaf frame of
#    the thread that was running at that time (nearest sample within one
#    interval), by frame and by owner.
# 2. Lock waits: idle samples inside a request whose leaf is a Mutex, Monitor
#    or ConditionVariable wait, by the first frame below them that is not Ruby
#    core (who takes the lock).
# 3. Long GVL holds: runs of consecutive running samples on one thread with the
#    same stack whose leaf is a C function (one call that did not release the
#    GVL), by leaf, for runs of at least 2 ms.
require "json"

def owner(file)
  return "Ruby core" if file.nil? || file.empty? || file.start_with?("<internal:", "<cfunc>")
  return "Rails/#{$1}" if file =~ %r{/bundler/gems/rails-[0-9a-f]+/([a-z_]+)/}
  return "Ruby stdlib/#{File.basename(file, ".rb")}" if file =~ %r{/lib/ruby/\d+\.\d+\.\d+/} && file !~ %r{/gems/}
  return $1 if file =~ %r{/gems/(?:\d+\.\d+\.\d+[^/]*/)?(?:bundler/)?gems/([^/]+?)-(?:\d[^/]*|[0-9a-f]{12})/}
  return "app" if file =~ %r{/\.corpus/census[^/]*/}
  return "TD1 probe" if file.include?("bench/upstream/td1")
  "Ruby core"
end

j = JSON.parse(File.read(ARGV.fetch(0)))
json_out = ARGV.index("--json") && ARGV[ARGV.index("--json") + 1]
cats = j["meta"]["categories"].map { _1["name"] }
interval_ms = j["meta"]["interval"].to_f

Sample = Struct.new(:time, :weight, :state, :leaf, :leaf_owner, :ruby_frame, :in_request, :stack_id, :lock_taker)
threads = {}
j["threads"].each do |th|
  s, st, ft, fu, str = th.values_at("samples", "stackTable", "frameTable", "funcTable", "stringArray")
  names = fu["name"].map { str[_1] }
  files = fu["fileName"].map { _1 && str[_1] }
  owners = files.map { owner(_1) }
  mw = names.each_index.select { names[_1] == "TD1::Middleware#call" }
  list = []
  s["length"].times do |i|
    sk = s["stack"][i] or next
    fr = []
    k = sk
    while k
      fr << ft["func"][st["frame"][k]]
      k = st["prefix"][k]
    end
    cat = cats[st["category"][sk]]
    state = case cat when "Idle" then :idle when "Stalled" then :stalled when "GC" then :gc else :running end
    ruby = fr.find { owners[_1] != "Ruby core" }
    taker = nil
    if state == :idle && names[fr.first].to_s.match?(/Mutex#(lock|synchronize)|Monitor#(enter|synchronize|mon_enter)|ConditionVariable#wait|Queue#pop|Thread::Queue/)
      taker = ruby && "#{names[ruby]} (#{owners[ruby]})"
    end
    list << Sample.new(s["time"][i], s["weight"] ? s["weight"][i] : 1, state, "#{names[fr.first]}", owners[fr.first],
      ruby && "#{names[ruby]} (#{owners[ruby]})", fr.any? { mw.include?(_1) }, sk, taker)
  end
  threads[th["tid"] || th["name"]] = list.sort_by(&:time)
end

def nearest(list, t, tol)
  lo = list.bsearch_index { _1.time >= t - tol } or return nil
  best = nil
  while lo < list.size && list[lo].time <= t + tol
    best = list[lo] if best.nil? || (list[lo].time - t).abs < (best.time - t).abs
    lo += 1
  end
  best
end

holders = Hash.new(0)
holder_owners = Hash.new(0)
stalled_total = 0
request_total = 0
states = Hash.new(0)
lock_waits = Hash.new(0)
threads.each do |tid, list|
  list.each do |smp|
    next unless smp.in_request
    request_total += smp.weight
    states[smp.state] += smp.weight
    lock_waits[smp.lock_taker] += smp.weight if smp.lock_taker
    next unless smp.state == :stalled
    stalled_total += smp.weight
    running = threads.reject { _1 == tid }.filter_map { |_, other| o = nearest(other, smp.time, interval_ms); o if o && %i[running gc].include?(o.state) }
    if running.empty?
      holders["(no running request thread sampled: Puma reactor, other thread, or between samples)"] += smp.weight
      next
    end
    running.each do |o|
      key = o.state == :gc ? "GC" : (o.leaf_owner == "Ruby core" ? "#{o.leaf} <- #{o.ruby_frame}" : "#{o.leaf} (#{o.leaf_owner})")
      holders[key] += smp.weight.to_f / running.size
      holder_owners[o.state == :gc ? "GC" : (o.ruby_frame || o.leaf_owner).to_s[/\(([^)]+)\)\z/, 1] || o.leaf_owner] += smp.weight.to_f / running.size
    end
  end
end

long = Hash.new { |h, k| h[k] = [0, 0, 0.0] } # runs, samples, longest ms
threads.each_value do |list|
  run = []
  flush = lambda do
    if run.size > 0 && run.first.leaf_owner == "Ruby core" && run.first.state == :running
      ms = run.last.time - run.first.time + interval_ms * run.last.weight
      if ms >= 2
        e = long["#{run.first.leaf} <- #{run.first.ruby_frame}"]
        e[0] += 1
        e[1] += run.sum(&:weight)
        e[2] = ms if ms > e[2]
      end
    end
    run = []
  end
  list.each do |smp|
    flush.() unless run.empty? || (smp.stack_id == run.last.stack_id && smp.state == run.last.state && smp.time - run.last.time <= interval_ms * (run.last.weight + 0.5))
    run << smp
  end
  flush.()
end

pct = ->(w) { (100.0 * w / request_total).round(2) }
report = {
  "profile" => ARGV[0], "interval_ms" => interval_ms, "request_samples" => request_total,
  "states" => states.transform_values { pct.(_1) },
  "gvl_holders" => holders.sort_by { -_2 }.first(40).map { [_1, pct.(_2)] },
  "gvl_holder_owners" => holder_owners.sort_by { -_2 }.map { [_1, pct.(_2)] },
  "lock_waits" => lock_waits.sort_by { -_2 }.map { [_1, pct.(_2)] },
  "long_cfunc_holds" => long.sort_by { -_2[1] }.first(30).map { |k, (runs, smp, max)| { "leaf" => k, "runs" => runs, "pct" => pct.(smp), "longest_ms" => max.round(1) } },
}
File.write(json_out, JSON.pretty_generate(report)) if json_out
puts "# #{ARGV[0]}"
puts
puts "Request time by thread state: " + report["states"].map { "#{_1} #{_2}%" }.join(", ")
puts
puts "## GVL holders while a request thread is stalled (share of all request time)"
report["gvl_holder_owners"].first(12).each { puts "* #{_1}: #{_2}%" }
puts
report["gvl_holders"].first(25).each { puts "* `#{_1}`: #{_2}%" }
puts
puts "## Lock waits inside requests"
report["lock_waits"].each { puts "* #{_1}: #{_2}%" }
puts
puts "## C calls holding the GVL for 2 ms or more"
report["long_cfunc_holds"].each { puts "* `#{_1["leaf"]}`: #{_1["runs"]} runs, #{_1["pct"]}% of request time, longest #{_1["longest_ms"]} ms" }
