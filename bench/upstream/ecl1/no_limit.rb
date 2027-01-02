# The encrypted column has no limit (text, or any string column on PostgreSQL). The model has its own class method named validate.
require "active_support/all"; require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
ActiveRecord::Schema.define { create_table(:api_keys) { |t| t.string :type; t.string :name; t.text :token }; create_table(:limited) { |t| t.string :type; t.string :name; t.string :token, limit: 255 } }
def t(name) = puts("#{name}: #{begin; yield.inspect; rescue Exception => e; "#{e.class}: #{e.message.lines.first.chomp[0, 150]}"; end}")
def model(table = "api_keys", &b) = Class.new(ActiveRecord::Base) { self.table_name = table; def self.name = "ApiKey"; encrypts :token, deterministic: true; validates :name, presence: true; class_eval(&b) if b }
t("validate(name, token)") { k = model { def self.validate(name, token) = exists?(name: name, token: token) }; k.create!(name: "a", token: "x"); k.validate("a", "x") }
t("validate(token)") { calls = []; k = model { define_singleton_method(:validate) { |token| calls << token; find_by(token: token) } }; k.create!(name: "a", token: "y"); calls }
t("validate(name, token) only in a subclass, parent used") { k = model; Class.new(k) { def self.name = "Sub"; def self.validate(name, token) = true }; k.create!(name: "a", token: "z").persisted? }
t("the same with a limit") { k = model("limited"); $sub = Class.new(k) { def self.name = "Sub"; def self.validate(name, token) = true }; k.create!(name: "a", token: "z").persisted? }
t("keys of _validators") { k = model; k.load_schema; k._validators.keys }
