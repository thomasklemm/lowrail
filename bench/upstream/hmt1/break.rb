# Tries to break the has_many :through fix: reads at every point of a save, << before/after, nested, habtm, to_a.
# Prints records seen, join rows and query count per scenario; compare across trees with diff.
require "bundler/inline"
gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:rules) { |t| t.string :name }
  create_table(:categories) { |t| t.string :name }
  create_table(:rule_categories) { |t| t.integer :rule_id; t.integer :category_id }
  create_table(:tags) { |t| t.integer :category_id }
  create_table(:categories_rules, id: false) { |t| t.integer :rule_id; t.integer :category_id }
end
class Tag < ActiveRecord::Base; belongs_to :category, optional: true; end
class Category < ActiveRecord::Base; has_many :tags; end
class RuleCategory < ActiveRecord::Base; belongs_to :rule; belongs_to :category; end
class Rule < ActiveRecord::Base
  has_many :rule_categories
  has_many :categories, through: :rule_categories
  has_many :tags, through: :categories
  has_and_belongs_to_many :habtm, class_name: "Category", association_foreign_key: :category_id, join_table: :categories_rules
  attr_accessor :hooks
  %i[before_validation after_validation before_save before_create after_create after_save after_commit].each { |cb| public_send(cb) { hooks&.[](cb)&.call(self) } }
end
CAT = Category.create!(name: "a"); CAT2 = Category.create!(name: "b"); TAG = Tag.create!(category: CAT)
READS = { empty?: ->(a) { a.empty? }, size: ->(a) { a.size }, include?: ->(a) { a.include?(CAT) }, ids: ->(a) { a.proxy_association.ids_reader }, pluck: ->(a) { a.pluck(:id) }, to_a: ->(a) { a.to_a }, first: ->(a) { a.first } }
JOIN = { categories: ->(r) { RuleCategory.insert_all([{ rule_id: r.id, category_id: CAT.id }]) }, tags: ->(r) { RuleCategory.insert_all([{ rule_id: r.id, category_id: CAT.id }]) },
  habtm: ->(r) { Rule.lease_connection.execute("insert into categories_rules values (#{r.id}, #{CAT.id})") } }
def rows(name, r) = Rule.lease_connection.select_value(name == :habtm ? "select count(*) from categories_rules where rule_id=#{r.id}" : "select count(*) from rule_categories where rule_id=#{r.id}")
def queries(&b) = [].tap { |q| ActiveSupport::Notifications.subscribed(->(*, p) { q << p[:sql] unless p[:name] == "SCHEMA" || p[:sql] =~ /\A(BEGIN|COMMIT|SAVEPOINT|RELEASE)/i }, "sql.active_record", &b) }.size
def report(label, name, rule, saves: 0)
  got = nil
  q = queries { got = rule.public_send(name).to_a.map(&:id) }
  puts "#{label}: records #{got} rows #{rows(name, rule)} save_queries #{saves} read_queries #{q} again #{queries { rule.public_send(name).to_a }}"
rescue => e
  puts "#{label}: #{e.class}: #{e.message.lines.first}"
end
puts ActiveRecord.gem_version
%i[categories habtm tags].each do |name|
  READS.each do |read, call|
    # read on the new owner, then the row is inserted after the save
    r = Rule.new; v = call.(r.public_send(name)); s = queries { r.save! }; JOIN[name].(r)
    report("#{name} #{read} (#{v.inspect[0, 40]}) before save, insert after", name, r, saves: s)
    r = Rule.new; call.(r.public_send(name)); s = queries { r.save! }
    report("#{name} #{read} before save, no insert", name, r, saves: s)
    %i[before_validation before_save before_create after_create after_save after_commit].each do |cb|
      r = Rule.new; r.hooks = { cb => ->(o) { call.(o.public_send(name)) } }; s = queries { r.save! }; JOIN[name].(r)
      report("#{name} #{read} in #{cb}, insert after", name, r, saves: s)
      next if cb == :after_commit
      r = Rule.new; r.hooks = { cb => ->(o) { call.(o.public_send(name)) }, after_save: (cb == :after_save ? ->(o) { call.(o.public_send(name)); JOIN[name].(o) } : ->(o) { JOIN[name].(o) }) }; s = queries { r.save! }
      report("#{name} #{read} in #{cb}, insert in after_save", name, r, saves: s)
    end
    next if name == :tags
    { "<< then read" => ->(o) { o.public_send(name) << CAT2; call.(o.public_send(name)) }, "read then <<" => ->(o) { call.(o.public_send(name)); o.public_send(name) << CAT2 },
      "read, << new, read" => ->(o) { call.(o.public_send(name)); o.public_send(name) << Category.new(name: "n"); call.(o.public_send(name)) },
      "read, build, read" => ->(o) { call.(o.public_send(name)); o.public_send(name).build(name: "n"); call.(o.public_send(name)) },
      "read, =, read" => ->(o) { call.(o.public_send(name)); o.public_send("#{name}=", [CAT2]); call.(o.public_send(name)) },
      "<<, delete, read" => ->(o) { o.public_send(name) << CAT2; o.public_send(name).delete(CAT2); call.(o.public_send(name)) } }.each do |step, fn|
      r = Rule.new; fn.(r); s = queries { r.save! }
      report("#{name} #{read} #{step}, save", name, r, saves: s)
      r = Rule.new; fn.(r); s = queries { r.save! }; JOIN[name].(r)
      report("#{name} #{read} #{step}, save, insert", name, r, saves: s)
      r = Rule.new; fn.(r); r.hooks = { before_save: ->(o) { call.(o.public_send(name)) }, after_create: ->(o) { call.(o.public_send(name)) } }; s = queries { r.save! }
      report("#{name} #{read} #{step}, reads in before_save and after_create", name, r, saves: s)
      r = Rule.new; r.hooks = { before_save: fn }; s = queries { r.save! }
      report("#{name} #{read} #{step} in before_save", name, r, saves: s)
    end
    next unless name == :categories
    r = Rule.new; r.rule_categories.build(category: CAT2); call.(r.categories); s = queries { r.save! }; report("categories #{read} through record built, save", name, r, saves: s)
    r = Rule.new; call.(r.categories); r.rule_categories.build(category: CAT2); call.(r.categories); s = queries { r.save! }; JOIN[name].(r); report("categories #{read}, through record built, read, save, insert", name, r, saves: s)
    r = Rule.new; call.(r.categories); r.save!; r.categories << CAT2; report("categories #{read}, save, <<", name, r)
    r = Rule.new; call.(r.categories); r.save!; r.categories = [CAT2]; report("categories #{read}, save, =", name, r)
    r = Rule.new; r.hooks = { before_save: ->(o) { raise "x" } }; call.(r.categories); (r.save! rescue nil); r.hooks = nil; r.save!; JOIN[name].(r); report("categories #{read}, failed save, save, insert", name, r)
    r = Rule.new; call.(r.categories); d = r.dup; d.save!; JOIN[name].(d); report("categories #{read}, dup", name, d)
  end
end
