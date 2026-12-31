# Public attribute methods on records that lack an attribute their class has: loaded before a column was added and the
# column information reset, read from a cache written before that, or cast with becomes to a class with its own attribute.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
DB = ActiveRecord::Base.connection
def show(v) = v.is_a?(ActiveRecord::Base) ? [v.class.name.sub(/\d+/, ""), v.new_record?, v.attributes.except("id"), v.changes.except("id")].inspect : v.inspect
def try = begin show(yield).gsub(/0x\h+/, "0x").gsub(/(User|users)\d+/, '\1'); rescue => e; "#{e.class} #{e.message.lines.first.to_s.strip.gsub(/(User|users)\d+/, '\1')[0, 110]}"; end
n = 0
make = lambda do |kind|
  n += 1
  DB.create_table(:"users#{n}") { |t| t.string :name; t.integer :age }
  k = Object.const_set("User#{n}", Class.new(ActiveRecord::Base) { self.table_name = "users#{n}" })
  k.create!(name: "Ann", age: 3)
  add = -> { DB.add_column(:"users#{n}", :role, :string, default: (kind == :default ? "member" : nil)); k.reset_column_information }
  [k, add]
end
sources = {
  "in use" => ->(k, add) { u = k.first; add.(); u },
  "in use, read" => ->(k, add) { u = k.first; u.attributes; add.(); u },
  "in use, changed" => ->(k, add) { u = k.first; u.name = "Bob"; add.(); u },
  "in use, created" => ->(k, add) { u = k.create!(name: "Cy", age: 4); add.(); u },
  "in use, new" => ->(k, add) { u = k.new(name: "Di"); add.(); u },
  "in use, destroyed" => ->(k, add) { u = k.first; u.destroy; add.(); u },
  "in use, partial" => ->(k, add) { u = k.select(:id, :name).first; add.(); u },
  "from a cache" => ->(k, add) { s = Marshal.dump(k.first); add.(); k.new; Marshal.load(s) },
  "becomes" => ->(k, add) { u = k.first; c = Class.new(k) { attribute :role, :string, default: "member"; def self.name = "User0" }; u.becomes(c) },
  "partial, current" => ->(k, add) { add.(); k.select(:id, :name).first },
}
ops = {
  "dup" => ->(u) { u.dup }, "dup.role" => ->(u) { u.dup.role }, "dup.role=" => ->(u) { d = u.dup; d.role = "x"; d.role }, "dup.save!" => ->(u) { d = u.dup; d.save!; d.reload },
  "clone" => ->(u) { u.clone }, "attributes" => ->(u) { u.attributes }, "attribute_names" => ->(u) { u.attribute_names }, "has_attribute?" => ->(u) { u.has_attribute?(:role) },
  "role" => ->(u) { u.role }, "role=" => ->(u) { u.role = "x"; u.role }, "role?" => ->(u) { u.role? }, "[]" => ->(u) { u[:role] }, "[]=" => ->(u) { u[:role] = "x" },
  "read_attribute" => ->(u) { u.read_attribute(:role) }, "write_attribute" => ->(u) { u.write_attribute(:role, "x") }, "respond_to?" => ->(u) { u.respond_to?(:role) },
  "attribute_present?" => ->(u) { u.attribute_present?(:role) }, "role_changed?" => ->(u) { u.role_changed? }, "role_was" => ->(u) { u.role_was }, "role_in_database" => ->(u) { u.role_in_database },
  "role_before_type_cast" => ->(u) { u.role_before_type_cast }, "read_attribute_before_type_cast" => ->(u) { u.read_attribute_before_type_cast(:role) }, "attributes_before_type_cast" => ->(u) { u.attributes_before_type_cast },
  "saved_change_to_attribute?" => ->(u) { u.saved_change_to_attribute?(:role) }, "attribute_for_inspect" => ->(u) { u.attribute_for_inspect(:role) }, "inspect" => ->(u) { u.inspect }, "full_inspect" => ->(u) { u.full_inspect },
  "assign_attributes" => ->(u) { u.assign_attributes(role: "x") }, "update" => ->(u) { u.update!(name: "Eve"); u.reload.name }, "update role" => ->(u) { u.update!(role: "x"); u.reload.role },
  "update_columns" => ->(u) { u.update_columns(role: "x") }, "touch" => ->(u) { u.touch }, "increment!" => ->(u) { u.increment!(:age); u.reload.age }, "toggle" => ->(u) { u.toggle(:age).age },
  "reload.role" => ->(u) { u.reload.role }, "as_json" => ->(u) { u.as_json }, "serializable_hash" => ->(u) { u.serializable_hash }, "slice" => ->(u) { u.slice(:name, :role) }, "values_at" => ->(u) { u.values_at(:name, :role) },
  "becomes" => ->(u) { u.becomes(u.class).attributes }, "Marshal" => ->(u) { Marshal.load(Marshal.dump(u)).attributes }, "encode_with" => ->(u) { u.encode_with(c = {}); c.keys }, "==" => ->(u) { u == u.dup },
  "changes" => ->(u) { u.changes }, "restore_attributes" => ->(u) { u.restore_attributes; u.changes }, "destroy" => ->(u) { u.destroy.destroyed? }, "clear_attribute_changes" => ->(u) { u.clear_attribute_changes([:role]) },
}
%i[null default].each do |kind| sources.each do |s, source| ops.each do |o, op|
  k, add = make.(kind)
  record = source.(k, add)
  puts "#{kind} | #{s} | #{o}: #{try { op.(record) }}"
end end end
