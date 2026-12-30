# Real code: delete a random tenth of an app's files, compare with a fresh graph; add them again, compare again. Prints the time spent in edits and resolve.
# ruby edits-apps.rb WORKTREE CYCLES APP...
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
def loc(l) = (d = l.to_display; "#{l.uri}:#{d.start_line}:#{d.start_column}")
def snap(g)
  out = Hash.new { |h, k| h[k] = [] }
  g.declarations.each do |d|
    defs = d.definitions.map { loc(_1.location) }.sort; refs = d.respond_to?(:references) ? d.references.map { loc(_1.location) }.sort : []
    next if defs.empty? && refs.empty?
    n = d.name; out["decl #{n}"] = d.class.name; out["defs #{n}"] = defs; out["ancestors #{n}"] = d.ancestors.map(&:name) if d.respond_to?(:ancestors)
    out["visibility #{n}"] = d.visibility if d.respond_to?(:visibility); out["target #{n}"] = d.target&.name if d.respond_to?(:target)
  end
  g.constant_references.group_by { loc(_1.location) }.each { |l, rs| out["ref #{l}"] = rs.map { |r| r.is_a?(Rubydex::ResolvedConstantReference) ? r.declaration.name : "?" }.sort }
  out
end
def build(src) = Rubydex::Graph.new.tap { |g| src.each { |f, s| g.index_source("file://#{f}", s, "ruby") }; g.resolve }
def clock = Process.clock_gettime(Process::CLOCK_MONOTONIC)
ARGV[2..].each do |app|
  pid = fork do
    src = Dir.glob("#{app}/**/*.{rb,rake}").sort.to_h { [_1, File.read(_1)] }.select { _2.valid_encoding? }
    g = build(src); spent = 0.0; r = Random.new(7)
    ARGV[1].to_i.times do |c|
      gone = src.keys.sample([src.size / 10, 1].max, random: r)
      [["delete", ->(f) { g.delete_document("file://#{f}") }, src.except(*gone)], ["re-add", ->(f) { g.index_source("file://#{f}", src[f], "ruby") }, src]].each do |label, op, now|
        t = clock; gone.each(&op); g.resolve; spent += clock - t
        a, b = snap(g), snap(build(now)); d = (a.keys | b.keys).reject { (a.key?(_1) ? a[_1] : nil) == (b.key?(_1) ? b[_1] : nil) }
        puts "#{File.basename(app)} #{c} #{label}: #{d.size} differ #{d.group_by { _1.split.first }.transform_values(&:size)}"
        d.first((ENV["V"] || 0).to_i).each { puts "   #{_1}: edited=#{a[_1].inspect[0, 200]} fresh=#{b[_1].inspect[0, 200]}" }
      end
    end
    puts "#{File.basename(app)} files=#{src.size} seconds=#{spent.round(2)}"; $stdout.flush; exit!(0)
  end
  Process.wait(pid); puts "#{File.basename(app)} CRASH #{$?}" unless $?.success?
end
