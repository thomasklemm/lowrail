# cmp2.rb DIR: canonical comparison of 8.1 and main per adapter, filtered by each tree's A/A run.
#   DIR holds {81,main}-{adapter}-{default,aa}.tsv.
# canon sorts every [...] list (unordered eager_load rows), drops the "?" not-loaded marks and inverse marks, and
# the owner list's own order (duplicates kept). A case counts as different when its canonical results differ and
# neither tree's A/A run shows a canonical difference for it. Order-only differences are listed for strategies whose
# order the scope defines (lazy, preload, includes without joins) when both A/A runs are stable for that case.
# The oracle compares each strategy's canonical tree with the lazy strategy's for the same base and path, in one run.
# Recursive descent over bytes: a list [a,b] comes back with its items sorted; {..} and plain text are kept.
def canon(s)
  s = s.b.delete("?^")
  parse_seq(s, 0, nil).first
end

# Reads until the closing byte (or the end), returning [text, next index]; separators at this level are kept.
def parse_seq(s, i, close)
  out = +"".b
  while i < s.bytesize
    c = s.getbyte(i)
    return [out, i + 1] if close && c == close
    if c == 91 # [
      items, i = parse_list(s, i + 1)
      out << "[" << items.sort.join(",") << "]"
    elsif c == 123 # {
      inner, i = parse_seq(s, i + 1, 125)
      out << "{" << inner << "}"
    else
      j = i
      j += 1 while j < s.bytesize && ![91, 123, close].include?(s.getbyte(j))
      out << s.byteslice(i, j - i); i = j
    end
  end
  [out, i]
end

def parse_list(s, i)
  items = []; cur = +"".b
  while i < s.bytesize
    c = s.getbyte(i)
    if c == 93 then items << cur unless cur.empty?; return [items, i + 1]
    elsif c == 44 then items << cur; cur = +"".b; i += 1
    elsif c == 91 then sub, i = parse_list(s, i + 1); cur << "[" << sub.sort.join(",") << "]"
    elsif c == 123 then inner, i = parse_seq(s, i + 1, 125); cur << "{" << inner << "}"
    else
      j = i
      j += 1 while j < s.bytesize && ![91, 93, 123, 44].include?(s.getbyte(j))
      cur << s.byteslice(i, j - i); i = j
    end
  end
  [items, i]
end

$views = {}
def owners_canon(result)
  $views[result.object_id] ||= begin
    r = result.sub(/\tload=.*\z/, "")
    if r.start_with?("!") then r
    else
      # top-level owners are separated by spaces outside brackets: canonicalize the whole, then split at depth 0
      c = canon(r); parts = []; depth = 0; last = 0
      c.each_byte.with_index do |b, k|
        depth += 1 if b == 91 || b == 123; depth -= 1 if b == 93 || b == 125
        if b == 32 && depth == 0 then parts << c.byteslice(last, k - last); last = k + 1 end
      end
      parts << c.byteslice(last, c.bytesize - last)
      parts.sort.join(" ")
    end
  end
end

def load(path)
  File.foreach(path, binmode: true).to_h { |l| n, r, *_ = l.chomp.split("\t"); [n, r.to_s] }
end

def view(name, r) = name.start_with?("tree ") ? owners_canon(r) : canon(r)

ORDERED = %w[lazy preload includes]
dir = ARGV[0]
%w[sqlite pg mysql].each do |ad|
  f = ->(t, c) { "#{dir}/#{t}-#{ad}-#{c}.tsv" }
  next unless File.exist?(f.("81", "default"))
  a, b = load(f.("81", "default")), load(f.("main", "default"))
  aa = File.exist?(f.("81", "aa")) ? load(f.("81", "aa")) : a
  ba = File.exist?(f.("main", "aa")) ? load(f.("main", "aa")) : b
  content, order, unstable = [], [], []
  a.each_key do |n|
    ca, cb = view(n, a[n]), view(n, b[n])
    stable = view(n, aa[n]) == ca && view(n, ba[n]) == cb
    if ca != cb
      stable ? content << n : unstable << n
    elsif a[n].sub(/\tload=.*/, "") != b[n].sub(/\tload=.*/, "") && n =~ / (#{ORDERED.join('|')})\z/ &&
          aa[n].sub(/\tload=.*/, "") == a[n].sub(/\tload=.*/, "") && ba[n].sub(/\tload=.*/, "") == b[n].sub(/\tload=.*/, "")
      order << n
    end
  end
  oracle = lambda do |h|
    h.keys.grep(/\Atree /).filter_map do |n|
      next if n.end_with?(" lazy")
      lazy = n.sub(/ \w+\z/, " lazy")
      next if n =~ / (includes_joins|preload_joins|includes_left_joins)\z/ # these filter or duplicate owners
      next if h[n].start_with?("!") && h[lazy].start_with?("!")
      n if owners_canon(h[n]) != owners_canon(h[lazy])
    end
  end
  oa, ob = oracle.(a), oracle.(b)
  puts "== #{ad}: canonical content differs (stable) #{content.size}, unstable #{unstable.size}, order-only #{order.size}"
  content.each { |n| puts "  C #{n}" }
  unstable.each { |n| puts "  U #{n}" } if ENV["V"]
  order.each { |n| puts "  O #{n}" }
  puts "   oracle (strategy != lazy): 8.1 #{oa.size}, main #{ob.size}; new on main #{(ob - oa).size}, fixed on main #{(oa - ob).size}"
  (ob - oa).each { |n| puts "  +ORACLE #{n}" }
  (oa - ob).each { |n| puts "  -ORACLE #{n}" } if ENV["V"]
end
