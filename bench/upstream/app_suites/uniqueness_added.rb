# RAILS=path ruby uniqueness_added.rb
# errors.added?(attribute, :taken, value:) after a uniqueness validation (Sure's WatchlistItemTest). Exit 1 if false.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:items) { |t| t.integer :family_id; t.integer :security_id } }
class Item < ActiveRecord::Base; validates :security_id, uniqueness: { scope: :family_id }; end
Item.create!(family_id: 1, security_id: 7)
item = Item.new(family_id: 1, security_id: 7)
item.valid?
puts "#{ActiveRecord.gem_version}: options #{item.errors.first.options}, details #{item.errors.details}"
checks = { "without options" => item.errors.added?(:security_id, :taken), "value: 7" => item.errors.added?(:security_id, :taken, value: 7), "of_kind?" => item.errors.of_kind?(:security_id, :taken) }
puts checks
exit 1 unless checks["value: 7"]
