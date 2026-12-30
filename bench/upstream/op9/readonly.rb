# attr_readonly after define_attribute_method: does assigning still raise? RAILS=path/to/rails. Exit 1 if it doesn't.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_record"
ActiveRecord.raise_on_assign_to_attr_readonly = true
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:posts) { |t| t.string :title } }
results = [nil, "id"].map do |key|
  model = Class.new(ActiveRecord::Base) do
    self.table_name = "posts"
    self.primary_key = key if key
    define_attribute_method :title
    attr_readonly :title
  end
  record = model.create!(title: "a")
  outcome = begin
    record.title = "b"
    record.save!
    "accepted, saved as #{record.reload.title.inspect}"
  rescue ActiveRecord::ReadonlyAttributeError
    "raises"
  end
  puts "#{ActiveRecord.gem_version}, primary key #{key ? "set" : "inferred"}: #{outcome}"
  outcome == "raises"
end
exit 1 unless results.all?
