# A type column is added between two resets, while other threads use the model; no slowed load.
# wrong class: User.new(type: "Admin") is not an Admin although the model has the type column. names: attribute_names lacks the column.
# QUERY=1: the other threads also query the subclass. ONE_RESET=1: no reset before the change. Usage: DB=postgresql|sqlite3 sti.rb TRIALS
require "active_support/all"; require "active_record"; require "tmpdir"
config = ENV["DB"] == "postgresql" ? { adapter: "postgresql", database: "hooks_race" } : { adapter: "sqlite3", database: "#{Dir.mktmpdir}/race.sqlite3", timeout: 5000 }
ActiveRecord::Base.establish_connection(config.merge(pool: 20)); ActiveRecord::Schema.verbose = false
C = ActiveRecord::Base.lease_connection
old = wrong = names = saved = all = 0; trials = Integer(ARGV[0])
trials.times do
  ActiveRecord::Schema.define { create_table(:users, force: true) { |t| t.string :name; 20.times { |i| t.string "c#{i}" } } }
  %i[Admin User].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  Object.class_eval "class User < ActiveRecord::Base; end; class Admin < User; validates :name, presence: true; end"
  C.schema_cache.clear!; User.new
  stop = false
  users = 4.times.map { Thread.new { until stop; sleep(rand * 0.002); User.new(name: "x"); User.attribute_names; (Admin.all.to_a if ENV["QUERY"]); end; ActiveRecord::Base.connection_handler.clear_active_connections! } }
  sleep 0.003
  User.reset_column_information unless ENV["ONE_RESET"]; C.transaction { C.add_column(:users, :type, :string); C.add_index(:users, :type) }; User.reset_column_information
  sleep 0.003; stop = true; users.each(&:join)
  User.new
  next old += 1 unless User.columns_hash.key?("type")
  user = User.new(type: "Admin")
  all += 1 unless Admin.all.to_sql.include?("WHERE")
  names += 1 unless User.attribute_names.include?("type")
  next if user.is_a?(Admin)
  wrong += 1
  saved += 1 if user.save && User.find(user.id).invalid?
end
puts "#{ENV["DB"]} #{trials} trials: old columns #{old}, wrong class #{wrong}, saved without Admin's validation #{saved}, attribute_names without type #{names}, Admin.all without a condition #{all}"
