# RAILS=path ruby joins_scope_references_alias.rb
# joins through a has_many whose scope has includes and references of the table the join already uses (rubygems.org's
# Version.reverse_dependencies). 8.1 aliases the nested join as rubygems_dependencies; exit 1 if that alias is unknown.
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
  create_table(:rubygems) { |t| t.string :name }
  create_table(:versions) { |t| t.integer :rubygem_id; t.string :full_name }
  create_table(:dependencies) { |t| t.integer :rubygem_id; t.integer :version_id }
end
class Rubygem < ActiveRecord::Base; end
class Dependency < ActiveRecord::Base
  belongs_to :rubygem
  belongs_to :version
end
class Version < ActiveRecord::Base
  belongs_to :rubygem
  has_many :dependencies, -> { order(Rubygem.arel_table[:name].asc).includes(:rubygem).references(:rubygem) }
  has_many :plain_dependencies, class_name: "Dependency"
end
rack = Rubygem.create!(name: "rack")
Dependency.create!(rubygem: rack, version: Version.create!(full_name: "sinatra-1", rubygem: Rubygem.create!(name: "sinatra")))
puts ActiveRecord.gem_version
puts Version.joins(plain_dependencies: :rubygem).to_sql
relation = Version.joins(dependencies: :rubygem)
puts relation.to_sql
begin
  p relation.where(rubygems_dependencies: { name: "rack" }).pluck(:full_name)
rescue ActiveRecord::StatementInvalid => e
  puts "#{e.class}: #{e.message.lines.first}"
  exit 1
end
