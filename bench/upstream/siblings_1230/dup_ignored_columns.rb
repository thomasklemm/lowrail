# A model whose ignored_columns change at runtime: what records and copies read, by reader method and by name.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Base.connection.create_table(:users) { |t| t.string :name; t.integer :age; t.string :other }
def t(l) = puts("  #{l}: " + begin yield.inspect; rescue => e; "#{e.class} #{e.message[0, 70]}"; end)
def model; Object.send(:remove_const, :User) if defined?(User); Object.const_set(:User, Class.new(ActiveRecord::Base) { self.table_name = "users"; def self.name = "User" }); end
model; User.create!(name: "Ann", age: 3, other: "o")
model; User.first; User.ignored_columns = [:age]
t("fresh record after ignoring age: other, []") { u = User.first; [u.other, u[:other]] }
t("fresh record: age") { User.first.age }
model; old = User.first; User.ignored_columns = [:age]
t("record loaded before: other") { [old.other, old[:other]] }
model; User.first; User.ignored_columns = [:age, :other]; u = User.select("id, name, 99 AS points").first; User.ignored_columns = []; User.reset_column_information
t("alias record itself: age, []") { [u.age, u[:age]] }
t("alias record dup: age, []") { c = u.dup; a = [c.age, c[:age]]; c.age = 6; a + [c.age, c[:age]] }
model; User.first; User.ignored_columns = [:age]; u = User.first; User.ignored_columns = []; User.reset_column_information
t("narrow record itself: age, other") { [u.age, u.other, u[:other]] }
t("narrow record dup: age, other") { c = u.dup; c.age = 6; [c.age, c[:age], c.other, c[:other]] }
