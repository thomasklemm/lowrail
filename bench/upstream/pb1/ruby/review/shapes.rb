# frozen_string_literal: true

class CustomHash < Hash
  def each
    super { |k, v| yield k.to_s, v }
  end
end

class ForwardHash < Hash
  def each(&block)
    super(&block)
  end
end

class Source
  include Enumerable

  def initialize(*rows)
    @rows = rows
  end

  def each
    @rows.each { |row| yield(*row) }
  end
end

def m(k, v)
  @seen << [k, v]
end

def record(*key)
  @seen = []
  result = begin
    yield
  rescue StandardError => e
    [e.class, e.message]
  end
  puts [*key, @seen, result].inspect
end

hash = { a: 7, b: [2, 3], c: { x: 4 } }
identity = {}.compare_by_identity
identity[+"a"] = 1
identity[+"a"] = 2
sources = { hash: hash, identity: identity, override: CustomHash[hash], forward: ForwardHash[hash],
            array: Source.new([[:a, 7]]), pair: Source.new([:a, 7]),
            mixed: Source.new([], [:b], [[:a, 7]], [:c, 5], [:d, 6, 7]),
            each: hash.each, struct: Struct.new(:a, :b).new(1, 2).each_pair }

%i[flat_map filter_map count find_all].each do |op|
  sources.each do |kind, obj|
    record(op, kind, :fixed) { obj.send(op) { |k, v| @seen << [k, v] } }
    record(op, kind, :opt) { obj.send(op) { |k, v = 1| @seen << [k, v] } }
    record(op, kind, :rest) { obj.send(op) { |a, b, *c| @seen << [a, b, c] } }
    record(op, kind, :kw) { obj.send(op) { |k, v, x: 1| @seen << [k, v, x] } }
    record(op, kind, :kwrest) { obj.send(op) { |k, v, **kw| @seen << [k, v, kw] } }
    record(op, kind, :required) { obj.send(op) { |k, x:| @seen << [k, x] } }
    record(op, kind, :nested) { obj.send(op) { |k, (a, b)| @seen << [k, a, b] } }
    record(op, kind, :post) { obj.send(op) { |a, *b, c| @seen << [a, b, c] } }
    record(op, kind, :splat) { obj.send(op) { |*a| @seen << a } }
    record(op, kind, :single) { obj.send(op) { |pair| @seen << pair } }
    record(op, kind, :destructure) { obj.send(op) { |(k, v)| @seen << [k, v] } }
    record(op, kind, :symbol) { obj.send(op, &:first) }
    record(op, kind, :method) { obj.send(op, &method(:m).to_proc) }
    record(op, kind, :proc) { obj.send(op, &proc { |k, v| @seen << [k, v] }) }
    record(op, kind, :proc_rest) { obj.send(op, &proc { |k, v, *r| @seen << [k, v, r] }) }
    record(op, kind, :lambda) { obj.send(op, &lambda { |k, v| @seen << [k, v] }) }
    record(op, kind, :lambda_opt) { obj.send(op, &->(k, v = 1) { @seen << [k, v] }) }
    record(op, kind, :break) { obj.send(op) { |k, v| break [k, v] } }
    record(op, kind, :next) { obj.send(op) { |k, v| next false if k == :a; @seen << [k, v] } }
    record(op, kind, :raise) { obj.send(op) { |k, v| raise [k, v].inspect } }
  end
  record(op, :delete) do
    h = hash.dup
    [h.send(op) { |k, v| @seen << [k, v]; h.delete(:b) }, h]
  end
  record(op, :insert) do
    h = hash.dup
    h.send(op) { |k, v| h[:new] = v }
  end
  %i[find detect any? all? map].each do |outer|
    record(op, :chain, outer, :optional) { hash.to_enum(op).send(outer, &->(pair, x = nil) { @seen << [pair, x]; pair == [:a, 7] }) }
    record(op, :chain, outer, :strict) { hash.to_enum(op).send(outer, &->(k, v) { @seen << [k, v]; k == :a }) }
    record(op, :chain, outer, :one) { hash.to_enum(op).send(outer, &->(pair) { @seen << pair }) }
    record(op, :chain, outer, :splat) { hash.to_enum(op).send(outer) { |*a| @seen << a } }
  end
end

record(:find_all, :identity) do
  first = identity.find_all { |k, v| true }
  second = identity.find_all { |k, v| true }
  first.first << :mutated
  [first, second, first[0].equal?(first[1]), first[0].equal?(second[0]), first[0][0].equal?(identity.keys.first)]
end
record(:find_all, :single_array) do
  pair = [:a, 1]
  Source.new([pair]).find_all { |k, v| true }.first.equal?(pair)
end
