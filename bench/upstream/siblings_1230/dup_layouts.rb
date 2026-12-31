# What a copy made with dup holds when the model's columns changed after the original was loaded: by kind of change, original and later use.
require "active_record"
require "yaml"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
DB = ActiveRecord::Base.connection
def try = begin yield.inspect.gsub(/(Item|items)\d+/, '\1'); rescue => e; "#{e.class} #{e.message.lines.first.to_s.strip.gsub(/(Item|items)\d+/, '\1').gsub(/0x\h+/, "0x")[0, 90]}"; end
n = 0
changes = {
  "nothing" => ->(t) {}, "one" => ->(t) { DB.add_column(t, :rank, :integer) }, "typed" => ->(t) { DB.add_column(t, :due, :datetime); DB.add_column(t, :meta, :json); DB.add_column(t, :rank, :integer, default: 7) },
  "removed and added" => ->(t) { DB.remove_column(t, :name); DB.add_column(t, :rank, :integer) }, "rebuilt in another order" => ->(t) { DB.drop_table(t); DB.create_table(t) { |c| c.integer :rank; c.integer :age; c.string :name; c.datetime :at } },
  "removed" => ->(t) { DB.remove_column(t, :age) },
}
originals = {
  "loaded" => ->(k) { k.first }, "read" => ->(k) { k.first.tap(&:attributes) }, "changed" => ->(k) { k.first.tap { |r| r.age = 9 } }, "partial" => ->(k) { k.select(:id, :age).first },
  "aliased" => ->(k) { k.select("*, 5 AS extra").first }, "created" => ->(k) { k.create!(name: "Cy", age: 4) }, "destroyed" => ->(k) { k.first.destroy }, "becomes" => ->(k) { k.first.becomes(Class.new(k) { def self.name = "Item0" }) },
}
uses = {
  "attributes" => ->(d) { d.attributes }, "readers" => ->(d) { %w[name age at rank due meta extra].map { |a| d.respond_to?(a) ? d.public_send(a) : :none } }, "changes" => ->(d) { d.changes },
  "write" => ->(d) { d.rank = "12"; [d.rank, d.rank_was, d.rank_changed?, d.changed] }, "save" => ->(d) { d.rank = 3; d.save!; d.class.find(d.id).attributes }, "save unwritten" => ->(d) { d.save!; d.class.find(d.id).attributes },
  "typed write" => ->(d) { d.due = "2026-01-02 03:04"; d.meta = { a: 1 }; d.save!; d.reload; [d.due, d.meta] }, "dup" => ->(d) { d.dup.attributes }, "dup saved" => ->(d) { d.save!; d.dup.attributes }, "clone" => ->(d) { d.clone.tap { |c| c.rank = 5 }.rank },
  "freeze" => ->(d) { d.freeze; [d.rank, (d.rank = 1)] }, "becomes" => ->(d) { d.becomes(d.class).attributes }, "Marshal" => ->(d) { Marshal.load(Marshal.dump(d)).attributes }, "YAML" => ->(d) { YAML.unsafe_load(YAML.dump(d)).attributes },
  "reload" => ->(d) { d.save!; d.reload.attributes }, "restore" => ->(d) { d.rank = 4; d.restore_attributes; d.rank }, "slice" => ->(d) { d.slice(:age, :rank) }, "has_attribute" => ->(d) { [d.has_attribute?(:rank), d.attribute_names] },
  "original" => ->(d) { d.rank = 1; $original.attributes }, "inspect" => ->(d) { d.full_inspect },
}
[false, true].each do |instantiated| changes.each do |c, change| originals.each do |o, original| uses.each do |u, use|
  n += 1; t = :"items#{n}"
  DB.create_table(t) { |c2| c2.string :name; c2.integer :age; c2.datetime :at }
  k = Object.const_set("Item#{n}", Class.new(ActiveRecord::Base) { self.table_name = t.to_s })
  k.create!(name: "Ann", age: 3, at: Time.utc(2020))
  $original = original.(k); change.(t); k.reset_column_information; k.new if instantiated
  puts "#{c}#{", methods generated" if instantiated} | #{o} | #{u}: #{try { use.($original.dup) }}"
  DB.drop_table(t)
end end end end
