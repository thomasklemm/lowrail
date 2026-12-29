# store_accessor on a loaded model, with a live instance: does the instance keep its column methods?
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection.create_table(:profiles) { |t| t.json :data; t.string :bio }
class Profile < ActiveRecord::Base
  store_accessor :data, :a
  def bio = super&.upcase
end
class MM < ActiveRecord::Base # Forem's method_missing: an unhandled name raises in super, a handled one falls through
  self.table_name = "profiles"
  def method_missing(name, ...)
    seen = super
    raise "method_missing(#{name}) returned #{seen.inspect}"
  end
  def respond_to_missing?(*) = super
end
def t(label) = puts("#{label}: #{(yield.inspect rescue "#{$!.class}: #{$!.message[0, 110]}")}")
puts "#{ActiveRecord.version} ruby #{RUBY_VERSION}"
pr = Profile.create!(data: { a: 1, b: 2 }, bio: "x")
t("defined before") { Profile.method_defined?(:data) }
Profile.store_accessor :data, :b
t("defined after") { Profile.method_defined?(:data) }
t("b") { pr.b }
t("data") { pr.data }
t("override calling super") { pr.bio }
t("respond_to") { [pr.respond_to?(:data), pr.respond_to?(:bio)] }
t("method(:data)") { pr.method(:data).call }
t("write, save") { pr.b = 3; pr.save!; [pr.saved_change_to_b, pr.reload.b] }
t("defined after save") { Profile.method_defined?(:data) }
Profile.new
t("defined after new") { Profile.method_defined?(:data) }
m = MM.create!(data: { a: 1 })
MM.store_accessor :data, :a
t("app method_missing") { m.a }
