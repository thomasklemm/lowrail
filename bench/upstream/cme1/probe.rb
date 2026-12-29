# ruby probe.rb KIND TRIGGER [sub]
# KIND: iseq | iseq_opt | iseq_fwd | tail | cfunc | bmethod_sym | attrset
# TRIGGER: warn (Warning.warn under strict_unused_block) | hash (to_hash for **)
# Removes the called method while its arguments are set up, collects, refills the freed slots.
kind, trigger, sub = ARGV
Warning[:strict_unused_block] = true
KEEP = []
def deep(n, &b) = n.zero? ? b.call : deep(n - 1, &b)
def refill
  GC.start; GC.start
  100_000.times { |i| KEEP << Object.new << [i, i, i] << "x#{i}" << { a: i } }
end

if kind == "tail"
  RubyVM::InstructionSequence.compile_option = { tailcall_optimization: true, trace_instruction: false }
end

owner = kind == "cfunc" ? Comparable : Class.new
src = case kind
when "iseq", "tail" then "def foo(x, a: 1) = [x, a]"
when "iseq_opt" then "def foo(x, y = 2) = [x, y]"
when "iseq_fwd" then "def foo(...) = [:fwd]"
when "attrset" then "attr_writer :foo; alias_method :foo, :foo="
end
owner.class_eval(src) if src
owner.define_method(:foo, &:itself) if kind == "bmethod_sym"
owner.alias_method(:foo, :clamp) if kind == "cfunc"
Class.new(owner) if sub == "sub" && owner.is_a?(Class)
recv = owner.is_a?(Class) ? owner.new : 5

hit = false
zap = -> { hit = true; owner.send(:remove_method, :foo); deep(200) { refill } }
k = Object.new
k.define_singleton_method(:to_hash) { zap.() unless hit; { a: 99 } }

caller_src = if kind == "tail"
  trigger == "warn" ? "def call(o, k) = o.foo(42) { }" : "def call(o, k) = o.foo(42, **k)"
else
  trigger == "warn" ? "def call(o, k) = o.foo(42) { }" : "def call(o, k) = o.foo(42, **k)"
end
caller_src = caller_src.sub("o.foo(42)", "o.foo(**k)") if kind == "bmethod_sym" || kind == "attrset" || kind == "cfunc"
caller_src = caller_src.sub("o.foo(42, **k)", "o.foo(**k)") if kind == "bmethod_sym" || kind == "attrset" || kind == "cfunc"
eval caller_src
RubyVM::InstructionSequence.compile_option = { tailcall_optimization: false } if kind == "tail"

warm = Object.new.tap { |w| w.define_singleton_method(:to_hash) { { a: 1 } } }
3.times { begin; call(recv, warm); rescue ArgumentError, TypeError; end } unless trigger == "warn"
if trigger == "warn"
  begin; recv.foo(1); rescue ArgumentError, TypeError; end
  Warning.define_singleton_method(:warn) { |m, **| zap.() if !hit && m.include?("block") }
end
r = begin
  call(recv, k)
rescue ArgumentError, TypeError, NoMethodError => e
  e.class
end
puts "hit=#{hit} #{r.inspect}"
