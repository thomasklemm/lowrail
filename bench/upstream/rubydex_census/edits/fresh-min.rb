# Shrink a crash of a plain index + resolve: files, then lines. ruby fresh-min.rb WORKTREE APPDIR WITHOUT_TENTH(0/1) PATTERN
$:.unshift File.join(ARGV[0], "lib"); require "rubydex"
APP, PAT = ARGV[1], ARGV[3]
SRC = Dir.glob("#{APP}/**/*.{rb,rake}").sort.to_h { [_1, File.read(_1)] }.select { _2.valid_encoding? }
SRC.reject! { |k, _| (@gone ||= SRC.keys.sample(SRC.size / 10, random: Random.new(7))).include?(k) } if ARGV[2] == "1"
def crash?(src)
  err = "/tmp/fresh-min-#{$$}.err"
  pid = fork { $stderr.reopen(err, "w"); g = Rubydex::Graph.new; src.each { |f, s| g.index_source("file://#{f}", s, "ruby") }; g.resolve; exit!(0) }
  Process.wait(pid); !$?.success? && File.read(err, 5000).to_s.include?(PAT)
end
def ddmin(items)
  n = 2
  while items.size >= 2
    chunks = items.each_slice((items.size / n.to_f).ceil).to_a
    if (c = chunks.find { yield _1 }) then items = c; n = 2; next end
    if (c = chunks.map { |x| items - x }.find { yield _1 }) then items = c; n = [n - 1, 2].max; next end
    break if n >= items.size
    n = [n * 2, items.size].min
  end
  items
end
abort "not reproduced" unless crash?(SRC)
files = ddmin(SRC.keys) { |ks| crash?(SRC.slice(*ks)) }; src = SRC.slice(*files); warn "files: #{files.size}"
2.times { src.keys.each { |f| src = src.merge(f => ddmin(src[f].lines.each_with_index.to_a) { |ls| crash?(src.merge(f => ls.map(&:first).join)) }.map(&:first).join) } }
src.each { |f, s| puts "### #{f.delete_prefix(APP)}", s }
