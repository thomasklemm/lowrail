# a changed belongs_to key on a strict-loading join record, read through an unsaved owner during the save
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:posts); create_table(:people); create_table(:readers) { |t| t.integer :post_id, :person_id } }
class Person < ActiveRecord::Base; end
class Reader < ActiveRecord::Base; belongs_to :person; end
class Post < ActiveRecord::Base; has_many :readers; has_many :people, through: :readers; attr_accessor :seen; before_save { self.seen = people.map(&:id) }; end
def t(label) = puts("#{label}: #{(yield.inspect rescue $!.class)}")
puts ActiveRecord.version
ann, bob = Person.create!, Person.create!
[false, true].each do |strict|
  t("strict #{strict}: people in before_save") { o = Post.new; j = o.readers.build(person: ann); j.person_id = bob.id; j.strict_loading! if strict; o.save!; o.seen }
end
t("strict true: reader.person") { j = Reader.new(person: ann); j.person_id = bob.id; j.strict_loading!; j.person.id }
t("strict true: people in before_save, built with only the key") { o = Post.new; j = o.readers.build(person_id: bob.id); j.strict_loading!; o.save!; o.seen }
