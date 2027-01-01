%w[activesupport activemodel activerecord].each { $:.unshift "#{ENV.fetch("RAILS_DIR")}/#{_1}/lib" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:ticks, id: false) { |t| t.datetime :at, primary_key: true; t.string :name; t.integer :lock_version, default: 0 }
  create_table(:cts, primary_key: [:tenant, :at]) { |t| t.integer :tenant; t.datetime :at; t.string :name }
end
class Tick < ActiveRecord::Base; self.primary_key = "at"; end
class TickCb < ActiveRecord::Base; self.table_name = "ticks"; self.primary_key = "at"; after_rollback(on: :update) { update!(name: "fallback") }; end
class Ct < ActiveRecord::Base; self.primary_key = [:tenant, :at]; end
T0 = Time.utc(2026, 1, 2, 3, 4, 5); T1 = T0 + 1.day
RB = ActiveRecord::Rollback
def t(name) = puts("#{name}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message[0, 110]}"; end}")
def sp(k) = k.transaction(requires_new: true) { yield; raise RB }
t("savepoint update") { r = Tick.create!(at: T0, name: "a"); Tick.transaction { sp(Tick) { r.update!(name: "b") }; r.update!(name: "c") }; [r.id, r.reload.name] }
t("savepoint id change") { r = Tick.find(T0); Tick.transaction { sp(Tick) { r.update!(at: T1) } }; [r.id, r.changed, Tick.pluck(:at)] }
t("id change, full rollback, reload") { r = Tick.find(T0); Tick.transaction { r.update!(at: T1); raise RB }; [r.id, r.reload.id] }
t("savepoint destroy") { r = Tick.find(T0); Tick.transaction { sp(Tick) { r.destroy } }; [r.id, r.destroyed?, r.reload.id] }
t("after_rollback writes") { r = TickCb.find(T0); TickCb.transaction { sp(TickCb) { r.update!(name: "x") } }; [r.id, r.reload.name] }
t("savepoint create") { r = Tick.new(at: T1); Tick.transaction { sp(Tick) { r.save! } }; [r.id, r.new_record?] }
t("touch/increment") { r = Tick.find(T0); Tick.transaction { r.update!(name: "q"); r.update_columns(name: "z"); raise RB }; [r.id, r.changed] }
t("composite with time") { r = Ct.create!(tenant: 1, at: T0, name: "a"); Ct.transaction { r.update!(name: "b"); raise RB }; [r.id, r.reload.name] }
