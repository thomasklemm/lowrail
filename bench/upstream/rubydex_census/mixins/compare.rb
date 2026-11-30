# usage: ruby compare.rb BASE_DIR HEAD_DIR  -> per-app counts and every changed reference / ancestor line
base, head = ARGV
tot = Hash.new(0)
Dir[File.join(base, "*.txt")].reject { _1.end_with?(".ancestors.txt") }.sort.each do |bp|
  app = File.basename(bp, ".txt")
  b = File.readlines(bp, chomp: true).map { _1.split(" ", 2) }.group_by(&:first).transform_values { |v| v.map(&:last).sort }
  h = File.readlines(File.join(head, "#{app}.txt"), chomp: true).map { _1.split(" ", 2) }.group_by(&:first).transform_values { |v| v.map(&:last).sort }
  changed = (b.keys | h.keys).select { b[_1] != h[_1] }.sort
  bu = b.values.flatten.count { _1.start_with?("UNRESOLVED") }
  hu = h.values.flatten.count { _1.start_with?("UNRESOLVED") }
  ba = File.readlines(File.join(base, "#{app}.ancestors.txt"), chomp: true)
  ha = File.readlines(File.join(head, "#{app}.ancestors.txt"), chomp: true)
  anc = (ba - ha).size + (ha - ba).size
  tot[:refs] += b.values.flatten.size; tot[:changed] += changed.size; tot[:bu] += bu; tot[:hu] += hu; tot[:anc] += (ha - ba).size
  puts "#{app}: refs=#{b.values.flatten.size}/#{h.values.flatten.size} unresolved=#{bu}->#{hu} changed_refs=#{changed.size} changed_ancestor_lines=#{(ha - ba).size}"
  changed.each { |k| puts "  #{k}: #{b[k]&.join(' | ')}  =>  #{h[k]&.join(' | ')}" }
  (ba - ha).each { puts "  anc- #{_1}" }
  (ha - ba).each { puts "  anc+ #{_1}" }
end
puts "TOTAL: refs=#{tot[:refs]} unresolved=#{tot[:bu]}->#{tot[:hu]} changed_refs=#{tot[:changed]} changed_ancestor_decls=#{tot[:anc]}"
