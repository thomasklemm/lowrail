# Old protected call cache remembers a young caller class; the class dies in a minor GC;
# unrelated classes allocated afterwards call the protected method through the same cache.
module Caller
  def call_secret(other) = other.secret
end
class Owner
  include Caller
  protected def secret = :secret
end
RECV = Owner.new
Owner.new.call_secret(RECV)
4.times { GC.start }
def remember(wm) = (k = Class.new(Owner); k.allocate.call_secret(RECV); wm[k] = true; nil)
def remember_twice(wm) = (remember(wm); remember(wm)) # second chance: the second miss records
died = passed = denied = 0
rounds = Integer(ARGV[0] || 300)
rounds.times do
  wm = ObjectSpace::WeakMap.new
  remember_twice(wm)
  GC.start(full_mark: false, immediate_sweep: true)
  died += 1 if wm.keys.empty?
  100.times do
    obj = Class.new { include Caller }.allocate
    begin
      obj.call_secret(RECV)
      passed += 1
    rescue NoMethodError
      denied += 1
    end
  end
end
puts "young caller classes died in minor GC: #{died}/#{rounds}; unrelated callers passed=#{passed} denied=#{denied}"
