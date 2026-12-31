# Whether a copy shares nested values with its original: by attribute type, state of the record, way of copying, and which side changes.
# PG=1 runs on PostgreSQL, with jsonb, array and hstore columns.
require "active_record"
require "json"
if ENV["PG"] then ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "activerecord_unittest", host: "/tmp/pgsock", username: "postgres")
else ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:") end
ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
DB = ActiveRecord::Base.lease_connection
Box = Struct.new(:tags)
class BoxCoder; def self.dump(v) = v && JSON.generate(v.tags); def self.load(s) = s && Box.new(JSON.parse(s)); end
class MutableBox < ActiveRecord::Type::Value
  include ActiveModel::Type::Helpers::Mutable
  def serialize(v) = BoxCoder.dump(v)
  def deserialize(v) = v.is_a?(String) ? BoxCoder.load(v) : v
  def changed_in_place?(raw, v) = raw != serialize(v)
end
class PlainHash < ActiveRecord::Type::Value
  def serialize(v) = v && JSON.generate(v)
  def deserialize(v) = v && JSON.parse(v)
  def changed_in_place?(raw, v) = raw != serialize(v)
end
DB.create_table(:docs, force: true) do |t|
  t.string :title; t.json :meta; t.json :dflt, default: { "tags" => ["d"] }; t.text :opts; t.text :list; t.text :settings; t.text :boxed; t.text :box; t.text :plain; t.text :secret; t.json :nested; t.datetime :at
  if ENV["PG"] then t.jsonb :jb; t.string :arr, array: true; t.integer :mat, array: true; t.string :arrd, array: true, default: ["d"]; end
end
class Doc < ActiveRecord::Base
  serialize :opts, coder: YAML; serialize :list, type: Array, coder: JSON; store :settings, accessors: [:color], coder: JSON; serialize :boxed, coder: BoxCoder
  attribute :box, MutableBox.new; attribute :plain, PlainHash.new; attribute :virtual, :json, default: -> { { "tags" => ["v"] } }
  serialize :secret, coder: JSON; encrypts :secret
end
class Sub < Doc; end
h = -> { { "tags" => ["a"] } }
VALUES = { title: -> { +"a" }, meta: h, dflt: nil, opts: h, list: -> { [["a"]] }, settings: h, boxed: -> { Box.new(["a"]) }, box: -> { Box.new(["a"]) }, plain: h, secret: h, nested: -> { [{ "tags" => ["a"] }] }, virtual: nil }
VALUES.update(jb: h, arr: -> { [+"a"] }, mat: -> { [[1]] }, arrd: nil) if ENV["PG"]
def leaf(v) = case v when Hash then leaf(v["tags"]) when Box then v.tags when Array then v.first.is_a?(Array) || v.first.is_a?(Hash) ? leaf(v.first) : (v.first.is_a?(String) ? v.first : v) else v end
def poke(v) = (l = leaf(v)) && l << (l.is_a?(String) ? "!" : (l.first.is_a?(Integer) ? 2 : "!"))
SOURCES = {
  "unsaved" => ->(a) { Doc.new(a) }, "unsaved, changed in place" => ->(a) { Doc.new(a).tap { |d| a.each_key { |k| poke(d[k]) } } }, "unsaved, from default" => ->(a) { Doc.new }, "unsaved, frozen" => ->(a) { Doc.new(a).tap(&:freeze) },
  "saved" => ->(a) { Doc.create!(a) }, "loaded" => ->(a) { Doc.find(Doc.create!(a).id) }, "loaded, changed" => ->(a) { Doc.find(Doc.create!(title: "x").id).tap { |d| d.assign_attributes(a) } }, "destroyed" => ->(a) { Doc.create!(a).destroy },
  "copy of unsaved" => ->(a) { Doc.new(a).dup },
}
COPIES = { "dup" => :dup.to_proc, "clone" => :clone.to_proc, "becomes" => ->(d) { d.becomes(Sub) }, "dup of becomes" => ->(d) { d.becomes(Sub).dup } }
SOURCES.each do |s, source| [true, false].each do |read| COPIES.each do |c, copy| VALUES.each do |name, value|
  %w[copy original].each do |side|
    out = begin
      d = source.(value ? { name => value.() } : {}); d[name] if read
      e = copy.(d); e[name] if side == "original" && read
      before = [d, e].map { |r| JSON.generate(r[name].then { |v| v.is_a?(Box) ? v.tags : v }) } if read
      a, b = side == "copy" ? [e, d] : [d, e]
      other = Marshal.load(Marshal.dump(b[name])) if read
      a[name] ; poke(a[name])
      seen = b[name]
      [a[name] == seen ? "shared" : "apart", "changed #{d.changed.include?(name.to_s)}/#{e.changed.include?(name.to_s)}", "user #{d.public_send(:"#{name}_came_from_user?")}/#{e.public_send(:"#{name}_came_from_user?")}", (before.uniq.size == 1 ? "same" : "DIFF #{before}" if read)].compact.join(", ")
    rescue => x then "#{x.class} #{x.message[0, 60]}" end
    puts "#{s}#{", read" if read} | #{c} | #{name} | #{side} changes: #{out}"
  end
end end end end
