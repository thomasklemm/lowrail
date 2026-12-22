# frozen_string_literal: true

require "active_record"
require "sqlite3"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
class Article < ActiveRecord::Base
end
Article.connection_pool.with_connection do |db|
  db.create_table(:articles) do |t|
    t.string :title
    t.text :body
    t.boolean :published
    t.integer :views
    t.integer :author_id
  end
end
Article.insert_all!(Array.new(10) { |i| { title: "Story #{i}", body: "Text", published: i.odd?, views: i, author_id: 2 } })

if defined?(UpstreamBench)
  UpstreamBench.report("10 articles as_json") { Article.all.as_json }
  UpstreamBench.report("10 articles attributes") { Article.all.map(&:attributes) }
else
  require "json"
  queries = ["*", "id, title", "title, id, views, views AS hits, NULL AS blank", "42 AS answer", "*, id AS title"]
  queries.each do |sql|
    %i[untouched read write dup reload freeze marshal].each do |op|
      record = Article.select(sql).order(:id).first
      case op
      when :read then record.attributes_before_type_cast
      when :write then record.title = nil; record.views = "11"
      when :dup then record = record.dup
      when :reload then record.reload if record.id
      when :freeze then record.freeze
      when :marshal then record = Marshal.load(Marshal.dump(record))
      end
      2.times do
        puts JSON.generate([sql, op, record.attribute_names, record.as_json, record.attributes,
          record.attributes_before_type_cast, record.attributes_for_database, record.changes])
      end
    end
  end
end
