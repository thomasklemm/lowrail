# frozen_string_literal: true

require "active_record"
require "json"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.lease_connection.execute("CREATE TABLE items (id INTEGER PRIMARY KEY, a TEXT, b INTEGER)")
ActiveRecord::Base.lease_connection.execute("INSERT INTO items VALUES (3, 'left', 17), (5, 'right', 41)")
class Item < ActiveRecord::Base; end
class Virtual < Item
  attribute :extra, :integer, default: 9
end
class Ignored < Item
  self.ignored_columns = [:a]
end

def snapshot(records)
  records.map do |record|
    [record.attributes, record.attributes_before_type_cast, record.changed?, record.attribute_names,
      %w[id a b extra].map do |name|
        record[name]
      rescue StandardError => e
        [e.class.name, e.message]
      end]
  end
end

def check
  puts JSON.generate(yield)
rescue StandardError => e
  puts JSON.generate([e.class.name, e.message])
end

[Item, Virtual, Ignored].each do |model|
  check { snapshot(model.order(:id).to_a) }
  check { snapshot(model.select(:b, :id, "a AS extra").order(:id).to_a) }
  ["*", "id", "b, id, a", "id, b AS a, a AS b", "id, b AS a, a", "*, b AS extra", "*, 'Item' AS type"].each do |list|
    check { snapshot(model.find_by_sql("SELECT #{list} FROM items ORDER BY id")) }
  end
  (0..4).each do |length|
    ["id", "a", "b", "extra", nil].repeated_permutation(length) do |cols|
      row = [3, "17", "41", 99].take(length).freeze
      result = ActiveRecord::Result.new(cols.freeze, [row].freeze, [ActiveModel::Type::Integer.new] * length).freeze
      check { snapshot(model._load_from_sql(result)) }
    end
  end
end

class Columns < Array
  def ==(*) = raise("unexpected ==")
  def to_ary = raise("unexpected conversion")
end
class Label < String
  def ==(other) = other == "a"
end
module Equality
  private
    def ==(*) = raise("unexpected ==")
end
name = +"alias"
name.singleton_class.prepend(Equality)
other = +"other"
def other.==(value) = value == "a"
def other.method_missing(*) = raise("unexpected dispatch")
def other.respond_to_missing?(*) = true
[Columns.new(%w[id a b]), ["id", Label.new("extra"), "b"], ["id", name, "b"], ["id", other, "b"]].each do |cols|
  check { snapshot(Item._load_from_sql(ActiveRecord::Result.new(cols, [[3, "left", 17]]))) }
end
rows = [[3, "left", 17], [5, "right", 41]]
result = ActiveRecord::Result.new(%w[id a b], rows)
fiber = Fiber.new { snapshot(Item._load_from_sql(result) { |record| Fiber.yield(record.id) }) }
check { fiber.resume }
rows.last[1] = "changed"
check { fiber.resume }
check { fiber.resume }
