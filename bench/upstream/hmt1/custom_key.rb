# has_many :through on an unsaved owner, through a new record whose has_many uses a custom primary_key:
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:rules); create_table(:items) { |t| t.integer :rule_id; t.string :sku }; create_table(:prices) { |t| t.string :sku; t.integer :amount }
  create_table(:shops, primary_key: [:region, :id]) { |t| t.integer :region, :id, :rule_id }; create_table(:notes) { |t| t.integer :shop_id }
end
class Price < ActiveRecord::Base; end
class Note < ActiveRecord::Base; end
class Item < ActiveRecord::Base; has_many :prices, primary_key: :sku, foreign_key: :sku; has_one :price, primary_key: :sku, foreign_key: :sku; end
class Shop < ActiveRecord::Base; has_many :notes; end
class Rule < ActiveRecord::Base
  has_many :items; has_many :prices, through: :items, source: :prices; has_many :single_prices, through: :items, source: :price
  has_many :shops; has_many :notes, through: :shops
end
def t(label) = puts("#{label}: #{(yield.inspect rescue $!.class)}")
puts ActiveRecord.version
Price.create!(sku: "X", amount: 21)
{ "has_many" => :prices, "has_one" => :single_prices }.each do |label, name|
  t("#{label}: before, after the save, reloaded") { r = Rule.new; r.items.build(sku: "X"); a = r.public_send(name).map(&:amount); r.save!; [a, r.public_send(name).map(&:amount), r.reload.public_send(name).map(&:amount)] }
end
t("source read first") { r = Rule.new; j = r.items.build(sku: "X"); j.prices.to_a; a = r.prices.map(&:amount); r.save!; [a, r.prices.map(&:amount)] }
t("source built too") { r = Rule.new; j = r.items.build(sku: "X"); j.prices.build(amount: 77); r.prices.map(&:amount).sort }
t("composite preset key: empty?, notes seen after the save") { r = Rule.new; s = r.shops.build(id: [1, 5]); e = r.notes.empty?; r.save!; Note.insert!({ shop_id: 5 }); [e, s.notes.size, s.notes.to_a.size] }
