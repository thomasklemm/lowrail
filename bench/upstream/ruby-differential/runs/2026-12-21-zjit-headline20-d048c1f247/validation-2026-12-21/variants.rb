class Conn
  def start = :real
end
def use(c) = c.start
results = {}
# A: singleton class with an empty prepended module exists before the call site warms up
o = Conn.new; m = Module.new; o.singleton_class.prepend(m)
200.times { use(o) }
m.define_method(:start) { :stub }
results[:prepend_before_warmup] = use(o)
# B: extend with an empty module, method defined later
def use_b(c) = c.start
o = Conn.new; m = Module.new; o.extend(m)
200.times { use_b(o) }
m.define_method(:start) { :stub }
results[:extend_then_define] = use_b(o)
# C: method defined directly on the singleton class later
def use_c(c) = c.start
o = Conn.new; o.singleton_class
200.times { use_c(o) }
o.define_singleton_method(:start) { :stub }
results[:define_singleton_method] = use_c(o)
# D: module with the method already defined, prepended later
def use_d(c) = c.start
o = Conn.new; o.singleton_class
200.times { use_d(o) }
o.singleton_class.prepend(Module.new { def start = :stub })
results[:prepend_full_module] = use_d(o)
# E: method defined in a module the singleton class's module includes (nested)
def use_e(c) = c.start
o = Conn.new; inner = Module.new; outer = Module.new; outer.include(inner); o.extend(outer)
200.times { use_e(o) }
inner.define_method(:start) { :stub }
results[:nested_module_define] = use_e(o)
bad = results.reject { _2 == :stub }
puts bad.empty? ? "ok" : "wrong: #{bad.keys.join(', ')}"
