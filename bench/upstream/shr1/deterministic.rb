# The three cases of the tests, without the Rails test helper: another thread changes the model while load_schema! runs.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :title } }
def change(&change)
  klass = Class.new(ActiveRecord::Base) { self.table_name = "users"; singleton_class.attr_accessor :calls }
  thread = nil
  klass.define_singleton_method(:load_schema!) do
    self.calls = calls.to_i + 1
    thread ||= Thread.new { change.(klass) }.tap { |t| Thread.pass until t.stop? }
    super(); attribute_names
  end
  klass.load_schema; thread.join; klass.load_schema; klass
end
hooks = change { _1.reset_column_information }.calls
type = begin; change { |k| k.inheritance_column = "title" }.new(title: "Missing"); "ignored"; rescue ActiveRecord::SubclassNotFound; "used"; end
names = change { |k| k.ignored_columns = ["title"] }.attribute_names
puts "hook calls #{hooks}, new type #{type}, attribute_names #{names}"
