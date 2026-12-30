# Uses a new column on a record that was loaded before the column was added and the column information reset.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :name; t.string :email } }
def try(l) = puts("#{l}: #{begin yield.inspect; rescue => e; "#{e.class} #{e.message.lines.first.strip[0, 110]}"; end}")
before = { "untouched" => ->(u) { }, "read" => ->(u) { u.name }, "changed" => ->(u) { u.name = "Z" }, "saved" => ->(u) { u.update!(name: "Q#{rand}") }, "attributes" => ->(u) { u.attributes } }
after = { "read" => ->(u) { u.role }, "write" => ->(u) { u.role = "admin"; u.role }, "update!" => ->(u) { u.update!(role: "admin"); u.class.find(u.id).role },
  "update_column" => ->(u) { u.update_column(:role, "admin"); u.class.find(u.id).role }, "update_columns" => ->(u) { u.update_columns(role: "admin"); u.class.find(u.id).role }, "[]" => ->(u) { u[:role] }, "[]=" => ->(u) { u[:role] = "x"; u.save!; u.class.find(u.id).role },
  "reload, update!" => ->(u) { u.reload.update!(role: "admin"); u.class.find(u.id).role }, "dup" => ->(u) { u.dup.role }, "dup save" => ->(u) { u.dup.save!; u.class.last.role }, "touch other" => ->(u) { u.update!(name: "n"); u.class.find(u.id).name } }
n = 0
["created", "found"].each do |how| before.each do |b, bop| after.each do |a, aop|
  [:null, :default].each do |kind|
    n += 1
    ActiveRecord::Base.connection.create_table(:"users#{n}") { |t| t.string :name; t.string :email }
    k = Object.const_set("User#{n}", Class.new(ActiveRecord::Base) { self.table_name = "users#{n}" })
    u = k.create!(name: "Ann"); u = k.first if how == "found"
    bop.(u)
    ActiveRecord::Base.connection.add_column(:"users#{n}", :role, :string, **(kind == :default ? { default: "member", null: false } : {})); k.reset_column_information
    try("#{how}, #{b} before | #{kind} | #{a}") { aop.(u) }
  end
end end end
