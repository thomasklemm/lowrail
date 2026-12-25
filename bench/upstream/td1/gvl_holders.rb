# frozen_string_literal: true

# GVL and lock analysis of a multi-threaded TD1 Vernier profile.
#
#   ruby gvl_holders.rb PROFILE.json [--json OUT]
#
# 1. Where request threads stall: the frame that gave up the GVL (the leaf
#    below Vernier's Stalled pseudo-frame), by frame and by owner, and the
#    first non-core frame below it.
# 2. Who holds the GVL meanwhile: for every stalled sample of a request
#    thread, the running thread nearest in time (within one interval), by its
#    leaf frame and owner.
# 3. Lock waits: idle samples inside a request whose leaf is a Mutex, Monitor,
#    ConditionVariable or Queue wait, by the first non-core frame below them.
# 4. Long GVL holds: runs of consecutive running samples on one thread with the
#    same stack whose leaf is a C function, of at least 2 ms.
require_relative "vernier_profile"

prof = VernierProfile.new(ARGV.fetch(0))
json_out = ARGV.index("--json") && ARGV[ARGV.index("--json") + 1]
cats = prof.categories
interval_ms = prof.interval_ms
LOCK = /Mutex#(lock|synchronize)|Monitor#(enter|synchronize|mon_enter)|ConditionVariable#wait|Queue#pop|SizedQueue#push/

Sample = Struct.new(:time, :weight, :state, :leaf, :leaf_owner, :ruby_frame, :in_request, :stack_id, :lock_taker)
threads = {}
prof.threads.each do |th|
  owners = th.func_file.map { VernierProfile.owner(_1) }
  names = th.func_name
  mw = names.each_index.select { names[_1] == "TD1::Middleware#call" }
  list = []
  th.stacks.each_with_index do |sk, i|
    next unless sk
    fr = th.frames_of.(sk)
    cat = cats[th.category_of.(sk)]
    state = case cat when "Idle" then :idle when "Stalled" then :stalled when "GC" then :gc else :running end
    real = fr.drop_while { %w[Idle Stalled].include?(names[_1].to_s) || names[_1].to_s.start_with?("(") }
    real = fr if real.empty?
    ruby = real.find { owners[_1] != "Ruby core" }
    ruby_s = ruby && "#{names[ruby]} (#{owners[ruby]})"
    taker = state == :idle && names[real.first].to_s.match?(LOCK) ? ruby_s : nil
    list << Sample.new(th.times[i], th.weights[i], state, names[real.first].to_s, owners[real.first], ruby_s, real.any? { mw.include?(_1) }, sk, taker)
  end
  threads[th.name + "##{threads.size}"] = list.sort_by(&:time)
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

label = ->(s) { s.leaf_owner == "Ruby core" ? "#{s.leaf} <- #{s.ruby_frame}" : "#{s.leaf} (#{s.leaf_owner})" }
stall_sites = Hash.new(0)
stall_owner = Hash.new(0)
holders = Hash.new(0)
holder_owners = Hash.new(0)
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
    stall_sites[label.(smp)] += smp.weight
    stall_owner[smp.ruby_frame.to_s[/\(([^)]+)\)\z/, 1] || smp.leaf_owner] += smp.weight
    running = threads.reject { _1 == tid }.filter_map { |_, other| o = nearest(other, smp.time, interval_ms); o if o && %i[running gc].include?(o.state) }
    if running.empty?
      holders["(no running thread sampled nearby)"] += smp.weight
      next
    end
    running.each do |o|
      key = o.state == :gc ? "GC" : (o.in_request ? label.(o) : "outside a request: #{label.(o)}")
      holders[key] += smp.weight.to_f / running.size
      own = o.state == :gc ? "GC" : (o.in_request ? (o.ruby_frame.to_s[/\(([^)]+)\)\z/, 1] || o.leaf_owner) : "outside a request (Puma reactor, other threads)")
      holder_owners[own] += smp.weight.to_f / running.size
    end
  end
end

long = Hash.new { |h, k| h[k] = [0, 0, 0.0] } # runs, samples, longest ms
threads.each_value do |list|
  run = []
  flush = lambda do
    if run.any? && run.first.leaf_owner == "Ruby core" && run.first.state == :running && run.first.in_request
      ms = run.last.time - run.first.time + interval_ms * run.last.weight
      if ms >= 2
        e = long[label.(run.first)]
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
  "stall_sites" => stall_sites.sort_by { -_2 }.first(40).map { [_1, pct.(_2)] },
  "stall_owners" => stall_owner.sort_by { -_2 }.map { [_1, pct.(_2)] },
  "gvl_holders" => holders.sort_by { -_2 }.first(40).map { [_1, pct.(_2)] },
  "gvl_holder_owners" => holder_owners.sort_by { -_2 }.map { [_1, pct.(_2)] },
  "lock_waits" => lock_waits.sort_by { -_2 }.map { [_1, pct.(_2)] },
  "long_cfunc_holds" => long.sort_by { -_2[1] }.first(30).map { |k, (runs, smp, max)| { "leaf" => k, "runs" => runs, "pct" => pct.(smp), "longest_ms" => max.round(1) } },
}
File.write(json_out, JSON.pretty_generate(report)) if json_out
puts "# #{ARGV[0]}"
puts
puts "Request time by thread state (% of request samples): " + report["states"].map { "#{_1} #{_2}" }.join(", ")
puts
puts "## Where request threads gave up the GVL and then waited for it"
report["stall_owners"].first(10).each { puts "* #{_1}: #{_2}%" }
puts
report["stall_sites"].first(20).each { puts "* `#{_1}`: #{_2}%" }
puts
puts "## Who held the GVL meanwhile"
report["gvl_holder_owners"].first(12).each { puts "* #{_1}: #{_2}%" }
puts
report["gvl_holders"].first(15).each { puts "* `#{_1}`: #{_2}%" }
puts
puts "## Lock waits inside requests"
report["lock_waits"].each { puts "* #{_1}: #{_2}%" }
puts
puts "## C calls holding the GVL for 2 ms or more inside requests"
report["long_cfunc_holds"].each { puts "* `#{_1["leaf"]}`: #{_1["runs"]} runs, #{_1["pct"]}% of request time, longest #{_1["longest_ms"]} ms" }
