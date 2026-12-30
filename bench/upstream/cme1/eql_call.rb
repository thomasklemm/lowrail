class Symbol
  alias orig_eq ==
  def ==(other) = orig_eq(other)
  alias orig_eql? eql?
  def eql?(other)
    if $armed
      $armed = false
      $klass.remove_method(:foo)
      GC.start
      Array.new(10_000) { Object.new }
    end
    orig_eql?(other)
  end
end

$klass = Class.new { def foo(a: 1, **rest) = [a, rest.size] }
evil = Object.new
hval = :a.hash
evil.define_singleton_method(:hash) { hval }
h = { evil => 42 }
$armed = true
p $klass.new.foo(**h)
