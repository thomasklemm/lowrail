# Another thread loads the schema right after define_attribute_method saw it unloaded (found in review of 8cbc2c8f66, where a
# valid name then raised ArgumentError). RAILS=path/to/rails ruby race.rb. Main loads the schema first, so it never pauses.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "file:race?mode=memory&cache=shared")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:topics) { |t| t.string :title; t.string :extra } }
Class.new(ActiveRecord::Base) { self.table_name = "topics" }.columns
pauses = (1..60).map do |nth|
  klass = Class.new(ActiveRecord::Base) { self.table_name = "topics"; self.primary_key = "id" }
  seen = 0
  trace = TracePoint.new(:return) do |tp|
    next unless tp.method_id == :schema_loaded? && tp.self.equal?(klass) && !tp.return_value && (seen += 1) == nth
    Thread.new { klass.column_names }.value
  end
  trace.enable(target_thread: Thread.current) { klass.define_attribute_method(:title) }
  record = klass.new(title: "a")
  raise "wrong value" unless record.title == "a" && record.title_changed?
  seen >= nth
end
puts "#{ActiveRecord.gem_version}: ok, #{pauses.count(true)} pauses"
