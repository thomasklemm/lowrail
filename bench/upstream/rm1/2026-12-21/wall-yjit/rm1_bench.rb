# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.define do
  self.verbose = false
  create_table :rm1_posts do |t|
    t.string :title
    t.boolean :published
    t.integer :author_id
  end
end

class Rm1Post < ActiveRecord::Base
  self.table_name = "rm1_posts"
end

R1 = Rm1Post.where(published: true)
R2 = Rm1Post.where(author_id: 1)
EMPTY = Rm1Post.all

UpstreamBench.report("where.merge(where)") { R1.merge(R2) }
UpstreamBench.report("where.merge(all)") { R1.merge(EMPTY) }
