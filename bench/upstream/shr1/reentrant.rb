# A load_schema! hook that changes the model itself, as gems do with attribute or normalizes.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :phone, limit: 255 } }
class User < ActiveRecord::Base
  singleton_class.attr_accessor :calls
  def self.load_schema! = (super; self.calls = calls.to_i + 1; attribute(:extra, :integer))
end
5.times { User.new(phone: "x", extra: "1"); User.columns_hash }
puts "after 5 uses: hook calls #{User.calls}, schema loaded #{User.send(:schema_loaded?)}"
User.reset_column_information; 5.times { User.new(phone: "x") }
puts "after a reset and 5 uses: hook calls #{User.calls}"
