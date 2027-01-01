# Astra's three findings on b0aaf4d46f
$VERBOSE = nil
require "database_helper"; require "models"
def t(n) = puts("#{n}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message.lines.first.strip[0, 90]}"; end}")
t("reflections") { IsolatedPen.reflections.keys.map(&:to_s).sort }
t("reflect buyers") { IsolatedPen.reflect_on_association(:buyers)&.name }
t("autosave") { IsolatedPen.reflect_on_all_autosave_associations.map(&:name) }
ActiveRecord::Schema.define { add_column :pens, :owner_id, :integer; add_column :pens, :owner_type, :string }
Pen.reset_column_information
Pen.belongs_to :owner, polymorphic: true, optional: true
Store.has_many :pens, as: :owner
s = Store.create!(name: "shop"); Pen.create!(owner: s, color: "red", name: "Pilot", price: 1)
t("preload") { Store.preload(:pens).first.pens.map(&:name) }
t("includes") { Store.includes(:pens).first.pens.map(&:name) }
t("lazy") { Store.first.pens.map(&:name) }
class Sub < Hash; def stringify_keys = to_h { |k, v| [k == :title ? "name" : k.to_s, v] }; end
t("hash subclass") { Pen.where(Sub.new.merge!(title: "Pilot")).map(&:name) }
t("limit") { Pen.eager_load(:pen_caps).limit(1).map(&:name) }
