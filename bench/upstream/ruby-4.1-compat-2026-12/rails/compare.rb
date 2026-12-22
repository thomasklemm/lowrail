# Compares Rails suite logs across runs: totals, failing test identities, warnings and [BUG] lines,
# normalized so paths match across Rubies and worktrees. A line counts only when the base run lacks it.
# usage: ruby compare.rb BASE_RUN OTHER_RUN... (run = ~/src/runs/<tree>-<ruby>-<mode>)
base = File.expand_path("~/src/runs")
runs = ARGV

def norm(line)
  line.gsub(%r{/home/user/src/bundle-[^/]+/ruby/[^/]+/(?:bundler/)?gems/}, "GEMS/")
      .gsub(%r{/home/user/(?:\.local/share/mise/installs/ruby/[^/]+|rubies/[^/]+)/lib/ruby/(?:gems/)?[^/]+/(?:gems/)?}, "RUBYLIB/")
      .gsub(%r{/home/user/src/rails-[^/]+/}, "RAILS/")
      .gsub(/0x\h+/, "0xX").gsub(%r{/tmp/[\w.-]+}, "/tmp/X").gsub(/\d+(\.\d+)?s\b/, "Ns").gsub(/#<[^>]{40,}>/, "#<X>").strip
end

def parse(path)
  lines = File.binread(path).force_encoding("UTF-8").scrub.lines
  totals = lines.grep(/^\d+ (runs|tests)/).map(&:strip)
  fails = []
  lines.each_with_index do |l, i|
    next unless l =~ /^\s*(?:\d+\) )?(Failure|Error):\s*$/
    id = lines[i + 1].to_s.strip.sub(/ \[.*\]:?\z/, "").sub(/:\z/, "")
    msg = lines[i + 2].to_s.strip
    fails << ["#{$1}: #{id}", norm(msg)[0, 200]]
  end
  warns = lines.grep(/warning:/).map { |l| norm(l) }.tally
  bugs = lines.grep(/\[BUG\]|Segmentation fault|SIGSEGV/).map { |l| norm(l) }
  { totals: totals, fails: fails.uniq, warns: warns, bugs: bugs.uniq }
end

comps = Dir["#{base}/#{runs.first}/*.log"].map { |f| File.basename(f, ".log") }.sort
comps.each do |comp|
  res = runs.to_h { |r| p = "#{base}/#{r}/#{comp}.log"; [r, File.exist?(p) ? parse(p) : nil] }
  sums = runs.to_h { |r| [r, (File.read("#{base}/#{r}/summary.txt").scan(/^#{comp} status=\S+ secs=\d+/).last rescue nil)] }
  puts "## #{comp}"
  res.each { |r, x| puts "  #{r}: #{x ? x[:totals].join(' | ') : 'missing'}  [#{sums[r]}]" }
  ref = res[runs.first]
  next unless ref
  ref_ids = ref[:fails].map(&:first)
  res.each do |r, x|
    next if x.nil? || r == runs.first
    ids = x[:fails].map(&:first)
    x[:fails].reject { |id, _| ref_ids.include?(id) }.each { |id, m| puts "  only #{r}: #{id} -- #{m}" }
    ref[:fails].reject { |id, _| ids.include?(id) }.each { |id, m| puts "  only #{runs.first} (not #{r}): #{id} -- #{m}" }
    (x[:warns].keys - ref[:warns].keys).each { |w| puts "  new warning #{r} (x#{x[:warns][w]}): #{w[0, 240]}" }
    x[:bugs].each { |b| puts "  BUG #{r}: #{b[0, 200]}" }
  end
end
