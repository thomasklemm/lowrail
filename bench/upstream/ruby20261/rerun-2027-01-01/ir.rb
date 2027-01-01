# ir.rb OUT: Ir per call from the raw logs, every run listed.
rows = Hash.new { |h, k| h[k] = {} }
Dir["#{ARGV[0]}/raw/*.log"].each do |f|
  m = File.basename(f).match(/\A(.+)-l(\d+)-(\w+)-d(\d+)-n(\d+)-r(\d+)\.log\z/) or next
  ir = File.read(f)[/Collected : (\d+)/, 1] or abort "no total in #{f}"
  rows[[m[3], m[4].to_i, m[2].to_i, m[1], m[6].to_i]][m[5].to_i] = ir.to_i
end
puts "kind\tdepth\tpath_bytes\tbuild\trun\tir_per_call"
rows.sort.each { |k, v| puts (k + [(v.fetch(300) - v.fetch(100)) / 200.0]).join("\t") }
