# RAILS_DIR=checkout ruby ecl1_matrix.rb; each case runs on new classes and new tables.
%w[activesupport activemodel activerecord].each { $:.unshift "#{ENV["RAILS_DIR"]}/#{_1}/lib" } if ENV["RAILS_DIR"]
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(ENV["DATABASE_URL"] || { adapter: "sqlite3", database: ":memory:" })
ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32, support_unencrypted_data: true)
C = ActiveRecord::Base.lease_connection
def tables
  C.create_table(:users, force: true) { |t| t.string :type; t.string :phone, limit: 255; t.string :nick, limit: 20; t.string :original_nick, limit: 20 }
  C.create_table(:big_users, force: true) { |t| t.string :phone, limit: 1000 }
  C.create_table(:small_users, force: true) { |t| t.string :phone, limit: 100 }
  C.create_table(:free_users, force: true) { |t| t.text :phone }
  C.schema_cache.clear!
end
def classes
  %i[User Admin Root].each { Object.send(:remove_const, _1) if Object.const_defined?(_1, false) }
  Object.class_eval "class User < ActiveRecord::Base; encrypts :phone; end; class Admin < User; end; class Root < Admin; end"
end
# accepted length boundary as messages for given lengths, and what validators_on lists
def show(k, *lengths)
  lengths.map { |n| r = k.new(phone: "1" * n); r.valid?; [n, r.errors.details[:phone].map { _1[:count] }] }.to_h.merge(on: k.validators_on(:phone).map { [_1.kind, _1.options] })
end
def t(name)
  tables; classes
  puts "#{name}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message[0, 140]}"; end}"
ensure
  ActiveSupport::DescendantsTracker.clear([User, Admin, Root]) rescue nil
end
ORDERS = { "parent first" => -> { User.new; Admin.new }, "child first" => -> { Admin.new; User.new } }
ORDERS.each do |o, load|
  t("STI, #{o}") { load.(); [show(User, 255, 256), show(Admin, 255, 256), show(Root, 255, 256)] }
  { big_users: 1000, small_users: 100, free_users: nil }.each do |table, _|
    t("child table #{table}, #{o}") { Admin.table_name = table; load.(); [show(User, 100, 255, 300), show(Admin, 100, 101, 300, 1001)] }
  end
  t("clear parent, #{o}") { load.(); User.clear_validators!; [show(User, 256), show(Admin, 256)] }
  t("clear child, #{o}") { load.(); Admin.clear_validators!; [show(User, 256), show(Admin, 256)] }
  t("clear parent then reload, #{o}") { load.(); User.clear_validators!; User.reset_column_information; load.(); [show(User, 256), show(Admin, 256)] }
  t("clear parent then reload twice, #{o}") { load.(); User.clear_validators!; 2.times { User.reset_column_information; load.() }; [show(User, 256), show(Admin, 256)] }
  t("reload, #{o}") { load.(); 2.times { User.reset_column_information; load.() }; [show(User, 255, 256), show(Admin, 255, 256)] }
  t("reload child only, #{o}") { load.(); 2.times { Admin.reset_column_information; load.() }; [show(User, 255, 256), show(Admin, 255, 256)] }
  t("widened, #{o}") { load.(); C.change_column(:users, :phone, :string, limit: 510); User.reset_column_information; load.(); [show(User, 300, 511), show(Admin, 300, 511)] }
  t("to text, #{o}") { load.(); C.change_column(:users, :phone, :text, limit: nil); User.reset_column_information; load.(); [show(User, 300), show(Admin, 300)] }
  t("narrowed, #{o}") { load.(); C.change_column(:users, :phone, :string, limit: 50); User.reset_column_information; load.(); [show(User, 51, 300), show(Admin, 51, 300)] }
  t("old child instance after widening, #{o}") { load.(); a = Admin.new(phone: "1" * 300); u = User.new(phone: "1" * 300); C.change_column(:users, :phone, :string, limit: 510); User.reset_column_information; User.new; [a, u].map { |r| r.valid?; r.errors.details[:phone] } }
  t("encrypted again in child, #{o}") { Admin.encrypts :phone; load.(); [show(User, 256), show(Admin, 256)] }
  t("parent encrypts later, #{o}") { load.(); User.encrypts :nick; load.(); [User, Admin].map { |k| r = k.new(nick: "1" * 21, phone: "1" * 256); r.valid?; [r.errors.details, k.validators.size] } }
  t("attribute declared later, #{o}") { load.(); User.attribute :extra, :string; load.(); [show(User, 256), show(Admin, 256)] }
  t("own length validation, #{o}") { User.validates :phone, length: { maximum: 255 }; load.(); [show(User, 256), show(Admin, 256)] }
  t("own length after load, #{o}") { load.(); User.validates :phone, length: { maximum: 10 }; User.reset_column_information; load.(); [show(User, 11, 256), show(Admin, 11, 256)] }
  t("subclass made after load, #{o}") { load.(); k = Class.new(Admin) { def self.name = "K" }; [show(k, 256), k.validators_on(:phone).size] }
  t("config off, #{o}") { begin; ActiveRecord::Encryption.config.validate_column_size = false; load.(); show(Admin, 256); ensure; ActiveRecord::Encryption.config.validate_column_size = true; end }
  t("becomes, #{o}") { load.(); r = User.new(phone: "1" * 256).becomes(Admin); r.valid?; s = Admin.new(phone: "1" * 256).becomes(User); s.valid?; [r, s].map { _1.errors.details[:phone] } }
end
t("found child, only parent loaded") { C.execute("insert into users (type, phone) values ('Admin', '#{"1" * 200}')"); User.new; r = User.first; r.phone = "1" * 256; r.valid?; [r.class.name, r.errors.details[:phone]] }
t("becomes, child not loaded") { r = User.new(phone: "1" * 256).becomes(Admin); r.valid?; r.errors.details[:phone] }
t("marshal, child not loaded") { Admin.new; d = Marshal.dump(Admin.new(phone: "1" * 256)); classes; User.new; r = Marshal.load(d); r.valid?; r.errors.details[:phone] }
t("marshal, nothing loaded") { Admin.new; d = Marshal.dump(Admin.new(phone: "1" * 256)); classes; r = Marshal.load(d); r.valid?; r.errors.details[:phone] }
t("dup clone") { r = Admin.new(phone: "1" * 256); [r.dup, r.clone].map { |x| x.valid?; x.errors.details[:phone] } }
t("singleton method") { r = Admin.new(phone: "1" * 256); def r.foo = 1; r.valid?; r.errors.details[:phone] }
t("save! message") { User.new; Admin.create!(phone: "1" * 256) }
t("migration that widens and then saves") { User.create!(phone: "1"); C.change_column(:users, :phone, :string, limit: 510); User.reset_column_information; User.first.update!(phone: "1" * 300) }
t("ignore_case") { User.encrypts :nick, deterministic: true, ignore_case: true; User.new; r = Admin.new(nick: "A" * 21); r.valid?; r.errors.details }
t("validators list before child loads") { User.new; [Admin.validators_on(:phone).size, Admin.validators.size] }
t("skip own validator by hand") { User.new; v = User.validators_on(:phone).first; User.skip_callback(:validate, v); User._validators[:phone].delete(v); [show(User, 256)[256], show(Admin, 256)[256]] }
t("validate_with context/strict options kept") { User.validates :phone, length: { maximum: 3 }, on: :x; Admin.new; r = Admin.new(phone: "1" * 4); [r.valid?, r.valid?(:x)] }
