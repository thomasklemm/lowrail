# Ordinary threads, nothing held: a parent and two subclasses are used for the first time at once.
# CASE none | hook (every model's load_schema! declares attributes read from a table) | fail (an enum without its column)
# POOL=n THREADS=n PG=database. Reports blocks and errors.
require_relative "common"
ActiveRecord::Base.establish_connection(adapter: "postgresql", database: ENV.fetch("PG"), max_connections: Integer(ENV["POOL"] || 20), checkout_timeout: Float(ENV["TIMEOUT"] || 1))
T = "u#{$$}"
ActiveRecord::Base.with_connection { |c| c.create_table(T) { |t| t.string :type; t.string :name; t.integer :age; 20.times { |i| t.string "c#{i}" } }; c.create_table("f#{$$}") { |t| t.string :name } }
at_exit { }
class Field < ActiveRecord::Base; self.table_name = "f#{$$}"; end
Field.create!(name: "nick"); Field.create!(name: "nack")
kind, n = ARGV[0], Integer(ARGV[1]); errors = Hash.new(0); slow = 0.0; blocked = nil
n.times do |i|
  %i[Admin Customer User].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  body = { "none" => "", "fail" => "enum :status, [:a, :b]", "hook" => "def self.load_schema! = (super; Field.order(:id).pluck(:name).each { |f| attribute f, :string })" }.fetch(kind)
  Object.class_eval "class User < ActiveRecord::Base; self.table_name = T; #{body}; end; class Admin < User; end; class Customer < User; end"
  ActiveRecord::Base.schema_cache.clear!
  start = Queue.new
  ts = Integer(ENV["THREADS"] || 9).times.map do |j|
    Thread.new do
      start.pop
      model = [User, Admin, Customer][j % 3]
      if ENV["HOLD"] && j.odd? # a request that already has a connection; the others need one only for the load
        ActiveRecord::Base.with_connection { |c| c.execute("select pg_sleep(0.005)"); model.new.name }
      elsif ENV["DEFINE"] && j.odd?
        model.define_attribute_methods
      else
        model.new.name
      end
    rescue => e then errors[e.class.name] += 1
    end
  end
  t0 = now; start.close; d = now + 8
  ts.each { _1.join([d - now, 0.001].max) }; slow = [slow, now - t0].max
  ($total ||= []) << now - t0
  next if ts.none?(&:alive?)
  blocked = i + 1
  ts.select(&:alive?).map { |t| t.backtrace.grep(/active_record/).first(1).map { |l| l.sub(/.*active_record\//, "") } }.tally.each { |l, c| puts "   #{c} at #{l[0]}" } if ENV["STACK"]
  break
end
puts "#{NAME.ljust(5)} #{kind} pool=#{ENV["POOL"] || 20} threads=#{ENV["THREADS"] || 9}: #{blocked ? "BLOCKED at model #{blocked} of #{n}" : "#{n} models, no block"}; mean #{($total.sum / $total.size).round(2)} s, slowest #{slow.round(2)} s; errors #{errors}"
exit!(blocked ? 1 : 0)
