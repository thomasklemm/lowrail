# which reads on a new owner leave a collection empty after the save
require "bundler/inline"
gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:rules); create_table(:categories) { |t| t.string :name }; create_table(:rule_categories) { |t| t.integer :rule_id; t.integer :category_id }
  create_table(:categories_rules, id: false) { |t| t.integer :rule_id; t.integer :category_id } }
class Category < ActiveRecord::Base; end
class RuleCategory < ActiveRecord::Base; belongs_to :rule; belongs_to :category; end
class Rule < ActiveRecord::Base
  has_many :rule_categories
  has_many :categories, through: :rule_categories
  has_many :scoped, -> { order(:id) }, through: :rule_categories, source: :category
  has_and_belongs_to_many :habtm, class_name: "Category", association_foreign_key: :category_id, join_table: :categories_rules
end
CAT = Category.create!(name: "a")
reads = { any?: ->(a) { a.any? }, empty?: ->(a) { a.empty? }, size: ->(a) { a.size }, count: ->(a) { a.count }, exists?: ->(a) { a.exists? }, include?: ->(a) { a.include?(CAT) },
  pluck: ->(a) { a.pluck(:id) }, ids: ->(a) { a.ids }, first: ->(a) { a.first }, where: ->(a) { a.where(id: 1).to_a }, loaded?: ->(a) { a.loaded? }, blank?: ->(a) { a.blank? }, to_a: ->(a) { a.to_a } }
puts ActiveRecord.gem_version
%i[rule_categories categories scoped habtm].each do |name|
  out = reads.merge(singular_ids: ->(a) { a.proxy_association.ids_reader }).map do |read, call|
    rule = Rule.new
    call.(rule.public_send(name)); rule.save!
    RuleCategory.insert_all([{ rule_id: rule.id, category_id: CAT.id }])
    Rule.lease_connection.execute("insert into categories_rules values (#{rule.id}, #{CAT.id})")
    "#{read}=#{rule.public_send(name).to_a.size}"
  end
  puts "#{name}: #{out.join(" ")}"
end
