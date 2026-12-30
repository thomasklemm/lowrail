require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_support/all"
require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:qc_authors) { |t| t.string :name }
  create_table(:qc_articles) { |t| t.integer :qc_author_id; t.integer :tenant_id; t.string :code }
  create_table(:qc_notes) { |t| t.integer :tenant_id; t.string :article_code; t.string :body }

  create_table(:orders) { |t| t.string :name }
  create_table(:items, id: :string) { |t| t.integer :order_id }
  create_table(:item_notes) { |t| t.string :item_id; t.string :body }
end

class QcNote < ActiveRecord::Base; end
class QcArticle < ActiveRecord::Base
  query_constraints :tenant_id, :code
  belongs_to :qc_author, optional: true
  has_many :qc_notes, foreign_key: [:tenant_id, :article_code]
end
class QcAuthor < ActiveRecord::Base
  has_many :qc_articles, primary_key: :id, foreign_key: :qc_author_id
  has_many :qc_notes, through: :qc_articles
end

class ItemNote < ActiveRecord::Base; end
class Item < ActiveRecord::Base
  belongs_to :order, optional: true
  has_many :explicit_pk_notes, class_name: "ItemNote", primary_key: :id, foreign_key: :item_id
end
class Order < ActiveRecord::Base
  has_many :items
  has_many :explicit_pk_notes, through: :items
end

def count_queries
  n = 0
  cb = ->(*, payload) { n += 1 unless payload[:name] == "SCHEMA" }
  val = ActiveSupport::Notifications.subscribed(cb, "sql.active_record") { yield }
  [val, n]
end

def t(label)
  puts "#{label}: #{(yield.inspect rescue "#{$!.class}: #{$!.message.lines.first.chomp}")}"
end

puts ActiveRecord.version
QcNote.create!(tenant_id: 1, article_code: "C1", body: "qc_existing")

t("1. non-PK query_constraints [:tenant_id, :code]: [before_save, after_save]") do
  a = QcAuthor.new(name: "A")
  a.qc_articles.build(tenant_id: 1, code: "C1")
  before = a.qc_notes.map(&:body)
  a.save!
  after = a.qc_notes.map(&:body)
  [before, after]
end

t("2. explicit primary_key: :id on preset id: [empty?, queries, notes_after_save_insert]") do
  o = Order.new(name: "O")
  item = o.items.build(id: "i_exp1")
  e, q = count_queries { o.explicit_pk_notes.empty? }
  o.save!
  ItemNote.insert!({ item_id: "i_exp1", body: "inserted" })
  [e, q, item.explicit_pk_notes.map(&:body)]
end

t("3. explicit primary_key: :id on preset id with strict_loading!") do
  o = Order.new(name: "O")
  item = o.items.build(id: "i_exp2")
  item.strict_loading!
  o.explicit_pk_notes.empty?
end
