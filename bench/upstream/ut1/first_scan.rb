# Astra's probe: the first scan casts a pending datetime before the callbacks; 6f105615ad casts it inside them and stores another time.
require 'active_record'
ActiveRecord::Base.establish_connection(adapter: 'sqlite3', database: ':memory:')
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:tasks) { |t| t.json :data; t.datetime :starts_at; t.string :name; t.datetime :updated_at; t.integer :lock_version, default: 0 }
end
Time.zone = 'UTC'
class Task < ActiveRecord::Base
  self.time_zone_aware_attributes = true
  around_update { |_, block| Time.use_zone('America/New_York', &block) }
  attr_accessor :action
  before_update { action&.call(self) }
end
id = Task.create!(name: 'a').id
t = Task.find(id)
t.update!(starts_at: '2020-06-01 12:00', updated_at: Time.utc(2000))
p [:around, t.reload.starts_at.utc, Time.zone.name, t.lock_version]
class Reports
  def report(error, **); $events << error.class; end
end
ActiveSupport.error_reporter.subscribe(Reports.new)
Task.connection.execute("UPDATE tasks SET data = '{'")
t = Task.find(id)
$events = []
t.data = { 'k' => 1 }
$events.clear
t.update!(name: 'b')
p [:reports, $events]
class Strict < ActiveRecord::Type::String
  def cast(value)
    raise ArgumentError, 'bad input' if value == 'bad'
    super
  end
end
class StrictTask < Task
  attribute :name, Strict.new
end
t = StrictTask.find(id)
t.action = ->(r) { r.name = 'fixed' }
begin
  t.update!(name: 'bad', updated_at: Time.utc(2002))
  p [:strict, t.reload.name]
rescue ArgumentError => ex
  p [:strict, ex.message]
end
Task.where(id: id).update_all(name: 'reset', lock_version: 0)
[false, true].product([false, true], [:enable, :disable, :clear, :restore, :touch_false]).each do |partial, enabled, action|
  Task.partial_updates = partial
  Task.record_timestamps = enabled
  t = Task.select(:id, :name, :lock_version, :updated_at).find(id)
  calls = []
  %i[will_save_change_to_attribute? has_changes_to_save? should_record_timestamps?].each do |meth|
    t.define_singleton_method(meth) { |*args, **opts| calls << meth if args.empty? || args.first == 'updated_at'; super(*args, **opts) }
  end
  t.name = action.to_s
  t.action = lambda do |r|
    case action
    when :enable then r.record_timestamps = true
    when :disable then Task.record_timestamps = false
    when :clear then r.clear_attribute_changes(['updated_at'])
    when :restore then r.restore_attributes(['updated_at'])
    end
  end
  t.save!(touch: action != :touch_false)
  p [partial, enabled, action, t.saved_changes.keys, t.reload.lock_version]
  $stderr.puts [partial, enabled, action, calls].inspect
end
