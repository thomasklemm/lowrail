# Thread A loads the schema; while it is loading, thread B changes the column and resets. Then both finish.
# No TracePoint: the model's own inheritance_column (called by every load) is slow in thread A.
# Prints the limit of the column as loaded, whether 300 characters are valid, the limits in the errors, and again after validating twice.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: "file:rr?mode=memory&cache=shared", pool: 5); ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
C = ActiveRecord::Base.lease_connection
{ a: 255, b: 510 }.each { |t, l| C.create_table(t, force: true) { |d| d.string :phone, limit: l } }
%i[a b].each { |t| C.schema_cache.columns_hash(t.to_s); C.schema_cache.primary_keys(t.to_s); C.schema_cache.data_source_exists?(t.to_s) }
def run(*tables)
  Object.send(:remove_const, :User) if defined?(User)
  Object.class_eval <<~RUBY
    class User < ActiveRecord::Base
      encrypts :phone
      class << self
        attr_accessor :gate, :go
        def inheritance_column
          if Thread.current[:slow] && !Thread.current[:done]
            Thread.current[:done] = true; gate << 1; go.pop(timeout: 5)
          end
          super
        end
      end
    end
  RUBY
  User.gate, User.go = Queue.new, Queue.new
  *before, during, after = tables
  before.each { User.table_name = _1; User.load_schema }
  User.table_name = during
  loader = Thread.new { Thread.current[:slow] = true; User.load_schema }
  User.gate.pop(timeout: 5)
  resetter = Thread.new { User.table_name = after }
  sleep 0.2
  User.go << 1; [loader, resetter].each(&:join)
  out = 2.times.map { u = User.new(phone: "1" * 300); [u.valid?, u.errors.details[:phone].map { _1[:count] }] }
  { column: User.columns_hash["phone"].limit, results: out, listed: User.validators_on(:phone).map { _1.options[:maximum] } }
end
puts "255, then 510 while loading  (300 fits):     #{run("a", "b")}"
puts "510, then 255 while loading  (300 too long): #{run("b", "a")}"
puts "255, 510, 255 while loading  (300 too long): #{run("a", "b", "a")}"
