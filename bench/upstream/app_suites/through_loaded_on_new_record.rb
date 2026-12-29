# RAILS=path ruby through_loaded_on_new_record.rb
# Spree's category promotion rule: a validation reads a has_many :through on a new record, an after_save inserts the
# join rows, then the association is read again. 8.1 queries it after the save; exit 1 if it stays empty.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:rules) { |t| t.string :name }
  create_table(:categories) { |t| t.string :name }
  create_table(:rule_categories) { |t| t.integer :rule_id; t.integer :category_id }
end
class Category < ActiveRecord::Base; end
class RuleCategory < ActiveRecord::Base
  belongs_to :rule
  belongs_to :category
end
class Rule < ActiveRecord::Base
  has_many :rule_categories
  has_many :categories, through: :rule_categories
  attr_accessor :ids_to_add, :read
  validate { read&.call(self) }
  after_save { RuleCategory.insert_all(ids_to_add.map { |i| { category_id: i, rule_id: id } }) if ids_to_add }
end
ids = 2.times.map { Category.create!(name: "c#{_1}").id }
puts ActiveRecord.gem_version
failed = false
{ "not read" => nil, "categories.to_a" => ->(r) { r.categories.to_a }, "categories.any?" => ->(r) { r.categories.any? },
  "categories.pluck" => ->(r) { r.categories.pluck(:id) }, "category_ids" => ->(r) { r.category_ids },
  "rule_categories.to_a" => ->(r) { r.rule_categories.to_a }, "rule_categories.delete_all" => ->(r) { r.rule_categories.delete_all } }.each do |name, read|
  { "new" => Rule.new, "saved" => Rule.create!, "created with the read" => Rule.new(read: read).tap(&:save!) }.each do |kind, rule|
    rule.ids_to_add, rule.read = ids, read
    rule.save!
    got = rule.categories.map(&:id)
    failed ||= got != ids && name != "categories.to_a" # to_a loads it on 8.1 too
    puts "#{kind}, #{name}: categories #{got}, rule_categories #{rule.rule_categories.size}"
  end
end
exit(failed ? 1 : 0)
