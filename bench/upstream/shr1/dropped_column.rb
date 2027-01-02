# Four threads use User; the main thread resets, drops a middle column, resets. Nothing is slowed down or held. Then a record is created, found and read.
# stale methods: the reader of the dropped column still exists. wrong: a reader returns something else than attributes.  USE=new|find|names
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "hooks_race", pool: 20); ActiveRecord::Schema.verbose = false
CONN = ActiveRecord::Base.lease_connection; old = wrong = stale = 0; example = nil; trials = Integer(ARGV[0]); errors = Hash.new(0)
T = "slot_users_#{$$}"
USE = { "new" => -> { User.new(a: "x").a }, "find" => -> { User.first.a }, "names" => -> { User.attribute_names; User.new(a: "x").a } }.fetch(ENV["USE"])
trials.times do
  ActiveRecord::Schema.define { create_table(T, force: true) { |t| t.string :a; t.string :b; 20.times { |i| t.string "c#{i}" } } }
  Object.send(:remove_const, :User) if Object.const_defined?(:User)
  Object.class_eval "class User < ActiveRecord::Base; self.table_name = T; end"
  CONN.schema_cache.clear!; User.create!(a: "x"); stop = false
  ts = 4.times.map { Thread.new { until stop; sleep(rand * 0.002); begin; USE.(); rescue => e; errors[e.class] += 1; end; end; ActiveRecord::Base.connection_handler.clear_active_connections! } }
  sleep 0.003
  User.reset_column_information; CONN.transaction { CONN.remove_column(T, :b); CONN.add_index(T, :a) }; User.reset_column_information
  sleep 0.003; stop = true; ts.each(&:join)
  failed = 3.times.map { begin; User.new; nil; rescue ArgumentError => e; e.message; end }
  if failed.all? then ($broken ||= Hash.new(0))[[failed.last, "columns_hash has b: #{User.columns_hash.key?("b")}", "attribute_names has b: #{User.attribute_names.include?("b")}"]] += 1; next end
  ($once ||= []) << failed if failed.any?
  next old += 1 if User.columns_hash.key?("b")
  stale += 1 if User.method_defined?(:b)
  u = User.find(User.create!(a: "A", **20.times.to_h { |i| [:"c#{i}", "C#{i}"] }).id)
  names = u.attributes.keys - ["id"]; got = names.map { |n| u.public_send(n) }
  (wrong += 1; example ||= names.zip(got).first(3)) if got != u.attributes.values_at(*names)
end
CONN.drop_table(T)
puts "#{ENV["USE"].ljust(5)} #{trials} trials: old columns #{old}, stale methods #{stale}, wrong values #{wrong} #{example} in threads #{errors}, User.new raises 3 of 3 times #{$broken}, only sometimes #{$once&.size}"
