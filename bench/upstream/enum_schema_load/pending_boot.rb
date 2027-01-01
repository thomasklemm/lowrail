# What the PendingMapping prototype does around a boot: errors, transactions, a hanging server, abstract parents, Ractors.
# usage: BUNDLE_GEMFILE=<rails>/Gemfile bundle exec ruby pending_boot.rb   (needs PostgreSQL with database enum_probe)
require "active_record"
require "socket"
ActiveRecord.enum_array_uses_column_type = ENV["FLAG"] != "false"
ActiveRecord.deprecator.silenced = true
ActiveRecord::Schema.verbose = false
AR = ActiveRecord::Base
PGSQL = { adapter: "postgresql", database: "enum_probe" }
LITE = { adapter: "sqlite3", database: ":memory:" }
def model(table = "pb_users", parent = AR, &body) = Class.new(parent) { self.table_name = table if table; def self.name = "Model"; class_eval(&body) if body }
def attempt = yield.inspect rescue "#{$!.class}: #{$!.message.lines.first.to_s.chomp[0, 90]}"
ROLES = proc { enum :role, [:member, :admin]; validates :role, inclusion: { in: roles.keys } }

puts "== a mapping kept in a constant by an app that booted without the table, read once the table exists"
def choices(list)
  case list
  when Hash then list.keys
  else Array.wrap(list).map(&:to_s)
  end
end
AR.establish_connection(LITE)
k = nil
puts "declare: #{attempt { k = model { enum :role, [:member, :admin]; self::ROLES = roles }; true }}"
AR.connection.create_table(:pb_users) { |t| t.string :role }
if k
  puts "helper with case when Hash: #{attempt { choices(k::ROLES) }}"
  puts "deep_symbolize_keys: #{attempt { { roles: k::ROLES }.deep_symbolize_keys }}"
end

puts "== errors in the class body: name of what is raised, or booted"
{ "wrong password" => PGSQL.merge(host: "127.0.0.1", username: "nobody_x", password: "bad"), "no such database" => PGSQL.merge(database: "nope_x"),
  "server down" => PGSQL.merge(host: "127.0.0.1", port: 1), "unknown adapter" => { adapter: "nope" },
  "bad session variable" => PGSQL.merge(variables: { nope_x: 1 }) }.each do |label, config|
  k = nil
  declared = attempt { AR.establish_connection(config); k = model(&ROLES); :booted }
  puts "#{label}: #{declared}; then a value read: #{k ? attempt { k.roles[:admin] } : "-"}; then a query: #{k ? attempt { k.count } : "-"}"
end
AR.establish_connection(PGSQL)
pool_out = attempt { AR.connection_pool.with_connection { |c| c.execute("SET statement_timeout = 1"); c.execute("SELECT 1"); model(&ROLES); :booted } }
puts "statement timeout during the lookup: #{pool_out}"
AR.connection.execute("RESET statement_timeout") rescue nil

puts "== PostgreSQL, class body inside a transaction that creates the table afterwards"
AR.remove_connection; AR.establish_connection(PGSQL)
AR.connection.drop_table(:pb_users, if_exists: true)
puts attempt { AR.transaction { k = model(&ROLES); AR.connection.create_table(:pb_users) { |t| t.string :role }; [k.roles, k.create!(role: :admin).role] } }
AR.connection.drop_table(:pb_users, if_exists: true)

puts "== a server that accepts and never answers, connect_timeout 2, three models"
server = TCPServer.new("127.0.0.1", 0)
AR.establish_connection(PGSQL.merge(host: "127.0.0.1", port: server.addr[1], connect_timeout: 2))
t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
r = Array.new(3) { attempt { model(&ROLES); :booted } }
puts "#{r.uniq.join(" / ")} after #{(Process.clock_gettime(Process::CLOCK_MONOTONIC) - t).round} s"

puts "== abstract parent, subclass with another column type, Ractor"
AR.establish_connection(LITE)
AR.connection.create_table(:pb_strings) { |t| t.string :role }
AR.connection.create_table(:pb_ints) { |t| t.integer :role }
base = nil
puts "declare: #{attempt { base = model(nil) { self.abstract_class = true }; base.class_eval { self::MAP = (enum :role, [:member, :admin]; roles); validates :role, inclusion: { in: roles.keys } }; true }}"
if base
  a, b = model("pb_strings", base), model("pb_ints", base)
  puts "valid: #{attempt { [a.new(role: :admin).valid?, b.new(role: :admin).valid?, b.new.valid?] }}; roles: #{attempt { [a.roles, b.roles] }}; kept value: #{attempt { base::MAP[:admin] }}"
end
class Late < AR
  self.table_name = "pb_late"
  enum :role, [:member, :admin]
  MAP = (roles rescue nil)
  validates :role, inclusion: { in: MAP || [] }
end
AR.connection.create_table(:pb_late) { |t| t.integer :role }
Ractor.make_shareable(Late::MAP)
puts "kept mapping in another Ractor: #{attempt { Ractor.new { m = Late::MAP; [(m.key?(:admin) rescue $!.class), (m[:admin] rescue "#{$!.class}: #{$!.message[0, 60]}")] }.value }}" if Late::MAP
