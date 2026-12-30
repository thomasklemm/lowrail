# DatabaseCleaner's transaction strategy while another thread is inside a pool connection, as the pool reaper is when it
# pings one: does the test's own transaction get rolled back? RAILS=path/to/rails ruby database_cleaner_held_connection.rb
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3"; gem "database_cleaner-active_record", "2.2.2" }
require "active_support/all"; require "active_record"; require "database_cleaner/active_record"; require "tmpdir"
Dir.mktmpdir do |dir|
  ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "#{dir}/t.sqlite3", pool: 5)
  ActiveRecord::Schema.verbose = false; ActiveRecord::Schema.define { create_table(:users) }
  class User < ActiveRecord::Base; end
  pool = ActiveRecord::Base.connection_pool; pool.release_connection
  inside, done = Queue.new, Queue.new
  holder = Thread.new { c = pool.checkout; c.lock.synchronize { inside << 1; done.pop }; pool.checkin(c) }
  inside.pop
  strategy = DatabaseCleaner::ActiveRecord::Transaction.new
  strategy.start; User.create!
  begin strategy.clean; result = "ok"; rescue => e; result = "#{e.class}: #{e.message[/A connection must.*?:/]}"; end
  puts "#{ActiveRecord.version}: clean #{result}; transactions left open #{pool.connections.sum(&:open_transactions)}"
  done << 1; holder.join
end
