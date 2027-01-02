# A `type` column is added and the model reset by another thread at POINT of a load. Then the model is used again.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "file:x#{$$}?mode=memory&cache=shared", pool: 6); ActiveRecord::Schema.verbose = false
CONN = ActiveRecord::Base.lease_connection
def try(point)
  ActiveRecord::Schema.define { create_table(:users, force: true) { |t| t.string :name } }
  %i[Admin User].each { |c| Object.send(:remove_const, c) if Object.const_defined?(c) }
  Object.class_eval "class User < ActiveRecord::Base; end; class Admin < User; end"
  CONN.schema_cache.clear!; reset = nil; calls = 0
  spawn = -> { reset ||= (CONN.add_column(:users, :type, :string); Thread.new { User.reset_column_information }.tap { |t| Thread.pass until t.stop? }) }
  User.define_singleton_method(:load_schema!) { calls += 1; spawn.() if point == :before_hooks; super(); spawn.() if point == :after_hooks; attribute_names }
  # called by the load after it read the columns
  User.define_singleton_method(:_default_attributes) { spawn.() if point == :columns_read && !reset; super() } if point == :columns_read && ActiveRecord.version < Gem::Version.new("8.2.a")
  User.define_singleton_method(:type_for_column) { |c| spawn.() if point == :columns_read && !reset; super(c) } if point == :columns_read && ActiveRecord.version >= Gem::Version.new("8.2.a")
  User.load_schema; reset.join
  column = User.columns_hash.key?("type")
  made = begin User.new(type: "Admin", name: "x").tap(&:save!).class.name; rescue => e; "#{e.class}: #{e.message}"; end
  "columns #{column ? "new" : "OLD"}, new -> #{made}, attribute_names #{User.attribute_names.include?("type") ? "new" : "OLD"}, hook calls #{calls}"
end
%i[columns_read before_hooks after_hooks].each { |p| puts "#{ENV["T"].ljust(8)} #{p.to_s.ljust(13)} #{10.times.map { try(p) }.tally}" }
