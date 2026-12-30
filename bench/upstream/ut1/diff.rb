# frozen_string_literal: true

# Differential for UT1: prints attributes, saved_changes, SQL and scan counts of updates. Run it in both Rails checkouts and diff.
#   BUNDLE_GEMFILE=RAILS/Gemfile bundle exec ruby diff.rb     (scan counts go to stderr)
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:items) { |t| t.string :name; t.integer :n, default: 0; t.json :data; t.integer :lock_version, default: 0; t.timestamps null: true; t.datetime :updated_on }
  create_table(:plains) { |t| t.string :name; t.json :data }
  create_table(:ones) { |t| t.string :name; t.integer :n; t.json :data; t.datetime :modified_at }
end
$t = Time.utc(2026, 1, 2, 3, 4, 5)
def Time.now(...) = ($t += 1)

module Scans
  class << self; attr_accessor :count; end
  self.count = 0
  def has_changes_to_save? = (Scans.count += 1; super)
end

CALLBACKS = {
  none: ->(_) {},
  dirty: ->(r) { r.name = "cb" },
  mutate: ->(r) { r.data["cb"] = 1 if r.data },
  restore_all: ->(r) { r.restore_attributes },
  restore_stamp: ->(r) { r.restore_attributes(r.changed & %w[updated_at updated_on modified_at]) },
  own_stamp: ->(r) { r[r.class.column_names.include?("updated_at") ? :updated_at : :modified_at] = Time.utc(2000) if r.class.column_names.intersect?(%w[updated_at modified_at]) },
  own_stamp_nil: ->(r) { r.updated_on = nil if r.respond_to?(:updated_on=) },
  abort: ->(_) { throw :abort },
}
OPERATIONS = {
  clean: ->(r) { r.save },
  change: ->(r) { r.name = "x"; r.save },
  same: ->(r) { r.name = r.name; r.save },
  mutate: ->(r) { r.data["k"] = [2]; r.save },
  read_only: ->(r) { r.data; r.save },
  stamp_only: ->(r) { r[r.class.column_names.grep(/\A(updated_at|modified_at)/).first || "name"] = Time.utc(2001); r.save },
  touch_false: ->(r) { r.name = "x"; r.save(touch: false) },
  touch: ->(r) { r.class.column_names.grep(/\A(updated|modified)/).any? && r.touch },
  update_attribute: ->(r) { r.update_attribute(:name, "u") },
  forced: ->(r) { r.name_will_change!; r.save },
}
base = { Item: "items", Plain: "plains", One: "ones" }
sql = []
ActiveSupport::Notifications.subscribe("sql.active_record") { |*, p| sql << [p[:sql], p[:type_casted_binds]].inspect unless p[:name] == "SCHEMA" }
scans = Hash.new(0)
base.each do |const, table|
  CALLBACKS.each do |cb, callback|
    [true, false].each do |partial|
      [true, false].each do |record|
        model = Class.new(ActiveRecord::Base) do
          self.table_name = table
          define_singleton_method(:name) { const.to_s }
          alias_attribute :updated_at, :modified_at if table == "ones"
          self.partial_updates = partial
          self.record_timestamps = record
          prepend Scans
          before_update(&callback)
        end
        OPERATIONS.each do |op, operation|
          [nil, %w[id name data] + (table == "items" ? %w[lock_version] : [])].each do |only|
            id = model.insert({ name: "a", data: { "k" => [1] } }, record_timestamps: false).then { model.maximum(:id) } if table != "items"
            id ||= model.create!(name: "a", data: { "k" => [1] }).id
            r = only ? model.select(*only).find(id) : model.find(id)
            sql.clear
            Scans.count = 0
            $t = Time.utc(2026, 1, 2, 3, 4, 5)
            result = begin operation.(r).inspect rescue "#{$!.class}: #{$!.message}" end
            scans[op] += Scans.count
            puts [const, cb, partial, record, op, only, result, r.attributes.except("id"), r.saved_changes, r.changes, sql].inspect.gsub(/"id", \d+|\["id"\]|\b#{id}\b/, "ID").gsub(/0x\h+/, "0x")
          end
        end
      end
    end
  end
end
warn scans.inspect
