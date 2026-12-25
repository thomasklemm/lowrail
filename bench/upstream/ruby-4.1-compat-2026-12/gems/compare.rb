# Compares compat.rb runs across Rubies: install, load, bundle and suite status,
# suite totals, failing test identities and new warning lines, each against r4010.
#   ruby compare.rb [GEM...]        (default: every gem under runs/)
#   ruby compare.rb --tsv > summary.tsv
require "json"
ROOT = File.expand_path(ENV.fetch("COMPAT_ROOT", "~/src/compat"))
LABELS = %w[r4010 preview2 master master-zjit master-yjit r410 r410-zjit r410-yjit]
tsv = ARGV.delete("--tsv")
breaks = ARGV.delete("--breaks")

def norm(line)
  line.sub(/\A[.FESN*]+(?=\S)/, "").gsub(%r{/home/user/src/compat/(?:bundle|runs|work)/[\w-]+/(?:ruby/[^/]+/(?:bundler/)?gems/)?}, "X/")
      .gsub(%r{/home/user/(?:\.local/share/mise/installs/ruby/[^/]+|rubies/\w+)/lib/ruby/(?:gems/)?[^/]+/(?:gems/)?}, "RUBYLIB/")
      .gsub(/0x\h+/, "0xX").gsub(%r{/tmp/[\w.-]+}, "/tmp/X").gsub(/\d+(\.\d+)?\s?(s|ms|seconds)\b/, "N").gsub(/:\d+:in/, ":N:in").gsub(%r{/tmp/X/\S+?:\d+}, "/tmp/X").strip
end

def parse(path)
  return nil unless File.exist?(path)
  lines = File.binread(path).force_encoding("UTF-8").scrub.lines
  sums = Hash.new(0)
  lines.grep(/^\d+ (runs|tests|examples?)\b/).each { |l| l.scan(/(\d+) (\w+)/) { |n, k| sums[k.sub(/s\z/, "")] += n.to_i } }
  totals = [sums.map { |k, n| "#{n} #{k}" }.join(", ")].reject(&:empty?)
  fails = []
  lines.each_with_index do |l, i|
    if l =~ /^\s*(?:\d+\) )?(Failure|Error):\s*$/
      fails << "#{$1}: #{lines[i + 1].to_s.strip.sub(/ \[.*\]:?\z/, '').sub(/:\z/, '')}"
    elsif l =~ /^(Failure|Error): (test[^(]*)\(([^)]+)\)/
      fails << "#{$1}: #{$3}##{$2.strip}"
    elsif l =~ /^rspec (\.\/\S+?)(?::\d+|\[[\d:]+\])? # (.*)/
      fails << "rspec: #{$1} #{$2.strip[0, 120]}"
    end
  end
  { totals: totals, fails: fails.uniq.sort, warns: lines.grep(/warning:/).grep_v(/^\S+\.[ch]:\d+:\d+: warning|include\/ruby-[^\/]+\/ruby\//).map { |l| norm(l) }.uniq,
    bugs: lines.grep(/\[BUG\]|Segmentation fault|core dumped/).map { |l| norm(l) }.uniq, tail: lines.last(3).join }
end

gems = ARGV.empty? ? Dir["#{ROOT}/runs/*/"].map { |d| File.basename(d) }.sort : ARGV
rows = []
gems.each do |gem|
  res = LABELS.to_h do |lab|
    r = "#{ROOT}/runs/#{gem}/#{lab}/result.json"
    [lab, File.exist?(r) ? JSON.parse(File.read(r)).merge("p" => parse("#{ROOT}/runs/#{gem}/#{lab}/suite.log")) : nil]
  end
  base = res["r4010"]
  next unless base
  meta = JSON.parse(File.read("#{ROOT}/meta/#{gem}.json"))
  if tsv
    LABELS.each do |lab|
      r = res[lab] or next
      rows << [gem, meta["version"], meta["tag"] || "-", meta["lockfile"], lab, r["install"], r["load"], r["bundle"],
               r["suite"], r.dig("p", :totals)&.last, ((r.dig("p", :fails) || []) - (base.dig("p", :fails) || [])).size].join("\t")
    end
    next
  end
  if breaks
    differs = res.any? do |lab, r|
      next false if r.nil? || lab == "r4010"
      %w[install load bundle].any? { |k| !r[k].nil? && r[k] != base[k] } || r["suite"] != base["suite"] ||
        ((r.dig("p", :fails) || []) - (base.dig("p", :fails) || [])).any? || r.dig("p", :bugs)&.any?
    end
    next unless differs
  end
  puts "## #{gem} #{meta['version']} (tag #{meta['tag'] || 'none'}, lockfile #{meta['lockfile']})"
  res.each do |lab, r|
    next unless r
    puts format("  %-12s install=%s load=%s bundle=%s suite=%s  %s", lab, r["install"].inspect, r["load"].inspect,
                r["bundle"].inspect, r["suite"].inspect, r.dig("p", :totals)&.last)
  end
  bp = base["p"] || { fails: [], warns: [] }
  res.each do |lab, r|
    next if r.nil? || lab == "r4010" || r["p"].nil?
    (r["p"][:fails] - bp[:fails]).each { |f| puts "  only #{lab}: #{f}" }
    (bp[:fails] - r["p"][:fails]).each { |f| puts "  only r4010 (vs #{lab}): #{f}" }
    (r["p"][:warns] - bp[:warns]).first(8).each { |w| puts "  new warning #{lab}: #{w[0, 220]}" }
    r["p"][:bugs].each { |b| puts "  CRASH #{lab}: #{b[0, 200]}" }
  end
  puts "  in all: #{bp[:fails].size} failures on r4010" unless bp[:fails].empty?
end
puts (["gem\tversion\ttag\tlockfile\tlabel\tinstall\tload\tbundle\tsuite\ttotals\tnew_failures"] + rows) if tsv
