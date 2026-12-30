Warning[:deprecated] = true
String.attr_writer :foo
Warning.define_singleton_method(:warn) { |*, **| String.remove_method(:foo=); GC.start }
TracePoint.new(:c_return) { |tp| tp.callee_id }.enable { "lit".foo = 1 }
p :ok
