# The column gets shorter (510 to 255) between two resets, while other threads use the model; no slowed load.
# A 300 character value is checked afterwards. old columns: accepted, and the model itself still has the old column.
# hooks: accepted although the model has the new column. Usage: DB=postgresql|sqlite3 shortened.rb TRIALS
require "active_support/all"; require "active_record"; require "tmpdir"
config = ENV["DB"] == "postgresql" ? { adapter: "postgresql", database: "hooks_race" } : { adapter: "sqlite3", database: "#{Dir.mktmpdir}/race.sqlite3", timeout: 5000 }
ActiveRecord::Base.establish_connection(config.merge(pool: 20)); ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
C = ActiveRecord::Base.lease_connection
old = hooks = 0; trials = Integer(ARGV[0])
trials.times do
  ActiveRecord::Schema.define { create_table(:users, force: true) { |t| t.string :phone, limit: 510; 20.times { |i| t.string "c#{i}" } } }
  Object.send(:remove_const, :User) if defined?(User)
  Object.class_eval "class User < ActiveRecord::Base; encrypts :phone; end"; C.schema_cache.clear!; User.load_schema
  stop = false
  users = 4.times.map { Thread.new { until stop; sleep(rand * 0.002); User.new(phone: "1").valid?; end; ActiveRecord::Base.connection_handler.clear_active_connections! } }
  sleep 0.003
  User.reset_column_information; C.change_column(:users, :phone, :string, limit: 255); User.reset_column_information
  sleep 0.003; stop = true; users.each(&:join)
  user = User.new(phone: "1" * 300)
  next unless user.valid? && user.valid?
  User.columns_hash["phone"].limit == 255 ? hooks += 1 : old += 1
end
puts "#{ENV["DB"]} #{trials} trials: accepted with old columns #{old}, accepted with the new column #{hooks}"
