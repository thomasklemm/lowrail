require "objspace"
require "json"

class Base
  protected def secret = :secret
end

class Object
  def call_it(o) = o.secret
end

RECV = Base.new

def addr(o) = JSON.parse(ObjectSpace.dump(o))["address"]

# 1. create the call cache and make it old
Base.new.call_it(RECV)
6.times { GC.start }

# 2. a young caller class becomes caller_klass (second miss replaces)
def make_young
  y = Class.new(Base)
  i = y.new
  i.call_it(RECV)
  i.call_it(RECV)
  a = addr(y)
  y = i = nil
  a
end
$yaddr = Thread.new { make_young }.value
def scrub(n) = n == 0 ? 0 : scrub(n - 1) + 1
scrub(200)

# 3. minor GC frees the young class
GC.start(full_mark: false, immediate_sweep: true)

# 4. reuse its slot with an unrelated class
hit = nil
20000.times do
  z = Class.new
  if addr(z) == $yaddr
    hit = z
    break
  end
end
puts "slot reused: #{!hit.nil?}"
if hit
  begin
    r = hit.new.call_it(RECV)
    puts "unrelated caller got: #{r.inspect}"
  rescue NoMethodError => e
    puts "denied: #{e.message}"
  end
end
