# frozen_string_literal: true

# RAILS_TREE=dir ruby lease_owner.rb  Who gets which connection: threads, fibers, pinning, unpinning while another
# context holds the connection, release, reaping, forking, under both isolation levels. To diff between checkouts.
require "bundler/inline"
tree = ENV.fetch("RAILS_TREE")
gemfile { source "https://rubygems.org"; %w[activesupport activemodel activerecord].each { gem _1, path: "#{tree}/#{_1}" }; gem "sqlite3" }
require "active_record"
require "tmpdir"
DB = "#{Dir.mktmpdir}/a.sqlite3"
%i[thread fiber].each do |level|
  ActiveSupport::IsolatedExecutionState.isolation_level = level
  say = ->(name, &b) { puts [level, name, (b.call rescue "#{$!.class}: #{$!.message.lines.first.strip}").inspect.gsub(/0x\h+/, "0x")].join("\t") }
  names = Hash.new { |h, c| h[c] = "c#{h.size + 1}" }.compare_by_identity
  names.default_proc = ->(h, c) { h[c] = c.nil? ? "nil" : "c#{h.size + 1}" }
  fresh = lambda do
    ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: DB, pool: 3, checkout_timeout: 0.2)
    names.clear
    ActiveRecord::Base.connection_pool
  end
  run = ->(how, &b) { how == :thread ? Thread.new(&b).value : (how == :fiber ? Fiber.new(&b).resume : b.call) }
  who = ->(pool) { [names[pool.active_connection?], pool.stat.slice(:connections, :busy, :dead, :idle)] }
  %i[same thread fiber].each do |other|
    say.("lease twice #{other}") { pool = fresh.(); [names[pool.lease_connection], run.(other) { [names[pool.lease_connection], who.(pool)] }, who.(pool)] }
    say.("with_connection nested #{other}") { pool = fresh.(); pool.with_connection { |c| [names[c], run.(other) { pool.with_connection { |d| names[d] } }, who.(pool)] } }
    say.("release then other #{other}") { pool = fresh.(); a = names[pool.lease_connection]; pool.release_connection; [a, run.(other) { names[pool.lease_connection] }, who.(pool)] }
    say.("pin #{other}") { pool = fresh.(); pool.pin_connection!(true); r = [names[pool.lease_connection], run.(other) { names[pool.lease_connection] }]; r << pool.unpin_connection!; r << who.(pool) }
    say.("unpin while borrowed #{other}") do
      pool = fresh.(); pool.pin_connection!(true)
      steps = Queue.new; back = Queue.new
      if other == :thread
        t = Thread.new { back << names[pool.lease_connection]; steps.pop; back << [names[pool.lease_connection], who.(pool)]; pool.release_connection }
        r = [back.pop]; pool.unpin_connection!; r << names[pool.lease_connection]; steps << 1; r << back.pop; t.join; r << who.(pool)
      else
        f = Fiber.new { x = names[pool.lease_connection]; Fiber.yield x; [names[pool.lease_connection], who.(pool)] }
        r = [f.resume]; pool.unpin_connection!; r << names[pool.lease_connection]; r << f.resume << who.(pool)
      end
    end
    say.("owner gone, reap #{other}") { pool = fresh.(); run.(other) { names[pool.lease_connection] }; GC.start; pool.reap; [who.(pool), names[pool.lease_connection]] }
    say.("query #{other}") { pool = fresh.(); run.(other) { ActiveRecord::Base.transaction { ActiveRecord::Base.lease_connection.select_value("SELECT 1") } } }
  end
  say.("steal") { pool = fresh.(); c = pool.lease_connection; Thread.new { c.steal! rescue $!.class }.value.then { [_1.class, names[pool.lease_connection], who.(pool)] } }
  say.("remove leased") { pool = fresh.(); c = pool.lease_connection; names[c]; pool.remove(c); [names[pool.lease_connection], who.(pool)] }
  say.("disconnect") { pool = fresh.(); names[pool.lease_connection]; pool.disconnect!; [who.(pool), names[pool.lease_connection]] }
  say.("fork") { pool = fresh.(); pool.lease_connection; r, w = IO.pipe; Process.wait(fork { w << who.(ActiveRecord::Base.connection_pool).inspect; w.close; exit!(0) }); w.close; r.read }
end
