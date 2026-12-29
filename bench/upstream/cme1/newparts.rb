# ruby newparts.rb warn|trace: the two parts of the new test that the first design missed
collect = -> { GC.start; Array.new(10_000) { Object.new } }
if ARGV[0] == "warn"
  Warning[:strict_unused_block] = true
  klass = Class.new { def foo(*args) = args }
  Warning.define_singleton_method(:warn) do |*|
    klass.remove_method(:foo)
    collect.()
  end
  p klass.new.foo(1) {}
else
  klass = Struct.new(:foo)
  receiver = klass.new(1)
  trace = TracePoint.new(:c_call) do |tp|
    next unless tp.callee_id == :foo
    tp.disable
    klass.remove_method(:foo)
    collect.()
  end
  p trace.enable { receiver.public_send(:foo) }
end
