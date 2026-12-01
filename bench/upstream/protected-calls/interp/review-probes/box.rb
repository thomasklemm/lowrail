# Ruby::Box: String includes M only inside box b. A String caller in the main box must be denied.
b = Ruby::Box.new
recv = b.eval(<<~RUBY)
  module M; protected def secret = :secret; end
  class Owner; include M; end
  class String; include M; def peek_b(o) = o.secret; end
  RECV = Owner.new
  2.times { "x".peek_b(RECV) }
  RECV
RUBY
class String; def peek(o) = o.secret; end
p(String.ancestors.size, b.eval("String.ancestors.size"))
3.times do
  r = begin; "y".peek(recv); rescue NoMethodError => e; [:denied, e.message[/protected method '[^']+'/]]; end
  p main: r
  p box: b.eval("'z'.peek_b(RECV)")
end
