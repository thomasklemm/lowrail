# frozen_string_literal: true

# Which unique constraint remove_unique_constraint drops, for each way to identify it. PostgreSQL only.
# Usage: bundle exec ruby probe.rb   (PGHOST, PGUSER and PGPASSWORD as for psql; database ucr1_probe)
require "active_record"
require "pg"

ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "ucr1_probe", min_messages: "error")
ActiveRecord::Migration.verbose = false
C = ActiveRecord::Base.lease_connection

def probe(label, constraints)
  C.drop_table :sections, if_exists: true
  C.create_table(:sections) { |t| t.integer :a; t.integer :b; t.integer :c }
  constraints.each do |columns, options|
    if options[:using_index]
      C.add_index :sections, columns, name: options[:using_index], unique: true
      C.add_unique_constraint :sections, **options
    else
      C.add_unique_constraint :sections, columns, **options
    end
  end
  result = begin
    r = yield
    [true, false].include?(r) ? r : "ok"
  rescue ActiveRecord::StatementInvalid, ArgumentError => e
    "#{e.class}: #{e.message.lines.first.chomp}"
  end
  left = C.unique_constraints("sections").map { |u| u.column.join("+") + (u.name.start_with?("uniq_rails") ? "" : ":#{u.name}") }.sort
  puts "#{label.ljust(54)} left=#{left.join(",").ljust(22)} #{result}"
end

custom = [[:c, { name: "other" }], [:a, { name: "custom" }]]
default = [[:c, { name: "other" }], [:a, {}]]
index = [[:c, { name: "other" }], [:a, { using_index: "idx_a" }]]
pair = [[:c, { name: "other" }], [[:a, :b], { name: "custom" }]]

probe("column, default name", default) { C.remove_unique_constraint :sections, :a }
probe("column, custom name", custom) { C.remove_unique_constraint :sections, :a }
probe("string column, custom name", custom) { C.remove_unique_constraint "sections", "a" }
probe("column, made from an index", index) { C.remove_unique_constraint :sections, :a }
probe("two columns, custom name", pair) { C.remove_unique_constraint :sections, [:a, :b] }
probe("two columns in the other order", pair) { C.remove_unique_constraint :sections, [:b, :a] }
probe("column: keyword, custom name", custom) { C.remove_unique_constraint :sections, column: :a }
probe("column with deferrable, custom name", custom) { C.remove_unique_constraint :sections, :a, deferrable: false }
probe("column without a constraint", custom) { C.remove_unique_constraint :sections, :b }
probe("name", custom) { C.remove_unique_constraint :sections, name: "custom" }
probe("name of another column", custom) { C.remove_unique_constraint :sections, :c, name: "custom" }
probe("unknown name", custom) { C.remove_unique_constraint :sections, name: "nope" }
probe("using_index", index) { C.remove_unique_constraint :sections, using_index: "idx_a" }
probe("unknown using_index", index) { C.remove_unique_constraint :sections, using_index: "nope" }
probe("using_index with a name", [[:c, { name: "other" }], [:a, { using_index: "idx_a", name: "custom" }]]) { C.remove_unique_constraint :sections, using_index: "idx_a", name: "custom" }
probe("nothing", custom) { C.remove_unique_constraint :sections }
probe("two constraints on the column", [[:a, { name: "x" }], [:a, {}]]) { C.remove_unique_constraint :sections, :a }
[false, true].each do |bulk|
  probe("change_table bulk: #{bulk}, column, custom name", custom) { C.change_table(:sections, bulk: bulk) { |t| t.remove_unique_constraint :a } }
  probe("change_table bulk: #{bulk}, using_index", index) { C.change_table(:sections, bulk: bulk) { |t| t.remove_unique_constraint using_index: "idx_a" } }
  probe("change_table bulk: #{bulk}, nothing", custom) { C.change_table(:sections, bulk: bulk) { |t| t.remove_unique_constraint } }
end
{ "column" => [[:b], {}], "column and name" => [[:b], { name: "mine" }] }.each do |label, (args, options)|
  probe("rollback of add_unique_constraint by #{label}", custom) do
    migration = Class.new(ActiveRecord::Migration::Current) { define_method(:change) { add_unique_constraint :sections, *args, **options } }.new
    migration.migrate(:up)
    migration.migrate(:down)
  end
end
probe("exists? by column", custom) { C.unique_constraint_exists?(:sections, column: :a) }
probe("exists? by column and other name", custom) { C.unique_constraint_exists?(:sections, column: :a, name: "other") }
probe("exists? by column: nil", custom) { C.unique_constraint_exists?(:sections, column: nil) }
