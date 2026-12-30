# define_attribute_method in a class body whose table doesn't exist yet, or in an abstract class (OpenProject's
# virtual_attribute, which runs at boot before the first migration). RAILS=path/to/rails. Exit 1 if either raises.
require "bundler/inline"
gemfile(true, quiet: true) do
  source "https://rubygems.org"
  %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }
  gem "sqlite3"
end
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
puts ActiveRecord.gem_version
def check(label, &body)
  Class.new(ActiveRecord::Base, &body)
  puts "#{label}: ok"
  true
rescue => e
  puts "#{label}: #{e.class}: #{e.message.sub(/#<Class:\h+>/, "model").lines.first}"
  false
end
results = [
  check("no table") { self.table_name = "meetings"; attribute :start_date, :string; define_attribute_method :start_date },
  check("abstract class") { self.abstract_class = true; attribute :start_date, :string; define_attribute_method :start_date }
]
exit 1 unless results.all?
