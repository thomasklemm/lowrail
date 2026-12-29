klass = Class.new { attr_accessor :foo }; receiver = klass.new
TracePoint.new(:c_call) {}.enable { receiver.send(:foo=, 1) }
p receiver.foo
