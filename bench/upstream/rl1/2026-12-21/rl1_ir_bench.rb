# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.define do
  create_table :rl1_items, force: true do |t|
    t.string :c1
    t.string :c2
    t.string :c3
    t.string :c4
    t.string :c5
    t.integer :n1
    t.integer :n2
    t.integer :n3
    t.boolean :b1
    t.boolean :b2
    t.timestamps
  end
end

class Rl1Item < ActiveRecord::Base
  self.table_name = "rl1_items"
end

COLS = Rl1Item.column_names.freeze
ROW_1 = [1, "a0", "b0", "c0", "d0", "e0", 0, 0, 0, 1, 0, "2026-12-21", "2026-12-21"].freeze
RES_1 = ActiveRecord::Result.new(COLS, [ROW_1])

UpstreamBench.report("Result#map_rows (1 row, 13 cols)") { Rl1Item.send(:_load_from_sql, RES_1) }
