collect = -> { GC.start; Array.new(10_000) { Object.new } }
klass = Class.new { attr_reader :foo }
receiver = klass.new
trace = TracePoint.new(:c_call) do |tp|
  next unless tp.callee_id == :foo
  tp.disable
  klass.remove_method(:foo)
  collect.()
end
p trace.enable { receiver.foo }
