# frozen_string_literal: true

# ruby walk_app.rb RAILS_CLONE OUT APP OPS WATCH [--from SHA] [--to SHA] [--points N] [--share PCT] [--jobs N] [--pairs SHA,...]
# walk.rb for operations of an app, in the interpreter: measures OPS (comma-separated) at N points of the first-parent
# history and halves every interval in which WATCH moved by more than PCT. --pairs measures merges against their first
# parents instead, two runs a side, interleaved. Needs the slots of slot_census.rb; each commit is measured once and kept.
require "json"
require "open3"
require "optparse"
o = { from: "8ae3d84277", to: "e0ab9a5c59", points: 12, share: 0.5, jobs: 6 }
OptionParser.new do |p|
  p.on("--from S") { o[:from] = _1 }
  p.on("--to S") { o[:to] = _1 }
  p.on("--points N", Integer) { o[:points] = _1 }
  p.on("--share P", Float) { o[:share] = _1 }
  p.on("--jobs N", Integer) { o[:jobs] = _1 }
  p.on("--pairs LIST") { |v| o[:pairs] = v.split(",") }
end.parse!
rails, out, app, ops, watch = ARGV
git = ->(*a) { s, st = Open3.capture2("git", "-C", rails, *a); st.success? ? s.strip : raise(a.join(" ")) }
slots = Queue.new
o[:jobs].times { slots << "w#{_1 + 1}" }
bundling = Mutex.new # parallel installs corrupt each other's gems
measure = lambda do |sha, run|
  dir = File.join(out, app, "#{sha[0, 10]}-#{run}")
  json = File.join(dir, "#{app}-interpreter.json")
  unless File.exist?(json)
    slot = slots.pop
    begin
      log = "/tmp/walk-#{app}-#{sha[0, 10]}-#{run}.log"
      ok = bundling.synchronize { system("bash", "#{__dir__}/slot.sh", slot, app, "#{rails}@#{sha}", %i[out err] => log) }
      ok &&= system({ "SLOT" => slot }, "bash", "#{__dir__}/slot_run.sh", File.join(out, app), app, "interp", "#{rails}@#{sha}", "#{sha[0, 10]}-#{run}", ops, %i[out err] => [log, "a"])
      warn "#{Time.now.utc.strftime("%T")} #{sha[0, 10]}-#{run} #{File.exist?(json) ? "ok" : "FAILED, #{log}"}"
    ensure
      slots << slot
    end
  end
  next unless File.exist?(json)
  JSON.parse(File.read(json))["workloads"].to_h { [_1["workload"], [_1["ir_per_op"], _1["objects_per_op"]]] }
end
title = ->(sha) { git.("log", "-1", "--format=%h %cs %s", sha) }

if o[:pairs]
  jobs = o[:pairs].flat_map { |m| [1, 2].flat_map { |r| [[git.("rev-parse", m), r], [git.("rev-parse", "#{m}^1"), r]] } }
  got = jobs.uniq.map { |j| Thread.new { [j, measure.(*j)] } }.to_h(&:value)
  o[:pairs].each do |m|
    a, b = %w[^1 ^0].map { |s| [1, 2].map { got[[git.("rev-parse", "#{m}#{s}"), _1]] } }
    puts "## #{title.(m)}"
    next puts("  not measured") if [*a, *b].any?(&:nil?)
    a[0].each_key do |w|
      old, new = [a, b].map { |s| s.map { _1[w][0] } }
      puts format("  %+6.2f%% %+8d %+6.1f objects  A/A %.2f%%, %.2f%%  %s", 100 * (new.sum / old.sum - 1), (new.sum - old.sum) / 2,
        b[0][w][1] - a[0][w][1], 100 * (old[1] / old[0] - 1), 100 * (new[1] / new[0] - 1), w)
    end
  end
  exit
end

commits = git.("log", "--first-parent", "--reverse", "--format=%H", "#{o[:from]}..#{o[:to]}").split
commits.unshift(git.("rev-parse", o[:from]))
n = commits.size - 1
pending = (0..o[:points]).map { n * _1 / o[:points] }.uniq
at = {}
tried = {}
until pending.empty?
  pending.map { |i| tried[i] = true; Thread.new { [i, measure.(commits[i], 1)] } }.each { |t| i, v = t.value; at[i] = v if v }
  base = at[at.keys.min][watch][0]
  pending = at.keys.sort.each_cons(2).filter_map do |a, b|
    next if b - a < 2 || (at[b][watch][0] - at[a][watch][0]).abs <= o[:share] / 100 * base
    mid = (a + b) / 2
    mid = (a + 1...b).min_by { |i| [tried[i] ? 1 : 0, (i - mid).abs] } if tried[mid] # skip a commit that doesn't boot
    mid unless tried[mid]
  end
end
at[at.keys.min].each_key do |w|
  base = at[at.keys.min][w][0]
  puts "## #{w}: #{base.round} -> #{at[at.keys.max][w][0].round}"
  at.keys.sort.each_cons(2) do |a, b|
    d = at[b][w][0] - at[a][w][0]
    what = b - a == 1 ? title.(commits[b]) : "#{commits[a][0, 10]}..#{commits[b][0, 10]} (#{b - a} commits)"
    puts format("  %+6.2f%% %+8d %+6.1f objects  %s", 100 * d / base, d, at[b][w][1] - at[a][w][1], what)
  end
end
