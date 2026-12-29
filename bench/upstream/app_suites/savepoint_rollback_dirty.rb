# RAILS=path ruby savepoint_rollback_dirty.rb
# Spree's ApiKey spec: a change rolled back with its savepoint, then another update in the outer transaction.
# Prints whether the rolled-back value is written again, for each way to save it. No exit status: 8.1 differs by way.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:keys) { |t| t.string :name; t.boolean :on, default: false } }
class Key < ActiveRecord::Base; end
puts ActiveRecord.gem_version
{ "save!" => ->(k) { k.on = true; k.save! }, "update!" => ->(k) { k.update!(on: true) }, "update" => ->(k) { k.update(on: true) },
  "update_attribute" => ->(k) { k.update_attribute(:on, true) } }.each do |way, change|
  { "savepoint" => true, "full transaction" => false }.each do |kind, nested|
    key = Key.create!(name: "a")
    key = Key.find(key.id)
    dirty = nil
    outer = nested ? ->(&b) { Key.transaction(&b) } : ->(&b) { b.call }
    outer.call do
      Key.transaction(requires_new: nested) { change.(key); raise ActiveRecord::Rollback }
      dirty = key.changed
      key.update!(name: "b")
    end
    puts "#{way} in a rolled-back #{kind}: changed #{dirty}, then update!(name:) writes on=#{Key.find(key.id).on}"
  end
end
