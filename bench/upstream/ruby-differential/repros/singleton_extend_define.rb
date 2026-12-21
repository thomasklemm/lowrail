class Conn
  def start = :real
end
def use(c) = c.start

o = Conn.new
m = Module.new
o.extend(m)
100.times { use(o) }
m.define_method(:start) { :stub }
p use(o)
