# Copies of a record when existing attributes move to another slot: each reader against [] and against a fresh record.
require "active_record"
require "yaml"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
DB = ActiveRecord::Base.connection
def model(**opts, &b); DB.drop_table(:users, if_exists: true); DB.create_table(:users) { |t| t.string :title; t.string :email; t.string :city }; Object.send(:remove_const, :User) if defined?(User); Object.const_set(:User, Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "User" }); User.class_eval(&b) if b; User.create!(title: "t", email: "a@b", city: "Rome"); end
NAMES = %w[title email city memo role]
def show(l, c) = puts("#{l}: " + begin c = c.dup; c.role = "R" if c.has_attribute?(:role); NAMES.filter_map { |n| "#{n}=#{c.public_send(n).inspect}/#{c[n].inspect}" if c.has_attribute?(n) }.join(" "); rescue => e; "#{e.class} #{e.message[0, 70]}"; end)
memo = proc { attribute :memo, :string }
model(&memo); u = User.first; u.memo = "m"; DB.add_column(:users, :role, :string); User.reset_column_information; show("virtual", u)
model(&memo); u = User.first; u.memo = "m"; u = YAML.unsafe_load(YAML.dump(u)); DB.add_column(:users, :role, :string); User.reset_column_information; show("virtual yaml", u)
model; u = User.first; DB.remove_column(:users, :title); DB.add_column(:users, :role, :string); User.reset_column_information; show("removed and added", u); show("dup of dup", (u.dup rescue u))
model; u = User.first; DB.remove_column(:users, :title); User.reset_column_information; show("removed", u)
model; User.first; User.ignored_columns = ["title"]; u = User.select("*").first; User.ignored_columns = []; show("ignored, select *", u)
model; User.ignored_columns = ["title"]; u = User.first; User.ignored_columns = []; show("ignored first", u); show("ignored first, fresh record", User.first)
model; u = User.first; User.reset_column_information; show("nothing", u)
class Sti < ActiveRecord::Base; self.table_name = "stis"; end
DB.create_table(:stis) { |t| t.string :type; t.string :name }; class Sub < Sti; attribute :x, :string; end; class Plain < Sti; end
Sub.create!(name: "a"); Plain.create!(name: "b")
if ActiveRecord::Base.respond_to?(:attributes_builder) && defined?(ActiveModel::IndexedRow)
  l = ->(r) { i = r.instance_variable_get(:@attributes).indexes; i = i.indexes if i.is_a?(ActiveModel::IndexedRow::ExtendedIndexes); i.equal?(r.class.attributes_builder.indexes) }
  puts "same layout object: " + { sti: Sti.all.to_a, created: [Sub.create!(name: "c"), User.create!], partial: User.select(:id).to_a, alias: User.select("*, 1 AS z").to_a, reload: [Sub.first.reload], marshal: [Marshal.load(Marshal.dump(Sub.first))], yaml: [YAML.unsafe_load(YAML.dump(Sub.first))], becomes: [Plain.first.becomes(Sub)], sql: User.find_by_sql("SELECT city, id FROM users") }.map { |k, v| "#{k} #{v.all?(&l)}" }.join(", ")
end
