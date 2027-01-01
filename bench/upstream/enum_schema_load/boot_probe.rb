# What an array enum's class body needs from the database, per way of reading the mapping.
# usage: BUNDLE_GEMFILE=<rails>/Gemfile bundle exec ruby boot_probe.rb ADAPTER(sqlite3|postgresql|mysql2) DEFAULTS(true|false)
require "active_record"
require "fileutils"
adapter, flag = ARGV
ActiveRecord.enum_array_uses_column_type = flag == "true"
ActiveRecord.deprecator.silenced = true
GOOD = {
  "sqlite3" => { adapter: "sqlite3", database: ":memory:" },
  "postgresql" => { adapter: "postgresql", database: "enum_probe", prepared_statements: ENV["PS"] != "0" },
  "mysql2" => { adapter: "mysql2", host: "127.0.0.1", port: 3307, username: "root", database: "enum_probe" },
}.fetch(adapter)
DOWN = {
  "sqlite3" => { adapter: "sqlite3", database: "/nonexistent/dir/x.sqlite3" },
  "postgresql" => { adapter: "postgresql", host: "127.0.0.1", port: 1, database: "x" },
  "mysql2" => { adapter: "mysql2", host: "127.0.0.1", port: 1, username: "root", database: "x" },
}.fetch(adapter)

BODIES = {
  "in: roles.keys" => proc { enum :role, [:member, :admin]; validates :role, inclusion: { in: roles.keys } },
  "in: defined_enums" => proc { enum :role, [:member, :admin]; validates :role, inclusion: { in: defined_enums["role"].keys } },
  "in: -> { roles.keys }" => proc { enum :role, [:member, :admin]; validates :role, inclusion: { in: -> { roles.keys } } },
  "in: ->(_) { roles.keys }" => proc { enum :role, [:member, :admin]; validates :role, inclusion: { in: ->(_) { roles.keys } } },
  "validate: true" => proc { enum :role, [:member, :admin], validate: true },
  "Hash, roles.keys" => proc { enum :role, { member: "member", admin: "admin" }; validates :role, inclusion: { in: roles.keys } },
  "other macros" => proc {
    enum :role, [:member, :admin], default: :member, prefix: true
    alias_attribute :kind, :role
    validates :role, presence: true, uniqueness: true
    scope :admins, -> { where(role: roles[:admin]) }
    normalizes :role, with: ->(r) { r }
  },
}

def outcome
  value = yield
  value == true ? "ok" : value.inspect
rescue Exception => e
  ENV["MSG"] ? "#{e.class}: #{e.message.lines.first.chomp}" : e.class.name.delete_prefix("ActiveRecord::")
end

def model(body)
  klass = Class.new(ActiveRecord::Base) do
    self.table_name = "probe_users"
    def self.name = "User"
  end
  klass.class_eval(&body)
  klass
end

def drop(c)
  c.drop_table(:probe_users, if_exists: true)
  c.drop_enum(:probe_role, if_exists: true) if c.respond_to?(:drop_enum) && c.supports_lazy_transactions? && c.adapter_name == "PostgreSQL"
end

puts "#{adapter} enum_array_uses_column_type=#{flag}"
types = { "sqlite3" => %w[string integer], "postgresql" => %w[string integer enum], "mysql2" => %w[string integer enum] }[adapter]
BODIES.each do |label, body|
  ActiveRecord::Base.establish_connection(DOWN)
  no_db = outcome { model(body); true }
  ActiveRecord::Base.establish_connection(GOOD)
  drop(ActiveRecord::Base.connection)
  no_table = outcome { model(body); true }

  later = types.map do |type|
    next "#{type}: n/a" if label == "Hash, roles.keys" && type == "integer"
    ActiveRecord::Base.establish_connection(GOOD)
    c = ActiveRecord::Base.connection
    drop(c)
    klass = outcome { @klass = model(body); true }
    next "#{type}: -" if klass != "ok"
    c.create_enum(:probe_role, %w[member admin]) if type == "enum" && adapter == "postgresql"
    c.create_table(:probe_users) do |t|
      case
      when type != "enum" then t.public_send(type, :role)
      when adapter == "postgresql" then t.enum(:role, enum_type: :probe_role)
      else t.column(:role, "enum('member','admin')")
      end
    end
    c.schema_cache.clear!
    got = outcome do
      sub = Class.new(@klass) { def self.name = "Sub" }
      [@klass, sub].each do |k|
        k.delete_all
        admin = k.create!(role: :admin)
        raise "label" unless k.find(admin.id).role == "admin" && k.find(admin.id).valid?
        raise "nil valid" if k.new(role: nil).valid?
      end
      c.select_value("SELECT role FROM probe_users")
    end
    "#{type}: #{got}"
  end
  puts "  %-26s no db: %-24s no table: %-18s then created: %s" % [label, no_db, no_table, later.join(", ")]
end
drop(ActiveRecord::Base.connection)
