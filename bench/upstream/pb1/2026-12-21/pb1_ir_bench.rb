# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.define do
  self.verbose = false
  create_table :pb1_posts do |t|
    t.string :title
    t.boolean :published
    t.integer :author_id
  end
end

class Pb1Post < ActiveRecord::Base
  self.table_name = "pb1_posts"
end

PB = Pb1Post.predicate_builder
ONE_KEY = { "published" => true }.freeze

UpstreamBench.report("expand_from_hash (1 key)") { PB.expand_from_hash(ONE_KEY) }
