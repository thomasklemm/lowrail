class Conn
  def start = :real
end
def use(c) = c.start
o = Conn.new
100.times { use(o) }
m = Module.new
o.singleton_class.prepend(m)
100.times { use(o) }
m.define_method(:start) { :stub }
got = use(o)
raise "got #{got.inspect}" unless got == :stub
puts "ok"
