# ir-table.rb IR_TSV: mean Ir per call over the runs, change against each build's base, and the base repeat spread.
base = { "mast-b" => "mast-a", "merged" => "mast-a", "nov-hd" => "nov-ba", "nojith" => "nojitb" }
ir = Hash.new { |h, k| h[k] = [] }
File.readlines(ARGV[0], chomp: true).drop(1).each { |l| k, _, p, b, _, v = l.split("\t"); ir[[k, p, b]] << v.to_f }
mean = ->(k) { ir[k].sum / ir[k].size }
puts "call\tpath_bytes\tbuild\tir_per_call\tbase\tsaved\tchange"
ir.each_key do |k, p, b|
  ref = base.fetch(b, "base-a")
  m, r = mean.([k, p, b]), mean.([k, p, ref])
  puts [k, p, b, m.round, ref, (r - m).round, format("%+.3f%%", (m / r - 1) * 100)].join("\t")
end
puts
ir.keys.map { _1[0, 2] }.uniq.each do |k, p|
  [%w[base-a base-b], %w[mast-a mast-b]].each do |bs|
    all = bs.flat_map { ir[[k, p, _1]] }
    puts format("repeat spread, all %d runs of %s, %s, %s bytes: %.3f%%", all.size, bs.join("+"), k, p, (all.max - all.min) / all.min * 100)
  end
end
