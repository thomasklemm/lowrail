require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Migration.verbose = false
ActiveRecord::Schema.define do
  create_table :posts do |t|
    t.string :title
    t.text :body
    t.integer :status
    t.boolean :published
    t.datetime :published_at
    t.decimal :price
    t.references :author
    t.timestamps
  end
end

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true
end

# A model's first use in a process: its class is new here so that each call defines all its attribute methods,
# as every model does once per worker after fork.
def new_model
  Class.new(ApplicationRecord) do
    self.table_name = "posts"
    def self.name = "Post"
  end
end
new_model.define_attribute_methods # schema cache and shared method caches warm, as after boot

UpstreamBench.report("define_attribute_methods (10 columns)") { new_model.define_attribute_methods }
