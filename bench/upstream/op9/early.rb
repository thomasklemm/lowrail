# Attribute methods defined in a class body, before the schema loads (OP9). RAILS=path/to/rails ruby early.rb
# Prints values only, so that the output of 8-1-stable, main and the fix can be diffed.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord.deprecator.silenced = true
$queries = 0
ActiveSupport::Notifications.subscribe("sql.active_record") { $queries += 1 }
def tables(late: false)
  ActiveRecord::Schema.define do
    create_table(:posts, force: true) { |t| t.string :title; t.integer :score; t.string :type }
    create_table(:notes, force: true) { |t| t.integer :score; t.string :type; t.string :title }
    create_table(:late, force: true) { |t| t.integer :score; t.string :title } if late
  end
end
tables
def check(label)
  puts "#{label}: #{yield.inspect}"
rescue => e
  puts "#{label}: #{e.class}: #{e.message.gsub(/#<Class:\h+>|0x\h+/, "model")[0, 90]}"
end
def model(name, parent = ActiveRecord::Base, table: nil, &body)
  Class.new(parent) do
    define_singleton_method(:name) { name }
    self.table_name = table if table
    class_eval(&body) if body
  end
end
def use(r)
  r.title = "a"; r.score = "3"; r.save!; r.title = "b"
  found = r.class.find(r.id)
  found.score = "4"
  [r.title, r.title_was, r.title_change, r.title?, r.score, r.score_before_type_cast, r.title_in_database, found.title, found.score_change]
end
EARLY = proc { define_attribute_method :title; define_attribute_method :score }

check("table created later") { k = model("L", table: "late") { attribute :title, :string; define_attribute_method :title }; tables(late: true); use(k.new) }
check("unknown name, no table") { k = model("M", table: "missing") { define_attribute_method :nick }; k.method_defined?(:nick) }
check("unknown name, explicit key, read") { model("P", table: "posts") { self.primary_key = "id"; define_attribute_method :nick }.new.nick }
check("unknown name, explicit key, write") { model("P", table: "posts") { self.primary_key = "id"; define_attribute_method :nick }.new.nick = 1 }
check("unknown name, inferred key") { model("P", table: "posts") { define_attribute_method :nick }; :defined }
check("unknown name, schema loaded") { k = model("P", table: "posts"); k.columns; k.define_attribute_method(:nick); :defined }
["id", nil].each do |key|
  check("primary key #{key.inspect}, queries in the class body") { ActiveRecord::Base.connection_pool.schema_cache.clear!; n = $queries; model("P", table: "posts") { self.primary_key = key; class_eval(&EARLY) }; $queries - n }
end
check("used") { use(model("P", table: "posts", &EARLY).new) }
check("used, explicit key") { use(model("P", table: "posts") { self.primary_key = "id"; class_eval(&EARLY) }.new) }
check("attribute declared after") { k = model("P", table: "posts") { self.primary_key = "id"; class_eval(&EARLY); attribute :extra, :integer, default: 7 }; [use(k.new), k.new.extra] }
check("attribute declared after use") { k = model("P", table: "posts", &EARLY); r = k.new(title: "x"); k.attribute :extra, :integer, default: 7; [r.title, use(k.new), k.new.extra] }
check("type declared after") { k = model("P", table: "posts") { self.primary_key = "id"; define_attribute_method :score; attribute :score, :string }; k.new(score: 5).score }
check("override with super") { k = model("P", table: "posts") { self.primary_key = "id"; define_attribute_method :title; def title = "<#{super}>"; def title=(v); super(v.to_s.upcase); end }; use(k.new) }
check("alias") { k = model("P", table: "posts") { self.primary_key = "id"; define_attribute_method :title; alias_attribute :name2, :title }; r = k.new(name2: "z"); [r.title, r.name2, r.name2_changed?] }
check("single table inheritance") do
  parent = model("Parent", table: "posts") { self.primary_key = "id"; class_eval(&EARLY) }
  child = model("Child", parent) { attribute :extra, :string, default: "e"; define_attribute_method :extra }
  Object.const_set(:Child, child); Object.const_set(:Parent, parent)
  [use(parent.new), use(child.new), child.new.extra, parent.find(child.last.id).title]
end
check("abstract parent, different positions") do
  abstract = model("A") { self.abstract_class = true; class_eval(&EARLY) }
  a, b = model("P", abstract, table: "posts"), model("N", abstract, table: "notes")
  [use(a.new), use(b.new), use(a.new)]
end
check("parent with a table, subclass with another") do
  a = model("P", table: "posts") { self.primary_key = "id"; self.inheritance_column = nil; class_eval(&EARLY) }
  b = model("N", a, table: "notes")
  [use(a.new), use(b.new), use(a.new)]
end
check("column moved by reset_column_information") do
  k = model("P", table: "posts") { self.primary_key = "id"; class_eval(&EARLY) }
  first = use(k.new)
  ActiveRecord::Schema.define { create_table(:posts, force: true) { |t| t.integer :score; t.string :type; t.string :title } }
  k.reset_column_information
  [first, use(k.new)]
end
check("partial select") { k = model("P", table: "posts") { self.primary_key = "id"; class_eval(&EARLY) }; k.create!(title: "s", score: 1); r = k.select(:title).last; [r.title, (r.score rescue $!.class)] }
if ENV["SLOTS"]
  slots = ->(k) { m = k.send(:generated_attribute_methods); m.instance_methods(false).partition { m.instance_method(_1).original_name.match?(/_slot_\d|_read_attribute_\d/) }.map(&:size) }
  plain = model("P", table: "posts"); plain.new
  early = model("P", table: "posts") { self.primary_key = "id"; define_attribute_method :title }; early.new
  puts "by slot / by name: ordinary model #{slots[plain]}, one attribute defined early #{slots[early]}"
end
