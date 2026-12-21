# frozen_string_literal: true

require "active_record"
require "json"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection_pool.with_connection do |db|
  db.create_table(:authors) { |t| t.string :name }
  db.create_table(:posts) do |t|
    t.integer :author_id
    t.string :title
    t.integer :x
    t.integer :y
  end
  db.create_table(:comments) do |t|
    t.integer :post_id
    t.references :target, polymorphic: true
  end
end

Point = Struct.new(:x, :y)
Label = Struct.new(:name)
class Author < ActiveRecord::Base
  has_many :posts
  has_many :comments, through: :posts
end
class Post < ActiveRecord::Base
  belongs_to :author
  has_many :comments
  composed_of :point, mapping: [%w[x x], %w[y y]]
  composed_of :label, mapping: %w[title name]
end
class Comment < ActiveRecord::Base
  belongs_to :post
  belongs_to :target, polymorphic: true
end

def emit(name, error = nil)
  begin
    result = yield
  rescue StandardError => ex
    raise unless error && ex.is_a?(error)
    result = [ex.class.name, ex.message]
  else
    raise "missing #{error}" if error
  end
  puts JSON.generate([name, result])
end

author = Author.create!(name: "Ada")
post = Post.create!(title: "a", author: author, x: 2, y: 7)
comment = Comment.create!(post: post, target: author)
raise unless Author.where(comments: comment).joins(:comments).pluck(:id) == [author.id]
raise unless Comment.where(target: author).pluck(:id) == [comment.id]
raise unless Post.where(point: Point.new(2, 7)).pluck(:id) == [post.id]

inputs = [nil, false, 7, "x", [], [1, 3, nil], 1...5, Arel.sql("17"), Post.select(:id), Set[1, 8]]
inputs.each_with_index do |value, i|
  [{ id: value }, { x: 3, y: value }, { author: { id: value } }, { "authors.id" => value }].each_with_index do |hash, j|
    emit("plain #{i}.#{j}") { Post.where(hash.freeze).to_sql }
  end
end

{
  Post => [{}, { author: {} }, { author: author }, { author: nil }, { author: [author, nil] },
    { author: Author.all }, { comments: comment }, { comments: { post: { author: { name: "Ada" } } } },
    { "authors.name" => "Ada", "authors.id" => 3 }, { [:x] => [[2], [7]] },
    { [:x, :y] => [[2, 7]] }, { [:x, :y] => [[2, 7], [7, 2]] }, { [:x, :y] => [] },
    { [:x, :y] => [[2]] }, { [:x, :y] => [[2, 7, 1]] }, { point: nil }, { point: [] },
    { point: Point.new(2, 7) }, { point: [Point.new(2, 7), Point.new(3, 1)] },
    { label: Label.new("a") }, { label: "a".."d" }, { label: nil },
    { id: 8, title: "z" }.with_indifferent_access.freeze],
  Author => [{ comments: comment }, { comments: [comment, nil], name: "Ada" }, { comments: nil },
    { comments: Comment.where(id: 5) }, { posts: { [:x, :y] => [[2, 7]] } }],
  Comment => [{ target: nil }, { target: post }, { target: [author, post, nil] }, { target: Author.all }]
}.each do |model, cases|
  cases.each_with_index { |hash, i| emit("#{model} #{i}") { model.where(hash.freeze).to_sql } }
end

[1, [1, 2], [[1, 2], 9]].each do |bad|
  emit("tuple #{bad}", ArgumentError) { Post.where([:x, :y] => bad).to_sql }
end

builder = Post.predicate_builder
emit("empty") do
  a = builder.expand_from_hash({}.freeze)
  b = builder.expand_from_hash({})
  raise if a.equal?(b) || !a.first.equal?(ActiveRecord::PredicateBuilder::NO_MATCH)
  a.clear
  b.map(&:to_s)
end
emit("lookup") do
  seen = []
  nodes = builder.expand_from_hash("alias" => { name: "Ada" }) { |key| seen << key; Author }
  [seen, nodes.map(&:to_sql)]
end

Marker = Struct.new(:calls, :result) do
  def self.call(attr, value)
    value.calls << attr.name
    value.result
  end
end
class Builder < ActiveRecord::PredicateBuilder
  protected
    def register_handlers
      super
      register_handler(Marker, Marker)
    end
end
class Nested < Array
  def each = raise
  def to_a = raise
  def to_ary = raise
  def map = raise
end
class Column < String
  def gsub!(*) = raise
end
class Observed < Hash
  def each
    super do |k, v|
      returned = yield(k, v)
      raise "iterator got accumulator" unless returned.nil?
    end
  end
  def to_hash = raise
  def merge(*) = raise
end
class Missing
  def initialize(&convert) = @convert = convert
  def respond_to_missing?(name, *) = name == :to_ary || super
  def method_missing(name, *) = name == :to_ary ? @convert.call : super
end

[:nested, :empty, :public, :private, :extended, :prepended, :missing, :nil, :invalid, :raises, :mutate, :fiber].each do |kind|
  error = { invalid: TypeError, raises: ArgumentError }[kind]
  emit(kind, error) do
    calls = []
    first = Marker.new(calls)
    last = Marker.new(calls, :last)
    hash = Observed[Column.new("x").freeze, first, "y", last]
    hash.freeze unless kind == :mutate
    inner = [:inner].freeze
    array = Nested[:a, inner].freeze
    convert = proc do
      calls << :to_ary
      case kind
      when :nil then nil
      when :invalid then 3
      when :raises then raise ArgumentError, "from conversion"
      when :mutate then hash.delete("y"); array
      when :fiber then Fiber.yield(:paused); array
      else array
      end
    end
    obj = case kind
    when :nested then array
    when :empty then [].freeze
    when :missing then Missing.new(&convert)
    when :extended then Object.new.extend(Module.new { define_method(:to_ary, &convert) })
    when :prepended then Class.new { prepend Module.new { define_method(:to_ary, &convert) } }.new
    else
      Object.new.tap do |o|
        o.define_singleton_method(:to_ary, &convert)
        o.singleton_class.send(:private, :to_ary) if kind == :private
        o.define_singleton_method(:to_a) { raise "to_a" }
      end
    end.freeze
    first.result = obj
    pb = Builder.new(ActiveRecord::TableMetadata.new(Post, Post.arel_table))
    fiber = Fiber.new { pb.expand_from_hash(hash) }
    result = fiber.resume
    if fiber.alive?
      calls << result
      result = fiber.resume
    end
    raise unless result.instance_of?(Array) && !result.equal?(obj) && !result.equal?(array)
    raise unless result[1].equal?(inner) || [:empty, :nil].include?(kind)
    result << :mutable
    [calls, result.map { |v| v.equal?(obj) ? :original : v }]
  end
end
