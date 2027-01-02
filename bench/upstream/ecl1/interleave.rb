require 'active_support/all'
require 'active_record'
require 'timeout'
ActiveRecord::Base.establish_connection(adapter: 'sqlite3', database: ':memory:')
ActiveRecord::Encryption.configure(primary_key: 'a' * 32, deterministic_key: 'b' * 32, key_derivation_salt: 'c' * 32)
C = ActiveRecord::Base.lease_connection
C.create_table(:users) { |t| t.string :phone, limit: 255; t.string :nick, limit: 5 }
class User < ActiveRecord::Base; encrypts :phone; end
def check(r)
  [r.valid?, r.errors.details[:phone].map { _1[:count] }]
end
def interleave(model, boundary)
  ready, resume = Queue.new, Queue.new
  thread = Thread.new do
    trace = TracePoint.new(:call) do |tp|
      if (tp.self == model && tp.method_id == boundary) || (boundary == :initialize && tp.defined_class == ActiveModel::Validations::LengthValidator && tp.method_id == :initialize)
        ready << :ok
        resume.pop(timeout: 0.25)
      end
    end
    trace.enable(target_thread: Thread.current) { model.load_schema }
  ensure
    ready << :not_found
  end
  begin
    raise 'missed' unless ready.pop(timeout: 1) == :ok
    Timeout.timeout(1) { yield }
  rescue Exception => e
    [e.class.to_s, e.message, e.backtrace.take(4)]
  ensure
    resume << :continue
    thread.value
  end
end
class Peer < User; validates :nick, length: { maximum: 4 }; end
user = User.new(phone: '1' * 300)
class Admin < User; end
Admin.table_name
Peer.table_name
p early_child: interleave(Peer, :add_length_validation_for_encrypted_columns) { check(Peer.new(phone: '1' * 300)) }
p first_child: interleave(Admin, :add_length_validation_for_encrypted_columns) { check(Admin.new(phone: '1' * 300)) }
p finished_child: check(Admin.new(phone: '1' * 300))
User.reset_column_information
C.schema_cache.columns_hash('users'); C.schema_cache.primary_keys('users')
p during_reload: interleave(User, :initialize) { check(user) }
p finished_reload: check(user)
User.reset_column_information
C.schema_cache.columns_hash('users'); C.schema_cache.primary_keys('users')
p during_reload_new: interleave(User, :initialize) { check(User.new(phone: '1' * 300)) }
p finished_reload_new: check(User.new(phone: '1' * 300))
[User.dup, User.clone].each do |k|
  def k.name = 'Other'
  p duplicate_model: check(k.new(phone: '1' * 300))
rescue Exception => e
  p [e.class.to_s, e.message.lines.first]
end
User.reset_column_information
trace = TracePoint.new(:call) do |tp|
  raise 'failed' if tp.defined_class == ActiveModel::Validations::LengthValidator && tp.method_id == :initialize
end
begin
  trace.enable { User.load_schema }
rescue RuntimeError => e
  raise unless e.message == 'failed'
  p failed_load: check(user)
end
User.load_schema
p retry: check(user)
