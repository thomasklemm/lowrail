# has_many :through on an unsaved owner whose source is itself a has_many :through a belongs_to
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:rules); create_table(:categories); create_table(:tags) { |t| t.integer :category_id }
  create_table(:rule_categories) { |t| t.integer :rule_id, :category_id }
end
class Tag < ActiveRecord::Base; end
class Category < ActiveRecord::Base; has_many :tags; end
class RuleCategory < ActiveRecord::Base; belongs_to :category; has_many :other_tags, through: :category, source: :tags; end
class Rule < ActiveRecord::Base; has_many :rule_categories; has_many :nested, through: :rule_categories, source: :other_tags; end
def t(label) = puts("#{label}: #{(yield.inspect rescue $!.class)}")
puts ActiveRecord.version
CAT = Category.create!; CAT.tags.create!; EMPTY = Category.create!
t("foreign key only: nested, direct") { r = Rule.new; j = r.rule_categories.build(category_id: CAT.id); [r.nested.map(&:id), j.other_tags.map(&:id)] }
{ "cleared" => nil, "changed" => EMPTY.id }.each do |label, id|
  t("read, key #{label}: nested, direct") { r = Rule.new; j = r.rule_categories.build(category_id: CAT.id); j.other_tags.to_a; j.category_id = id; [r.nested.map(&:id), j.other_tags.map(&:id)] }
end
