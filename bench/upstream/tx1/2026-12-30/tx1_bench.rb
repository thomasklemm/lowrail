# frozen_string_literal: true

require "active_record"

# As in new Rails apps since 7.1.
ActiveRecord.before_committed_on_all_records = true

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.define do
  create_table :tx1_items, force: true do |t|
    t.string :name
    t.integer :counter, default: 0
  end
end

class Tx1Item < ActiveRecord::Base
  self.table_name = "tx1_items"
end

ITEM1 = Tx1Item.create!(name: "one", counter: 0)
ITEM2 = Tx1Item.create!(name: "two", counter: 0)
ITEM3 = Tx1Item.create!(name: "three", counter: 0)

rt = ActiveRecord::ConnectionAdapters::RealTransaction.new(
  ActiveRecord::Base.lease_connection,
  isolation: nil, joinable: true, run_commit_callbacks: true
)
rt.add_record(ITEM1)

UpstreamBench.report("before_commit_records (1 record)") { rt.before_commit_records }
n = 0
UpstreamBench.report("single-record update!") do
  n += 1
  ITEM1.update!(counter: n)
end
UpstreamBench.report("3-record transaction update!") do
  n += 1
  Tx1Item.transaction do
    ITEM1.update!(counter: n)
    ITEM2.update!(counter: n)
    ITEM3.update!(counter: n)
  end
end
