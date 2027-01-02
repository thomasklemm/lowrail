require_relative 'variant'
require 'active_record'
require 'timeout'
ActiveRecord::Base.establish_connection(adapter: 'sqlite3',database: ':memory:', pool: 1, checkout_timeout: 0.5)
class User < ActiveRecord::Base; end
class Admin < User; end
pool = User.connection_pool
reader = nil
pool.with_connection do |db|
  db.create_table(:users){|t| t.string :type; t.string :name}
  reader = Thread.new do
    Admin.column_names
  rescue => e
    e.class
  end
  Timeout.timeout(2) { Thread.pass until pool.stat[:waiting] == 1 }
  puts "checkout waiters=#{pool.stat[:waiting]}, parent columns=#{User.column_names.inspect}"
end
puts "child result=#{reader.value.inspect}"
