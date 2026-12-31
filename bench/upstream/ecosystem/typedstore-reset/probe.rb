require "active_record"; require "activerecord-typedstore"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:shops) { _1.text :settings } }
class Shop < ActiveRecord::Base
  typed_store(:settings, coder: JSON) { |s| s.boolean :public, default: false; s.string :email }
end
show = -> l { s = Shop.new(public: true, email: "a@b"); puts "#{l}: public?=#{(s.public? rescue $!.class)} email?=#{(s.email? rescue $!.class)} email_change=#{(s.email_change rescue $!.class)}" }
puts ActiveRecord.version
show["first use"]
Shop.reset_column_information
show["after reset_column_information"]
ActiveRecord::Schema.define { add_column :shops, :name, :string }
Shop.reset_column_information
show["after a migration and a reset"]
