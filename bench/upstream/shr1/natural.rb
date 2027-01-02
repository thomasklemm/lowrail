# No slowed load: request threads use a model while the main thread changes the column and resets, as at runtime in an app.
# skipped: the last load ran without the hooks. stale: the validations also have an old limit afterwards.
# Usage: DB=postgresql|sqlite3 natural.rb SCENARIO TRIALS
require "active_support/all"; require "active_record"; require "tmpdir"
config = ENV["DB"] == "postgresql" ? { adapter: "postgresql", database: "hooks_race" } : { adapter: "sqlite3", database: "#{Dir.mktmpdir}/race.sqlite3", timeout: 5000 }
ActiveRecord::Base.establish_connection(config.merge(pool: 20)); ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
C = ActiveRecord::Base.lease_connection
ActiveRecord::Schema.define { create_table(:users, force: true) { |t| t.string :type; t.string :phone, limit: 255; 20.times { |i| t.string "c#{i}" } } }
def define_user
  Object.send(:remove_const, :User) if defined?(User)
  Object.class_eval <<~RUBY
    class User < ActiveRecord::Base
      encrypts :phone
      singleton_class.attr_accessor :hook_context
      def self.load_schema! = (super; self.hook_context = current_schema_context if respond_to?(:current_schema_context))
    end
  RUBY
end
LIMITS = [300, 400, 500, 600, 700].cycle
def change = C.change_column(:users, :phone, :string, limit: LIMITS.next)
SCENARIOS = {
  # a loaded model, one change, one reset
  "warm" => -> { User.load_schema; [-> { change; User.reset_column_information }] },
  # two changes of the same model in a row, each with its reset (two migrations)
  "two_changes" => -> { User.load_schema; [-> { 2.times { change; User.reset_column_information } }] },
  # a migration that resets before and after its change
  "reset_twice" => -> { User.load_schema; [-> { User.reset_column_information; change; User.reset_column_information }] },
  # the model is used for the first time while the change runs
  "cold" => -> { [-> { change; User.reset_column_information }] },
  # no column changes; another thread resets too (two requests that rescue an UndefinedColumn)
  "two_resets" => -> { User.load_schema; [-> { User.reset_column_information }, -> { User.reset_column_information }] },
}
name, trials = ARGV[0], Integer(ARGV[1]); skipped = stale = 0; errors = Hash.new(0)
trials.times do
  define_user; stop = false; start = Queue.new
  work = SCENARIOS.fetch(name).call
  users = 4.times.map { Thread.new { start.pop; until stop; sleep(rand * 0.002); begin; User.new(phone: "1").valid?; rescue => e; errors["#{e.class}: #{e.message.lines.first[0, 90]}"] += 1; end; end; ActiveRecord::Base.connection_handler.clear_active_connections! } }
  extra = work.drop(1).map { |w| Thread.new { start.pop; w.call; ActiveRecord::Base.connection_handler.clear_active_connections! } }
  start.close; work.first.call; extra.each(&:join); sleep 0.003; stop = true; users.each(&:join)
  User.new
  skipped += 1 if User.respond_to?(:current_schema_context) && !User.hook_context.equal?(User.current_schema_context)
  stale += 1 if User.validators_on(:phone).last&.options&.[](:maximum) != User.columns_hash["phone"].limit
end
puts "#{name.ljust(12)} #{ENV["DB"].ljust(10)} #{trials} trials: hooks skipped #{skipped}, stale limit #{stale}#{" errors #{errors}" if errors.any?}"
