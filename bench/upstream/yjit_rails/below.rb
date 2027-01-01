# frozen_string_literal: true

# What runs below one method: inclusive shares of everything beneath the outermost frame matching REGEXP.
#   ruby below.rb DIR APP REGEXP [WINDOW_REGEXP] [LIMIT]      DIR holds profile.sh's output
require "json"
dir, app, regexp, window_regexp, limit = ARGV
regexp = Regexp.new(regexp)
windows = JSON.parse(File.read("#{dir}/#{app}.json"))["windows"].select { _1["name"].match?(Regexp.new(window_regexp || "")) }
ranges = IO.popen(["zstd", "-dcqf", "#{dir}/#{app}.map.zst"], &:readlines).filter_map do |line|
  from, size, name = line.chomp.split(" ", 3)
  [from.hex, from.hex + size.hex, name.delete_prefix("[JIT] ").split(" | ", 2).first] if size != "0"
end.sort_by(&:first)
region = ranges.first[0]..(ranges.last[1] + (1 << 20))
short = ->(name) { name.sub(%r{@.*/(?:bundler/gems/rails-\h+|gems|4\.1\.0)/}, "@") }
frame = Hash.new do |h, text|
  ip = text[/\h+/].hex
  h[text] = if region.cover?(ip)
    from, to, name = ranges[(ranges.bsearch_index { _1[0] > ip - 1 } || ranges.size) - 1]
    ip - 1 < to ? short.(name) : "(outlined)"
  else
    "C " + text[/\A\s*\h+ (.*) \(/, 1].to_s.sub(/\+0x\h+\z/, "")
  end
end
total = matched = 0
below = Hash.new(0)
stack = []
inside = false
finish = lambda do
  next if stack.empty? || !inside
  total += 1
  next unless (i = stack.rindex { _1.match?(regexp) })
  matched += 1
  stack[0..i].uniq.each { below[_1] += 1 }
end
IO.popen(["zstd", "-dcqf", "#{dir}/#{app}.script.zst"]) do |io|
  io.each_line(chomp: true) do |line|
    if line.empty? then finish.call; stack = []; inside = false
    elsif line.start_with?("\t") then stack << frame[line]
    else
      time = line[/(\d+\.\d+):\s*\z/, 1].to_f * 1e9
      inside = windows.any? { time.between?(_1["started"], _1["finished"]) }
    end
  end
end
finish.call
puts format("%s: %d of %d samples, %.2f%%", app, matched, total, 100.0 * matched / total)
below.sort_by { -_2 }.first(Integer(limit || 40)).each { |name, n| puts format("%6.1f%% %s", 100.0 * n / matched, name) }
