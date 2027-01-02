require "rails"; require "active_record"; require "action_view"; require "action_controller"; require "simple_form"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :phone, limit: 255 }; create_table(:big_users) { |t| t.string :phone, limit: 1000 } }
class User < ActiveRecord::Base; encrypts :phone; end
SimpleForm.setup { |c| c.wrappers(:default) { |b| b.use :maxlength; b.use :label_input } }
V = ActionView::Base.with_empty_template_cache.new(ActionView::LookupContext.new([]), {}, nil)
def V.protect_against_forgery? = false
def ml(r) = V.simple_form_for(r, as: :user, url: "/") { |f| f.input :phone }[/maxlength="\d+"/]
puts "simple_form #{Gem.loaded_specs["simple_form"].version}", "parent: #{ml(User.new)}"
class Admin < User; end
class Big < User; self.table_name = "big_users"; end
puts "child: #{ml(Admin.new)}", "child with own table, limit 1000: #{ml(Big.new)}"
ActiveRecord::Base.lease_connection.change_column(:users, :phone, :string, limit: 510); User.reset_column_information
puts "after widening to 510: #{ml(User.new)}"
