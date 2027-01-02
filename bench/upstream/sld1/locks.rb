require_relative 'variant'
require 'active_record'
require 'timeout'
ActiveRecord::Base.establish_connection(adapter: 'sqlite3', database: ':memory:')
ActiveRecord::Base.connection_pool.with_connection do |db|
  db.create_table(:users) { |t| t.string :type; t.string :name, default: 'x'; t.string :other }
  db.create_table(:lookups) { |t| t.string :name, default: 'x' }
end
class User < ActiveRecord::Base; end
class Left < User; end
class Right < User; end
class Lookup < ActiveRecord::Base; end
User.schema_cache.add('users')
Lookup.schema_cache.add('lookups')
User.column_names
READY = Queue.new
GO = Queue.new
class CodeType < ActiveRecord::Type::String
  def deserialize(value)
    READY << :left
    GO.pop
    ENV['OTHER'] ? Lookup.column_names : Lookup.new(name: value)
    super
  end
end
class OtherType < ActiveRecord::Type::String
  def deserialize(value)
    Right.column_names
    super
  end
end
Left.attribute :name, CodeType.new
if ENV['OTHER']
  Lookup.attribute :name, OtherType.new
else
  Right.new
  Right.ignored_columns = [:other]
end
first = Thread.new { Left.column_names }
Timeout.timeout(2) { READY.pop }
second = Thread.new { ENV['OTHER'] ? Lookup.column_names : Right.alias_attribute(:nickname,:name) }
Timeout.timeout(2) { Thread.pass until second.stop? }
GO << :continue
if first.join(0.5) && second.join(0.5)
  puts 'both completed'
else
  [first,second].each do |t|
    puts "#{t.status}:"
    puts t.backtrace.grep(/model_schema.rb|attribute_methods.rb|locks.rb/).first(10)
  end
  [first,second].each(&:kill)
  exit 1
end
