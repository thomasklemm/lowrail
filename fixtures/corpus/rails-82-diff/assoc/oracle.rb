# oracle.rb DIR TREE CONFIG [CONFIG2]: tree cases whose canonical records differ from the lazy strategy in the same
# run (preload, includes, eager_load; the join strategies filter or repeat owners and are left out). With CONFIG2,
# prints the cases that fail only under CONFIG, then those that fail only under CONFIG2.
src = File.read(File.join(__dir__, "cmp2.rb")).split("ORDERED =").first
eval(src)
dir, tree, c1, c2 = ARGV
%w[sqlite pg mysql].each do |ad|
  fails = lambda do |config|
    path = "#{dir}/#{tree}-#{ad}-#{config}.tsv"
    next nil unless File.exist?(path)
    h = load(path)
    h.keys.grep(/\Atree .* (preload|includes|eager_load)\z/).filter_map do |n|
      lazy = n.sub(/ \w+\z/, " lazy")
      next if h[n].start_with?("!") && h[lazy].start_with?("!")
      n if owners_canon(h[n]) != owners_canon(h[lazy])
    end
  end
  f1 = fails.(c1) or next
  if c2
    f2 = fails.(c2)
    puts "== #{ad}: #{c1} #{f1.size}, #{c2} #{f2.size}; only #{c1}: #{(f1 - f2).size}, only #{c2}: #{(f2 - f1).size}"
    (f1 - f2).each { |n| puts "  only #{c1}: #{n}" }
    (f2 - f1).each { |n| puts "  only #{c2}: #{n}" } if ENV["V"]
  else
    puts "== #{ad}: #{f1.size}"
    f1.each { |n| puts "  #{n}" }
  end
end
