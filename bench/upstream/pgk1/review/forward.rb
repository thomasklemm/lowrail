# frozen_string_literal: true

require "active_record"
require "active_record/connection_adapters/postgresql_adapter"

Adapters = ActiveRecord::ConnectionAdapters
BLOCK = ->(name) { [:yielded, name] }
SITES = %i[skip_verification? select_all insert exec_insert _exec_insert]

def capture(names)
  Module.new do
    names.each do |name|
      define_method(name) do |*args, **kw, &block|
        raise unless block.nil? || block.equal?(BLOCK)
        [name, args, kw.to_a, block&.call(name)]
      end
    end
  end
end

Adapters::AbstractAdapter.prepend(capture(SITES - [:select_all]))
Adapters::DatabaseStatements.prepend(capture([:select_all]))

class Probe < Adapters::PostgreSQLAdapter
  def query_cache_enabled = @locked
  def arel_from_relation(input) = @locked ? input : [:converted, input]
  def query_in_progress? = @busy
  def resolve_currval_for_insert(sql, pk, sequence, returning) = [[:seq, sequence], [:pk, pk]]

  SITES.each do |name|
    define_method(name) { |*args, **kwargs, &block| super(*args, **kwargs, &block) }
  end
end

def check(conn, name, args, kw)
  [nil, BLOCK].each do |block|
    result = begin
      conn.send(name, *args, **kw, &block)
    rescue ArgumentError => e
      [e.class, e.message]
    end
    p [name, args, kw, !!block, result]
  end
end

sql = Arel.sql("SELECT 1")
def sql.locked = true
def sql.to_s = raise("converted")
sql.freeze
binds = Class.new(Array) do
  def each = raise("iterated")
  private def to_ary = raise("coerced")
end.new([:bind]).freeze
columns = [:a, :b].freeze
conn = Probe.allocate
conn.instance_variable_set(:@use_insert_returning, true)
conn.freeze
{ insert: [sql, :name, :pk, 42, :sequence, binds], exec_insert: [sql, :name, binds, false, :sequence],
  _exec_insert: [:intent, :sequence], select_all: [sql, :name, binds], skip_verification?: [] }.each do |name, args|
  keywords = case name
  when :skip_verification? then [{ reconnectable: true, allow_retry: false }, { allow_retry: nil, reconnectable: false }]
  when :select_all then [{ allow_retry: true, async: false, preparable: nil }, { async: true, preparable: false }]
  else [nil, false, [], columns, "id"].map { |v| { returning: v } }
  end
  [*keywords, {}, { extra: true }].each do |kw|
    (0..args.size).each { |n| check(conn, name, args.take(n), kw.freeze) }
    check(conn, name, args + [kw], {})
  end
end

other = Probe.allocate
other.instance_variable_set(:@locked, true)
other.instance_variable_set(:@busy, true)
check(other, :select_all, [sql], {})
check(other, :skip_verification?, [], { allow_retry: true, reconnectable: true })
check(other, :_exec_insert, [:intent], { returning: false })
intent = Object.new
def intent.execute! = Fiber.yield(:executed)
def intent.cast_result = :cast
fiber = Fiber.new { other.send(:_exec_insert, intent.freeze) }
p [fiber.resume, fiber.resume]
