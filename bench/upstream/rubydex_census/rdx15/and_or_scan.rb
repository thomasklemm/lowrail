require "prism"
W = [Prism::ConstantWriteNode, Prism::ConstantPathWriteNode, Prism::ConstantOrWriteNode, Prism::ConstantPathOrWriteNode, Prism::ConstantAndWriteNode, Prism::ConstantOperatorWriteNode]
ARGV.each do |root|
  files = 0; hits = []
  Dir.glob(File.join(root, "**/*.{rb,rake,gemspec,ru}")).each do |f|
    next unless File.file?(f)
    src = File.binread(f); files += 1
    next unless src.match?(/\b(and|or)\b|&&|\|\|/) && src.match?(/\b[A-Z]\w*\s*(\|\||&&)?=/)
    q = [Prism.parse(src).value]
    while (n = q.pop)
      hits << "#{f.delete_prefix(root)}:#{n.location.start_line}: #{n.slice.lines.first.strip[0, 140]}" if (n.is_a?(Prism::AndNode) || n.is_a?(Prism::OrNode)) && W.include?(n.left.class)
      q.concat(n.compact_child_nodes)
    end
  end
  puts "#{root}: #{files} files, #{hits.size} hits"; puts hits.first(25)
end
