# what the reset still does for keys declared after the schema loaded: the shadow and encrypts checks; and a policy_machine-like after_initialize
require "bundler/inline"; gemfile(true, quiet: true) { source "https://rubygems.org"; %w[activerecord activesupport activemodel].each { gem _1, path: "#{ENV.fetch("RAILS")}/#{_1}" }; gem "sqlite3" }
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection.create_table(:profiles) { |t| t.json :data; t.string :bio }
def t(label) = puts("#{label}: #{(yield.inspect rescue "#{$!.class}: #{$!.message[0, 90]}")}")
def model(&b) = Class.new(ActiveRecord::Base) { self.table_name = "profiles"; def self.name = "P"; class_eval(&b) if b }
puts ActiveRecord.version
t("normalizes on a key shadowing a column, before load") { model { store_accessor :data, :bio; normalizes :bio, with: -> { _1.strip } }.new.class.name }
t("the same after load") { m = model; m.new; m.store_accessor :data, :bio; m.normalizes :bio, with: -> { _1.strip }; m.new.class.name }
t("encrypts on a key, before load") { model { store_accessor :data, :k; encrypts :k }.new.class.name }
t("the same after load") { m = model; m.new; m.store_accessor :data, :k; m.encrypts :k; m.new.class.name }
t("normalizes a key after load") { m = model; m.new; m.store_accessor :data, :k; m.normalizes :k, with: -> { _1.strip }; m.new(k: " a ").k }
t("store_accessor in after_initialize, override with super") {
  m = model { after_initialize { self.class.store_accessor :data, *(data || {}).keys }; def bio = super&.upcase }
  m.create!(data: { a: 1 }, bio: "x"); m.last.bio }
