# Method taking the complex argument setup, removed by Warning.warn for an unused block
Warning[:strict_unused_block] = true
KIND = ARGV[0] || "rest"
KEEP = []
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
c = Class.new
c.class_eval({ "rest" => "def foo(*a) = [:rest, a]", "post" => "def foo(a, *b, c) = [a, b, c]",
  "kwrest" => "def foo(*a, **k) = [a, k]", "blk" => "def foo(x, y = 1) = [x, y]" }.fetch(KIND))
Class.new(c) if ARGV[1] == "sub"
hit = false
Warning.define_singleton_method(:warn) do |m, **|
  if !hit && m.include?("block")
    hit = true
    c.remove_method(:foo)
    deep(100) { 3.times { GC.start; 50_000.times { |i| KEEP << Object.new << [i, i] } } }
  end
end
def call(o) = o.foo(1, 2) { }
r = call(c.new); p [hit, r]
