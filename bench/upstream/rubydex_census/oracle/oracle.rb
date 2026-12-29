# Compare rubydex's constant targets with CRuby's: load libraries, walk each loaded file with Prism to get every constant
# read's lexical nesting, look the constant up at runtime, and compare objects.
#   ruby oracle.rb RUBYDEX OUT GEMSRC gem-version:require[,require]...
rdx, out, src, *specs = ARGV
$:.unshift File.join(rdx, "lib"); require "rubydex"; require "prism"
roots = specs.map { |s| File.realpath(File.join(src, s[/\A[^:]+/])) }
roots.each { |r| [File.join(r, "lib"), File.join(r, "lib/concurrent-ruby")].each { |d| $:.unshift d if File.directory?(d) } }
specs.each { |s| s.split(":", 2)[1].to_s.split(",").each { |f| begin require f; rescue LoadError, StandardError => e; warn "#{f}: #{e.class} #{e.message[0, 90]}"; end } }
MISS = Object.new
CG, CD, ANC, NAME = %i[const_get const_defined? ancestors name].map { Module.instance_method(_1) }
def own(m, n) = CD.bind_call(m, n, false) ? CG.bind_call(m, n, false) : MISS
def in_mod(m, n, lexical = false)
  ANC.bind_call(m).each { |a| next if !lexical && a.equal?(Object) && !m.equal?(Object); v = own(a, n); return v unless v.equal?(MISS) }
  lexical ? own(Object, n) : MISS
end
def lookup(nest, n)
  nest.each { |m| next if m.equal?(Object); v = own(m, n); return v unless v.equal?(MISS) }
  in_mod(nest.first || Object, n, true)
end
def path(name) = name.split("::").reduce(Object) { |m, n| return MISS if n.start_with?("<") || !m.is_a?(Module); v = own(m, n.to_sym); return MISS if v.equal?(MISS); v }
class V < Prism::Visitor
  attr_reader :found
  def initialize = (super(); @nest = []; @found = {})
  def res(n)
    case n
    when Prism::ConstantReadNode then @nest.include?(MISS) ? MISS : lookup(@nest, n.name)
    when Prism::ConstantPathNode
      return own(Object, n.name) unless n.parent
      return MISS unless n.parent.is_a?(Prism::ConstantReadNode) || n.parent.is_a?(Prism::ConstantPathNode)
      p = res(n.parent); !p.equal?(MISS) && p.is_a?(Module) ? in_mod(p, n.name) : MISS
    else MISS end
  rescue NameError, LoadError, StandardError then MISS
  end
  def decl(n)
    return res(n) if n.is_a?(Prism::ConstantPathNode)
    o = @nest.first || Object; o.equal?(MISS) ? MISS : own(o, n.name)
  rescue NameError, LoadError, StandardError then MISS
  end
  def visit_constant_read_node(n) = (@found[[n.location.start_line, n.location.start_column]] = [res(n), n.slice])
  def visit_constant_path_node(n) = (@found[[n.name_loc.start_line, n.name_loc.start_column]] = [res(n), n.slice]; visit(n.parent))
  def scoped(m, b) = (@nest.unshift(!m.equal?(MISS) && m.is_a?(Module) ? m : MISS); visit(b); @nest.shift)
  def head(c) = c.is_a?(Prism::ConstantPathNode) && visit(c.parent)
  def visit_class_node(n) = (visit(n.superclass); head(n.constant_path); scoped(decl(n.constant_path), n.body))
  def visit_module_node(n) = (head(n.constant_path); scoped(decl(n.constant_path), n.body))
  def visit_singleton_class_node(n)
    visit(n.expression); s = n.expression.is_a?(Prism::SelfNode) ? (@nest.first || MISS) : MISS
    scoped(s.equal?(MISS) ? MISS : s.singleton_class, n.body)
  end
end
files = $LOADED_FEATURES.select { |f| f.end_with?(".rb") && roots.any? { f.start_with?(_1 + "/") } }
walks = {}; loop { fs = $LOADED_FEATURES.select { |f| f.end_with?(".rb") && roots.any? { f.start_with?(_1 + "/") } } - walks.keys; break if fs.empty?; fs.each { |f| v = V.new; Prism.parse_file(f).value.accept(v); walks[f] = v.found } }
g = Rubydex::Graph.new
rbs = Gem.path.flat_map { Dir.glob(File.join(_1, "gems", "rbs-[0-9]*/")) }.max_by { Gem::Version.new(File.basename(_1).delete_prefix("rbs-")) }
g.index_all($LOADED_FEATURES.select { _1.end_with?(".rb") && File.file?(_1) && !_1.start_with?(File.realpath(rdx)) } + [File.join(rbs, "core"), File.join(rbs, "stdlib")]); g.resolve
refs = Hash.new { |h, k| h[k] = {} }
g.constant_references.each { |r| l = r.location.to_display; refs[l.uri.delete_prefix("file://")][[l.start_line, l.start_column - 1]] = r unless r.is_a?(Rubydex::ResolvedConstantReference) ? r.declaration.name.end_with?(">") : r.name.end_with?(">") }
t = Hash.new(0); bad = []
walks.each do |f, found|
  found.each do |(line, col), (truth, slice)|
    r = refs[f][[line, col]] # needs a build where superclass and mixin references start at the name
    k = nil; d = nil
    if truth.equal?(MISS) then t[:no_runtime_answer] += 1; next
    elsif !r then k = :not_indexed
    elsif !r.is_a?(Rubydex::ResolvedConstantReference) then k = :unresolved
    else
      d = r.declaration.name; got = begin path(d) rescue MISS end
      k = got.equal?(MISS) ? :target_not_at_runtime : got.equal?(truth) ? :same : :WRONG
    end
    t[k] += 1; bad << [k, f, line, col, slice, d, truth] unless k == :same
  end
end
nm = ->(o) { o.is_a?(Module) ? (NAME.bind_call(o) || "anonymous") : "#<#{o.class} value>" }
puts "files=#{walks.size} #{t.inspect}"
File.write(out, bad.map { |k, f, l, c, s, d, o| [k, f.sub(/.*\/src\//, "") + ":#{l}:#{c}", s, "rubydex=#{d}", "ruby=#{nm[o]}"].join("\t") }.sort.join("\n") + "\n")
