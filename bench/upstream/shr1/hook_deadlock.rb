# Usage: hook_deadlock.rb MODELS. Blocks with 1583e95bda, which held the monitor in attribute_names.
# Nothing is slowed down or held: fresh models whose load_schema! hook declares one attribute, first used by 8 threads at once.
require "active_support/all"; require "active_record"
def join_all(threads, limit)
  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + limit
  threads.each_value { |t| t.join([deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC), 0.001].max) }
  threads.values.none?(&:alive?)
end
$stdout.sync = true
ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "hooks_race", max_connections: 20); ActiveRecord::Schema.verbose = false
ActiveRecord::Base.with_connection { |c| c.create_table(:users, force: true) { |t| t.string :name; 20.times { |i| t.string "c#{i}" } } }
ActiveRecord::Base.with_connection { |c| c.create_table(:custom_fields, force: true) { |t| t.string :name } }
class CustomField < ActiveRecord::Base; end
CustomField.create!(name: "nick")
n = Integer(ARGV[0] || 2000)
n.times do |i|
  k = Class.new(ActiveRecord::Base) do
    self.table_name = "users"
    def self.name = "User"
    def self.load_schema! = (super; CustomField.pluck(:name).each { |f| attribute f, :string })
  end
  start = Queue.new
  ts = 8.times.to_h { |j| ["T#{j}", Thread.new { start.pop; k.new.name; ActiveRecord::Base.connection_handler.clear_active_connections!; :ok }] }
  start.close
  unless join_all(ts, 10)
    puts "BLOCKED for 10 s at model #{i + 1} of #{n}"
    ts.values.select(&:alive?).map { |t| t.backtrace.first.sub(/.*activerecord\/lib\//, "") }.tally.each { |line, count| puts "  #{count} at #{line}" }
    exit!(1)
  end
  ts.each_value(&:value)
end
puts "#{n} models, no block"
exit!(0)
