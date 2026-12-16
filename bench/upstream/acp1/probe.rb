# frozen_string_literal: true

require "arel/collectors/composite"
require "arel/collectors/sql_string"
require "arel/collectors/bind"
require "json"

C = Arel::Collectors
class Chunk < String
  def to_s = raise
  def to_str = raise
end

class Values < Array
  def to_ary = raise
  def to_a = raise
  def map(&block)
    Fiber.yield(:mapping)
    super
  end
end

module Watch
  def retryable=(arg)
    Fiber.yield([:set, arg])
    super
  end
end

results = []
fiber = Fiber.new do
  left = C::SQLString.new.extend(Watch)
  right = C::Bind.new
  def right.method_missing(*) = raise
  def right.respond_to_missing?(*) = raise
  def right.retryable=(v)
    Fiber.yield([:right, v])
    super
  end
  c = C::Composite.new(left, right)
  raise if c.preparable || c.retryable || c.respond_to?(:left)
  raise unless c.retryable.nil? && c.preparable.nil?
  c.retryable = false
  c.preparable = true
  token = Object.new.freeze
  values = Values[1, 2]
  raise unless (c << Chunk.new("select ").freeze).equal?(c)
  c.add_bind(token) { |n| "$#{n}" }
  c.add_binds(values, ->(v) { values << 3 if v == 1; v * 2 }) { |n| "$#{n}" }
  sql, binds = c.value
  raise unless binds.shift.equal?(token) && binds.equal?(right.value) && sql.equal?(left.value)
  Fiber.yield([sql, binds, c.retryable, c.preparable, left.retryable, right.retryable])
  left.value.freeze
  begin
    c << "x"
  rescue FrozenError => e
    Fiber.yield([e.class.name, e.message])
  end
  begin
    c.add_bind(4) { raise ArgumentError, "placeholder" }
  rescue ArgumentError => e
    Fiber.yield([e.class.name, e.message, binds])
  end
  :done
end
results << fiber.resume while fiber.alive?
puts JSON.generate(results)
c = C::Composite.new(:left, :right).freeze
begin
  c.preparable = false
rescue FrozenError => e
  puts JSON.generate([c.instance_variables, e.class.name, e.message.gsub(/0x\h+/, "ADDRESS")])
end
