# A real Hash, so `Hash ===` holds, whose stored keys and values raise on any use: do reads in C become loud?
require "active_support/all"
class Poison < BasicObject
  def method_missing(*) = ::Kernel.raise("schema not loaded")
  %i[hash eql? == ! != equal? __id__ instance_eval].each { |m| define_method(m) { |*| ::Kernel.raise("schema not loaded") } }
end
def poisoned = {}.compare_by_identity.tap { |h| 2.times { h[Poison.new] = Poison.new } }.then { |h| Class.new(Hash).new.replace(h) }
PLAIN = { "member" => 0, "admin" => 1 }
def show(v) = Hash === v ? "SILENT: a #{v.class} with #{v.size} entries" : "SILENT: #{v}"
{ "{}.merge(h)" => ->(h) { {}.merge(h) }, "{ a: 1 }.merge(h)" => ->(h) { { a: 1 }.merge(h) }, "{}.replace(h)" => ->(h) { {}.replace(h) },
  "{ **h }" => ->(h) { { **h } }, "Hash[h]" => ->(h) { Hash[h] }, "plain == h" => ->(h) { PLAIN == h },
  "plain.eql?(h)" => ->(h) { PLAIN.eql?(h) }, "plain >= h" => ->(h) { PLAIN >= h } }.each do |label, read|
  puts "#{label}: #{begin show(read.(poisoned)) rescue "raises #{$!.message}" end}"
end
