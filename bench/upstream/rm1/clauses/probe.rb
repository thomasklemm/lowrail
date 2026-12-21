# frozen_string_literal: true

require "active_record"
require "json"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection_pool.with_connection do |db|
  db.create_table(:posts) { |t| t.integer :author_id; t.boolean :published }
  db.create_table(:authors)
end
class Post < ActiveRecord::Base
  belongs_to :author
end
class Author < ActiveRecord::Base
  has_many :posts
end
module Observe
  def readonly!(value = true)
    $events << [:readonly, limit_value, value]
    super
  end
end
module Extra
  def select_values = [:id]
  def from_clause = Post.from("posts p").from_clause
  def where_clause = Post.where(id: 5).where_clause
  def having_clause = Post.having("count(*) > 0").having_clause
end
class Cols < Array
  def to_a
    $events << :to_a
    super
  end
end
class Options < Hash
  def each(...)
    $events << :each
    super
  end
end
class Predicate < String
  def eql?(other)
    $events << :compare
    super
  end
end

def snapshot(r)
  return unless r.is_a?(ActiveRecord::Relation)
  [r.values.keys, r.null_relation?, r.readonly_value, r.strict_loading_value,
   r.distinct_value, r.skip_query_cache_value, r.extensions.map(&:name), (r.to_sql unless r.frozen?)]
rescue StandardError => e
  [e.class.name, e.message]
end

def probe(name, lhs, rhs, op)
  $events = []
  left = lhs.call
  right = rhs.call(left)
  result = left.public_send(op, right)
  outcome = [result.equal?(left), snapshot(result)]
rescue StandardError => e
  outcome = [e.class.name, e.message]
ensure
  puts JSON.generate([name, op, outcome, snapshot(left), snapshot(right), $events]).gsub(/0x[0-9a-f]+/i, "ADDR")
end

scopes = {
  all: -> { Post.all }, none: -> { Post.none }, null: -> { Post.none.only(:order) },
  missing: -> { Post.none.except(:where) }, where: -> { Post.where(id: 2) },
  duplicate: -> { Post.where(id: 1).where(id: 1) }, having: -> { Post.having("id > 0").having("id > 0") },
  both: -> { Post.where(published: true).group(:id).having("COUNT(*) > 0") },
  from: -> { Post.from("posts p") }, alias_from: -> { Post.from(Post.where(id: 3), :posts) },
  reverse: -> { Post.readonly(false).limit(3) }, ordered: -> { Post.limit(3).readonly(false) },
  flags: -> { Post.strict_loading(false).distinct(false).skip_query_cache(false).readonly(false) },
  positive: -> { Post.readonly.distinct.strict_loading.skip_query_cache },
  unset: -> { Post.unscope(where: :id).unscope(:order) },
  extension: -> { Post.extending(Observe) }, extended: -> { Post.extending(Observe).readonly.limit(7) },
  stripped: -> { Post.extending(Extra).only(:order) },
  selected: -> { Post.select(*Cols[:id].freeze).includes(:author).preload(:author).order(:id) },
  join: -> { Post.joins(:author).left_joins(:author).lock.create_with(author_id: 9) },
  foreign: -> { Author.where(id: 3).select(:id) }, proxy: -> { Author.new(id: 8).posts },
  sql: -> { Post.where(Arel.sql("id > 1")).having(Arel.sql("COUNT(*) < 9")) },
  subclass: -> { Post.where(Predicate.new("id > 3").freeze).where(Predicate.new("id > 3").freeze) },
  frozen: -> { Post.where(id: 8).tap { |r| r.define_singleton_method(:inspect) { "frozen scope" } }.freeze },
  loaded: -> { Post.where(id: 9).load },
  compiled: -> { Post.limit(3).tap(&:to_sql) },
  mutation: -> {
    flag = Object.new
    scope = Post.readonly(flag)
    flag.define_singleton_method(:blank?) { scope.distinct!; false }
    scope
  },
  conversion: -> {
    flag = Object.new
    flag.define_singleton_method(:to_a) { $events << :convert; [false] }
    flag.singleton_class.send(:private, :to_a)
    Post.readonly(flag)
  },
  dynamic: -> {
    flag = Object.new
    flag.define_singleton_method(:respond_to_missing?) { |name, *| name == :to_a }
    flag.define_singleton_method(:method_missing) { |name, *| name == :to_a ? ($events << :dynamic; [false]) : super(name) }
    Post.readonly(flag)
  }
}
others = scopes.transform_values { |build| ->(_) { build.call } }.merge(
  self: ->(r) { r }, hash: ->(_) { Options[limit: 2, readonly: false, where: { id: 8 }].freeze },
  proc: ->(_) { -> { where(id: 10) } }, invalid: ->(_) { nil },
  singleton: ->(_) { Post.all.tap { |r| r.define_singleton_method(:select_values) { [:id] } } },
  prepend: ->(_) { Post.all.tap { |r| r.singleton_class.prepend(Extra) } },
  fiber: ->(_) {
    obj = Object.new
    r = Post.readonly(obj)
    obj.define_singleton_method(:blank?) { Fiber.yield; false }
    $change = -> { r.strict_loading!(false) }
    r
  }
)
scopes.each do |a, lhs|
  others.each do |b, rhs|
    [:merge, :merge!].each do |op|
      f = Fiber.new { probe([a, b], lhs, rhs, op) }
      f.resume
      while f.alive?
        begin
          $change.call
        rescue RuntimeError => e
          $events << [e.class.name, e.message]
        end
        f.resume
      end
    end
  end
end
