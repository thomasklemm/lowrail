%w[activesupport activemodel activerecord].each { $:.unshift "#{ENV.fetch("RAILS_DIR")}/#{_1}/lib" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :name; t.timestamps }; create_table(:logs, id: false) { |t| t.string :name }; create_table(:cps, primary_key: [:a, :b]) { |t| t.integer :a; t.integer :b; t.string :name }; create_table(:ticks, id: false) { |t| t.datetime :at, primary_key: true; t.string :name }; create_table(:uu, id: :string); execute "create view vs as select name from users" }
class User < ActiveRecord::Base; after_rollback { $rb = true }; end
class Log < ActiveRecord::Base; end
class LogPk < ActiveRecord::Base; self.table_name = "logs"; self.primary_key = "id"; end
class V < ActiveRecord::Base; self.table_name = "vs"; self.primary_key = "id"; end
class Cp < ActiveRecord::Base; self.primary_key = [:a, :b]; end
def t(name) = puts("#{name}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message[0, 110]}"; end}")
def rb(k) = k.transaction { yield; raise ActiveRecord::Rollback }
def s(r) = [r.has_attribute?(:id), r.attributes.keys, r.changed, r.new_record?, (r.id rescue $!.class), (r[:id] rescue $!.class), (r.as_json rescue $!.class).keys]
User.create!(name: "a", created_at: Time.at(0), updated_at: Time.at(0)); Log.create!(name: "l")
t("new") { u = User.new(name: "x"); rb(User) { u.save! }; s(u) }
t("select no id, no-op save") { u = User.select(:name).first; rb(User) { u.save! }; s(u) }
t("select no id, save!") { u = User.select(:name).first; User.transaction { u.save!; raise "app error" } }
t("select no id, change") { u = User.select(:name).first; u.name = "b"; rb(User) { u.save!(touch: false) }; s(u) }
t("select no id, destroy") { u = User.select(:name).first; rb(User) { u.destroy }; s(u) }
t("pk without column new") { l = LogPk.new(name: "x"); rb(LogPk) { l.save! }; l.attributes }
t("pk without column save") { l = LogPk.first; rb(LogPk) { l.save! }; l.attributes }
t("view with pk id save") { l = V.first; rb(V) { l.save! }; l.attributes }
t("no pk new") { l = Log.new(name: "x"); rb(Log) { l.save! }; l.attributes }
t("explicit id") { u = User.new(id: 77, name: "x"); rb(User) { u.save! }; s(u) }
t("cp nil") { c = Cp.new(name: "x"); begin; rb(Cp) { c.save! }; rescue => e; end; [c.id, c.attributes] }
t("cp") { c = Cp.new(a: 1, b: 2, name: "x"); rb(Cp) { c.save! }; [c.id, c.attributes, c.new_record?] }
t("id changed in tx") { u = User.first; rb(User) { u.id = 9; u.save! }; [u.id, u.changed] }
t("id set after") { u = User.new(name: "x"); rb(User) { u.save!; u.id = 5 }; [u.id, u.changed] }

class Tick < ActiveRecord::Base; self.primary_key = "at"; end
class Uu < ActiveRecord::Base; self.table_name = "uu"; end
class Sch < ActiveRecord::Base; self.abstract_class = false; def self.load_schema!; @columns_hash = {}; end; end rescue nil
T0 = Time.utc(2026, 1, 2, 3, 4, 5)
t("time pk new") { r = Tick.new(at: T0, name: "x"); rb(Tick) { r.save! }; [r.id, r.new_record?, r.changed] }
t("time pk update") { Tick.create!(at: T0, name: "x"); r = Tick.first; rb(Tick) { r.update!(name: "y") }; [r.id, r.changed, r.name] }
t("time pk update, then save again") { r = Tick.first; rb(Tick) { r.update!(name: "y") }; r.save!; Tick.pluck(:at, :name) }
t("time pk destroy, reload") { r = Tick.first; rb(Tick) { r.destroy }; r.reload.id }
t("string pk nil") { r = Uu.new; rb(Uu) { r.save! }; [r.id, r.changed] }
t("to_param") { Tick.first.to_param }
t("find") { Tick.find(T0).name }
t("destroy id") { Tick.destroy(T0).id }
