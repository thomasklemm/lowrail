# What dup of an unsaved record does with records, subclasses, aliases, cycles and unusual keys inside a hash or array that was read.
# frozen_string_literal: true
require "active_record"
require "active_support/core_ext/hash/indifferent_access"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
DB = ActiveRecord::Base.lease_connection
DB.create_table(:people) { |t| t.string :name }
DB.create_table(:docs) { |t| t.json :meta; t.text :data; t.text :names; t.text :people; t.text :settings }
class Person < ActiveRecord::Base; end
class Names < Array; end
class Registry < Hash; end
class Undupable; def initialize_dup(*) = raise("no dup"); end
Pair = Struct.new(:tags)
class People; def self.dump(v) = v && JSON.dump(v.map(&:id)); def self.load(s) = s ? JSON.parse(s).map { |id| Person.find(id) } : []; end
class Doc < ActiveRecord::Base
  serialize :data, coder: YAML, yaml: { unsafe_load: true }
  serialize :names, coder: YAML, type: Names, yaml: { permitted_classes: [Names] }
  serialize :people, coder: People
  store :settings, coder: JSON
  attribute :extra
end
ANN = Person.create!(name: "Ann")
def show(name)
  out = begin yield.inspect
  rescue StandardError, SystemStackError => e then "#{e.class}: #{e.message[0, 60]}" end
  puts "#{name}: #{out}"
end
def pair(**values) = Doc.new(values).then { |d| values.each_key { |k| d[k] }; [d, d.dup] }
def saved(copy) = (copy.save!; Doc.find(copy.id))
show("json, record added in place") { d = Doc.new(meta: []); d.meta << ANN; saved(d.dup).meta.first["id"] }
show("coder of record ids") { saved(pair(people: [ANN])[1]).people == [ANN] }
show("yaml, record in a hash") { saved(pair(data: { "by" => ANN })[1]).data["by"].then { |r| [r.id, r.persisted?] } }
show("virtual, record in an array") { pair(extra: [ANN])[1].extra.first.equal?(ANN) }
show("virtual, hash keyed by record") { pair(extra: { ANN => 3 })[1].extra[ANN] }
show("virtual, array subclass") { pair(extra: Names["a"])[1].extra.class }
show("virtual, hash subclass") { pair(extra: Registry["a", 1])[1].extra.class }
show("virtual, closed file") { f = File.open(__FILE__).tap(&:close); pair(extra: [f])[1].extra.first.equal?(f) }
show("virtual, object that can't be copied") { pair(extra: [Undupable.new])[1].extra.size }
show("virtual, identity hash") { k = Object.new; pair(extra: {}.compare_by_identity.merge!(k => 1))[1].extra[k] }
show("virtual, default proc") { c = pair(extra: Hash.new { |h, k| h[k] = [] })[1]; c.extra[:a] << 1; c.extra }
show("yaml, typed array subclass") { saved(pair(names: Names["red"])[1]).names.then { |n| [n.class, n] } }
show("yaml, nested array subclass") { saved(pair(data: { "n" => Names["red"] })[1]).data["n"].class }
show("yaml, mixed keys") { saved(pair(data: { 1 => "a", "b" => 2, nil => 3, 2 => 4 })[1]).data.keys }
show("yaml, two keys with one array") { t = ["a"]; c = pair(data: { "x" => t, "y" => t })[1]; c.data["x"] << "b"; [c.data, saved(c).data.then { |v| v["x"].equal?(v["y"]) }] }
show("yaml, two keys with one string") { t = +"a"; c = pair(data: { "x" => t, "y" => t })[1]; c.data["x"] << "b"; c.data }
show("yaml, array in itself") { t = []; t << t; saved(pair(data: { "t" => t })[1]).data["t"].then { |v| v.first.equal?(v) } }
show("json, 90 levels") { v = 90.times.inject("a") { |a, _| [a] }; saved(pair(meta: v)[1]).meta == v }
show("store, class and nested class") { c = pair(settings: { a: [{ b: 1 }] })[1]; [c.settings.class, c.settings[:a].first.class, c.settings[:a].first["b"]] }
show("isolated: yaml hash, copy changes") { d, c = pair(data: { "t" => ["a"] }); c.data["t"] << "b"; d.data }
show("isolated: yaml string, copy changes") { d, c = pair(data: { "t" => +"a" }); c.data["t"] << "b"; d.data }
show("isolated: yaml aliases, copy changes") { t = ["a"]; d, c = pair(data: { "x" => t, "y" => t }); c.data["x"] << "b"; d.data }
show("isolated: store, copy changes") { d, c = pair(settings: { a: [{ b: [1] }] }); c.settings[:a].first[:b] << 2; d.settings }
show("isolated: yaml struct, copy changes") { d, c = pair(data: { "s" => Pair.new(["a"]) }); c.data["s"].tags << "b"; d.data["s"].tags }
show("isolated: virtual array, copy changes") { d, c = pair(extra: [["a"]]); c.extra.first << "b"; d.extra }
OPEN = { "to" => 17 }.freeze
def twice(**values) = Doc.new(values.transform_values { {} }).then { |d| values.each { |k, v| d[k]["x"] = v; d[k]["y"] = v }; d }
show("json, one frozen hash under two keys, copy saved") { c = twice(meta: OPEN).dup; c.meta["x"]["to"] = 12; saved(c).meta }
show("json, one frozen string under two keys, copy saved") { c = twice(meta: "a").dup; c.meta["x"] << "b"; saved(c).meta }
show("json, one array under two keys, copy saved") { c = twice(meta: ["a"]).dup; c.meta["x"] << "b"; saved(c).meta }
