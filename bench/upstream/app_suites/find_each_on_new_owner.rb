# find_each on a new owner's has_many after other reads: are its unsaved records yielded? (OpenProject's project copy form)
# RAILS=path/to/rails ruby find_each_on_new_owner.rb
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:projects) { |t| t.string :name }
  create_table(:mappings) { |t| t.belongs_to :project; t.belongs_to :field; t.boolean :flag }
  create_table(:fields) { |t| t.string :name }
end
class Project < ActiveRecord::Base; has_many :mappings; has_many :fields, through: :mappings; end
class Mapping < ActiveRecord::Base; belongs_to :project; belongs_to :field; end
class Field < ActiveRecord::Base; end
puts ActiveRecord.gem_version
reads = { "nothing" => ->(p) {}, "field_ids" => ->(p) { p.field_ids }, "fields.pluck" => ->(p) { p.fields.pluck(:id) },
  "mappings.pluck" => ->(p) { p.mappings.pluck(:flag) }, "fields.size" => ->(p) { p.fields.size }, "fields.to_a" => ->(p) { p.fields.to_a },
  "mappings.size" => ->(p) { p.mappings.size } }
project = Project.new
project.mappings.pluck(:flag)
project.field_ids = [Field.create!.id]
puts "mappings.pluck before field_ids=: loaded #{project.mappings.loaded?}, find_each yields #{project.mappings.find_each.to_a.size}"
reads.each do |label, read|
  project = Project.new
  project.field_ids = [Field.create!.id]
  read.(project)
  puts "after #{label}: loaded #{project.mappings.loaded?}, find_each yields #{project.mappings.find_each.to_a.size}"
end
