# which record's strict loading matters when a belongs_to key on the way was changed or cleared
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:posts); create_table(:people); create_table(:readers) { _1.integer :post_id; _1.integer :person_id } }
class Post < ActiveRecord::Base; has_many :readers; has_many :people, through: :readers; end
class Person < ActiveRecord::Base; end
class Reader < ActiveRecord::Base; belongs_to :post; belongs_to :person; end
ANN, BOB = Person.create!, Person.create!
def show = yield.inspect rescue $!.class.name
puts ActiveRecord.version
%i[neither owner join].product([BOB.id, nil]) do |strict, key|
  post = Post.new; reader = post.readers.build(person: ANN)
  { owner: post, join: reader }[strict]&.strict_loading!
  reader.person_id = key
  puts "strict #{strict}, key #{key ? "changed" : "cleared"}: people: #{show { post.people.map(&:id) }}, reader.person: #{show { reader.person&.id }}"
end
