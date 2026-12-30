# Groups shrunk cases by shape: names numbered by first use, files dropped to init/step.
ARGV.each do |f|
  cases = File.read(f).split(/^(?=## seed)/).select { _1.start_with?("## seed") }
  g = cases.group_by do |c|
    seen = Hash.new { |h, k| h[k] = "#{k[/[A-Za-z]+/]}#{h.keys.count { |x| x[/[A-Za-z]+/] == k[/[A-Za-z]+/] }}" }
    c.lines.drop(1).grep(/^  (init|step)/).map { |l| l.gsub(/\b(K|M|L|Sub|m)\d\b/) { |n| seen[n] } }.sort_by { _1.start_with?("  init") ? 0 : 1 }.map { _1.gsub(/\b[abcd]\.rb/, "F") }.join
  end
  puts "=== #{f}: #{cases.size} cases, #{g.size} shapes"
  g.sort_by { |k, v| [-v.size, k.size] }.first((ENV["TOP"] || 8).to_i).each { |_, v| puts "x#{v.size} " + v.first.lines.first(ENV["LINES"]&.to_i || 9).join.gsub(/(.{230}).*/, '\1…') }
end
