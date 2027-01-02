require_relative 'variant'
require 'active_record'
ActiveRecord::Base.establish_connection(adapter: 'sqlite3', database: ':memory:')
ActiveRecord::Base.connection_pool.with_connection { |db| db.create_table(:users) { |t| t.string :type } }
class User < ActiveRecord::Base
  def self.load_schema!
    super
    if self == User
      Admin.column_names
      raise 'failed'
    end
  end
end
class Admin < User; end
[User,Admin].each do |model|
  puts "#{model.name} #{model.column_names.inspect}"
rescue RuntimeError => e
  puts "#{model.name} #{e.message}"
end
