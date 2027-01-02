# Ordinary threads use new models for the first time. Nothing is held, slowed down or made to fail.
# HOOK: none | after (load_schema! calls super, then attribute) | before (attribute, then super) | once (before, only the first time) |
#       validates (super, then validates, as torque-postgresql, validates_by_schema and Rails' encryption do)
# MODELS: sti (User, Admin < User, Customer < User) | single (User only)
#       table_name (computes its table name on first use and sets it)
# DEFINE=1: half of the threads call define_attribute_methods first. QUERY=1: half of them load and read three records instead.
# Usage: DB=postgresql|sqlite3 first_use.rb HOOK MODELS N
require "active_support/all"; require "active_record"; require "tmpdir"
DB = ENV["DB"] || "postgresql"
ActiveRecord::Base.establish_connection(DB == "postgresql" ? { adapter: "postgresql", database: "hooks_race", pool: 20 } : { adapter: "sqlite3", database: "#{Dir.mktmpdir}/h.sqlite3", pool: 20 })
ActiveRecord::Schema.verbose = false; $stdout.sync = true
HOOK, MODELS, N = ARGV[0], ARGV[1], Integer(ARGV[2])
C = ActiveRecord::Base.lease_connection
C.create_table(:hk_users, force: true) { |t| t.string :type; t.string :name; 20.times { |i| t.string "c#{i}" } }
C.execute "insert into hk_users (type, name) values (null, 'a'), ('Admin', 'b'), ('Customer', 'c')" if ENV["QUERY"]
BODY = { "none" => "", "after" => "def self.load_schema! = (super; attribute :nick, :string)", "before" => "def self.load_schema! = (attribute :nick, :string; super)",
  "once" => "def self.load_schema! = (unless @declared then @declared = true; attribute :nick, :string end; super)",
  # as torque-postgresql does for a model in its own PostgreSQL schema
  "table_name" => 'def self.reset_table_name = (self == base_class ? self.table_name = "public.#{super}" : super)',
  "validates" => "def self.load_schema! = (super; validates :name, length: { maximum: 50 })" }.fetch(HOOK)
def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
errors = Hash.new(0)
N.times do |i|
  %i[Admin Customer User].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  Object.class_eval "class User < ActiveRecord::Base; #{HOOK == "table_name" ? "def self.undecorated_table_name(*) = 'hk_users'" : "self.table_name = 'hk_users'"}; #{BODY}; end; class Admin < User; end; class Customer < User; end"
  models = MODELS == "sti" ? [User, Admin, Customer] : [User]
  C.schema_cache.clear!
  start = Queue.new
  threads = 9.times.map do |j|
    Thread.new do
      start.pop
      model = models[j % models.size]
      if ENV["QUERY"] && j.odd?
        model.all.to_a.each(&:name)
      else
        model.define_attribute_methods if ENV["DEFINE"] && j.odd?
        model.new(name: "x").name
      end
    rescue => e
      errors["#{e.class}: #{e.message.lines.first.strip[0, 70]}"] += 1
    ensure
      ActiveRecord::Base.connection_handler.clear_active_connections!
    end
  end
  start.close; limit = now + 6
  threads.each { _1.join([limit - now, 0.001].max) }
  stuck = threads.select(&:alive?)
  next if stuck.empty?
  puts "#{HOOK} #{MODELS}: BLOCKED at model #{i + 1} of #{N}, #{stuck.size} threads #{errors}"
  stuck.map { |t| t.backtrace.grep(/active_record/).first(ENV["FULL"] ? 16 : 1).map { |l| l.sub(/.*\/lib\/active_record\//, "") } }.tally.each { |l, n| puts "  #{n} at #{l.join("\n      ")}" } if ENV["STACK"] || ENV["FULL"]
  exit!(1)
end
puts "#{HOOK} #{MODELS}: #{N} models, no block #{errors}"
exit!(0)
