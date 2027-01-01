# Can a call site carry SPLAT_MUT together with explicit keywords (KWARG)? That is what makes ZJIT build a keyword Hash before ArrayBehead.
args = ['*x', '*x, 4', '0, *x', '*x, *y', '0, *x, 4, *y', '*x, 4, *y, 5']
kws = ['', 'k: 1', 'k: z', 'k: z()', 'k: 1, j: z()', '**h', 'k: 1, **h', '**h, k: z()', '"a": 1', 'k:']
blks = ['', '&b', '&b()', '&:sym', '&nil']
seen = Hash.new(0); hits = []
[true, false].each do |prism|
  comp = prism ? RubyVM::InstructionSequence.method(:compile_prism) : RubyVM::InstructionSequence.method(:compile_parsey)
  args.product(kws, blks).each do |a, k, b|
    l = [a, k, b].reject(&:empty?).join(', ')
    ["def t(x, y, z, h, k = 1, &b) = f(#{l})", "def t(x, y, z, h, k = 1, &b) = x.f(#{l})", "def t(x, y, z, h, k = 1, &b) = super(#{l})", "def t(x, y, z, h, k = 1, &b) = yield(#{l})"].each do |src|
      next if src.include?('yield') && !b.empty?
      d = comp.call(src).disasm
      d.scan(/<calldata!mid:\w*, argc:\d+,[^>]*>/).each do |c|
        next unless c.include?('ARGS_SPLAT_MUT')
        seen[c[/argc:\d+,.*/].sub(/argc:\d+,/, '').scan(/[A-Z_]{4,}/).sort.join('|')] += 1
        hits << [prism, l, c] if c =~ /\bKWARG\b|kw:\[/
      end
    end
  end
end
seen.each { |k, v| puts "#{v}\t#{k}" }
puts "KWARG with SPLAT_MUT: #{hits.size}"; hits.first(5).each { p _1 }
