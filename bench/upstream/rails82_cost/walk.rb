# frozen_string_literal: true

# ruby walk.rb RAILS_CLONE OUT_DIR [mode] [--points N] [--share PCT] [--from SHA] [--to SHA] [--jobs N] ONLY-REGEXP
# Where per-call cases changed: measures them at N points of the first-parent history, then halves every interval in
# which a case moved by more than PCT of its first value until single merges remain. Each commit is measured once and
# kept in OUT_DIR, so a second walk over the same cases reuses it. SQL_ONLY=1 walks objects, natively.
# WATCH=regexp halves only for those of the cases. Steps below PCT are not resolved.
require "json"
require "open3"
require "optparse"
require "digest"
o = { points: 12, share: 1.0, from: "8ae3d84277", to: "e0ab9a5c59", jobs: 2 }
OptionParser.new do |p|
  p.on("--points N", Integer) { o[:points] = _1 }
  p.on("--share P", Float) { o[:share] = _1 }
  p.on("--from S") { o[:from] = _1 }
  p.on("--to S") { o[:to] = _1 }
  p.on("--jobs N", Integer) { o[:jobs] = _1 }
end.parse!
rails, out, *rest = ARGV
only, mode = rest.reverse
mode ||= "interp"
git = ->(*a, dir: rails) { s, st = Open3.capture2("git", "-C", dir, *a); st.success? ? s.strip : raise(a.join(" ")) }
commits = git.("log", "--first-parent", "--reverse", "--format=%H", "#{o[:from]}..#{o[:to]}").split
commits.unshift(git.("rev-parse", o[:from]))
key = Digest::SHA256.hexdigest("#{only} #{mode} #{ENV["DB"]} #{ENV["SQL_ONLY"]}")[0, 8]
dir = File.join(out, key)
Dir.mkdir(out) unless Dir.exist?(out)
Dir.mkdir(dir) unless Dir.exist?(dir)
File.write("#{dir}/what", "#{only}\t#{mode}\t#{ENV["DB"]}\n")
trees = Queue.new
o[:jobs].times do |i|
  tree = File.expand_path("~/trees/walk-#{key}-#{i}")
  git.("worktree", "add", "-q", "--detach", tree, o[:to]) unless Dir.exist?(tree)
  trees << tree
end
measure = lambda do |sha|
  file = "#{dir}/#{sha[0, 12]}.json"
  unless File.exist?(file)
    tree = trees.pop
    begin
      git.("checkout", "-q", "--detach", "--force", sha, dir: tree)
      Open3.capture2e({ "ONLY" => only }, "bash", "#{__dir__}/percall.sh", tree, file, mode).then { |log, st| File.write(file.sub("json", "log"), log) unless st.success? }
    ensure
      trees << tree
    end
  end
  abort "#{sha} failed, see #{file.sub("json", "log")}" unless File.exist?(file)
  JSON.parse(File.read(file))["cases"].to_h { [_1["case"], [_1["ir"] || _1["objects"], _1["objects"]]] }
end
n = commits.size - 1
pending = (0..o[:points]).map { |i| n * i / o[:points] }.uniq
at = {}
watch = Regexp.new(ENV.fetch("WATCH", ""))
until pending.empty?
  pending.each_slice(o[:jobs]) { |s| s.map { |i| Thread.new { [i, measure.(commits[i])] } }.each { |t| i, v = t.value; at[i] = v } }
  pending = at.keys.sort.each_cons(2).filter_map do |a, b|
    next if b - a < 2
    moved = at[a].any? { |c, (ir, _)| ir && watch.match?(c) && at[b][c]&.first && (at[b][c][0] - ir).abs > o[:share] / 100 * (at[0][c]&.first || ir) }
    (a + b) / 2 if moved
  end
end
cases = at.values.flat_map(&:keys).uniq
cases.each do |c|
  known = at.keys.sort.select { at[_1][c]&.first }
  base = at[known.first][c][0]
  puts "## #{c}: #{base.round} -> #{at[known.last][c][0].round} (#{format("%+.1f%%", 100 * (at[known.last][c][0] / base - 1))}), objects #{at[known.first][c][1]} -> #{at[known.last][c][1]}"
  known.each_cons(2) do |a, b|
    d = 100 * (at[b][c][0] - at[a][c][0]) / base
    next if d.abs < o[:share]
    what = b - a == 1 ? git.("log", "-1", "--format=%h %cs %s", commits[b]) : "#{commits[a][0, 10]}..#{commits[b][0, 10]} (#{b - a} commits)"
    puts format("  %+6.2f%% %+6.1f objects  %s", d, at[b][c][1] - at[a][c][1], what)
  end
end
