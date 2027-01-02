# The PR's example with one line moved: the value is assigned before the migration.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
def example(limit, length)
  ActiveRecord::Schema.define { create_table(:users, force: true) { |t| t.string :phone, limit: 255 } }
  Object.send(:remove_const, :User) if defined?(User); Object.class_eval "class User < ActiveRecord::Base; encrypts :phone; end"
  User.reset_column_information
  user = User.create!(phone: "1")
  user.phone = "1" * length
  ActiveRecord::Base.lease_connection.change_column :users, :phone, :string, limit: limit
  User.reset_column_information
  yield user
end
def try = (yield; "saved") rescue $!.message
p "255 to 510, save! twice": example(510, 300) { |u| [try { u.save! }, try { u.save! }] }
p "255 to 510, valid? twice": example(510, 300) { |u| [u.valid?, u.valid?] }
p "255 to 50, valid? twice": example(50, 200) { |u| [u.valid?, u.valid?] }
p "255 to 50, save!": example(50, 200) { |u| try { u.save! } }
