# What a copy of an unsaved record can still do, and whether the original notices: plain, read, frozen, invalid and default values.
require "active_record"
require "yaml"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Base.lease_connection.create_table(:docs) { |t| t.string :title; t.integer :n; t.integer :zero, default: 0; t.boolean :on; t.decimal :price, precision: 8, scale: 2; t.date :day; t.datetime :at; t.json :meta; t.integer :kind; t.string :mail; t.integer :lock_version, default: 0; t.datetime :fn, default: -> { "CURRENT_TIMESTAMP" }; t.binary :bin; t.float :f; t.time :clock }
class Doc < ActiveRecord::Base
  enum :kind, { a: 1, b: 2 }; normalizes :mail, with: ->(m) { m.strip.downcase }; self.time_zone_aware_attributes = true; attribute :span, :string, default: -> { "x" }
end
Time.zone_default = ActiveSupport::TimeZone["Berlin"]
A = { title: "t", n: "7", on: "1", price: "1.239", day: "2026-01-02", at: "2026-01-02 03:04:05.123456789", meta: { "a" => [1] }, kind: "a", mail: " X@Y ", bin: "\xFF".b, f: "1.5", clock: "12:30" }
def try = begin yield.inspect.gsub(/0x\h+/, "0x"); rescue => e; "#{e.class} #{e.message[0, 70].gsub(/0x\h+/, "0x")}"; end
sources = { "new" => -> { Doc.new(A) }, "read" => -> { Doc.new(A).tap(&:attributes) }, "frozen" => -> { Doc.new(A).freeze }, "read, frozen" => -> { Doc.new(A).tap(&:attributes).freeze }, "blank" => -> { Doc.new }, "blank, read" => -> { Doc.new.tap(&:attributes) },
  "changed in place" => -> { Doc.new(A).tap { |d| d.title << "!"; d.meta["a"] << 2; d.bin << "z" } }, "bad values" => -> { Doc.new(n: "abc", at: "nope", price: "x", day: "zz").tap(&:attributes) }, "database values read" => -> { Doc.new(A).tap(&:attributes_for_database) } }
uses = {
  "attributes" => ->(d) { d.attributes }, "before cast" => ->(d) { d.attributes_before_type_cast.except("meta") }, "came from user" => ->(d) { Doc.attribute_names.select { |n| d.public_send(:"#{n}_came_from_user?") } }, "changes" => ->(d) { d.changes }, "accessed" => ->(d) { d.accessed_fields.sort },
  "save" => ->(d) { d.save!; d.reload.attributes.except("id", "fn").merge("fn" => d.fn.nil?) }, "save without partial" => ->(d) { Doc.partial_inserts = false; d.save!; Doc.partial_inserts = true; d.reload.attributes.except("id", "fn") }, "for database" => ->(d) { d.attributes_for_database },
  "assign" => ->(d) { d.n = 8; d.kind = "b"; d.day = "2026-02-02"; [d.n, d.kind, d.day, $o.n, $o.kind, $o.day] }, "restore" => ->(d) { d.restore_attributes; d.attributes }, "increment" => ->(d) { d.increment(:zero); [d.zero, $o.zero] },
  "original after save" => ->(d) { d.save!; [$o.new_record?, $o.id, $o.changed, $o.attributes.except("fn")] }, "save both" => ->(d) { d.save!; $o.save!; $o.reload.attributes.except("fn") }, "freeze copy" => ->(d) { d.freeze; $o.n = 9; $o.save!; [d.n, $o.reload.n] },
  "dup" => ->(d) { d.dup.attributes }, "yaml" => ->(d) { YAML.unsafe_load(YAML.dump(d)).attributes }, "marshal" => ->(d) { Marshal.load(Marshal.dump(d)).attributes }, "string in place" => ->(d) { d.title && (d.title << "?"); [d.title, $o.title] }, "time in place" => ->(d) { d.at&.object_id == $o.at&.object_id && !d.at.nil? },
}
sources.each { |s, source| uses.each { |u, use| $o = source.(); puts "#{s} | #{u}: #{try { use.($o.dup) }}" } }
