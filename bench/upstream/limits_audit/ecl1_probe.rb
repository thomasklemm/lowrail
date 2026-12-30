require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :type; t.string :phone, limit: 255 } }
class User < ActiveRecord::Base; encrypts :phone; end
class Admin < User; end
[Admin, User].each { |k| r = k.new(phone: "1" * 300); r.valid?; p k, r.errors.full_messages }
