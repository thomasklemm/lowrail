# frozen_string_literal: true

# Run in a disposable enum_probe database. Pass sqlite3, postgresql, mysql2 or trilogy.
require "active_record"

adapter = ARGV.fetch(0)
base = ActiveRecord::Base
config = case adapter
when "sqlite3" then { database: ":memory:" }
when "postgresql" then { database: "enum_probe" }
when "mysql2", "trilogy" then { database: "enum_probe", host: "127.0.0.1", port: 3307, username: "root" }
end
base.establish_connection(adapter: adapter, **config)
ActiveRecord.enum_array_uses_column_type = true
c = base.lease_connection
types = %i[integer string text]
if adapter == "postgresql"
  c.enable_extension("citext")
  c.create_enum(:esl_role, %w[member admin])
  types << :citext
end
types << :enum unless adapter == "sqlite3"

parent = Class.new(base) do
  self.abstract_class = true
  enum :role, [:member, :admin]
  validates :role, inclusion: { in: roles } if ARGV[1] == "keep"
end
models = types.to_h do |type|
  table = "esl_#{type}"
  c.drop_table(table, if_exists: true)
  k = Class.new(parent) do
    def self.name = "Probe"
    self.table_name = table
  end
  [type, k]
end

def matches(k, value)
  k.where("role = ?", value).order(:id).pluck(:role)
rescue ActiveRecord::StatementInvalid => error
  error.cause.class.name
end

begin
  if ARGV[1] == "keep"
    kept = models.transform_values { |k| [k.roles.freeze, k.defined_enums.fetch("role")] }
    raise if models.values.any? { |k| k.send(:schema_loaded?) }
    begin
      kept[:string].first.fetch(:admin)
      raise "premature value"
    rescue ActiveRecord::StatementInvalid
    end
  end

  models.each do |type, k|
    c.create_table(k.table_name) do |t|
      if type != :enum
        t.column :role, type
      elsif adapter == "postgresql"
        t.enum :role, enum_type: :esl_role
      else
        t.column :role, "enum('member','admin')"
      end
    end
    value = type == :integer ? 1 : "admin"
    row = k.create!(role: :member)
    k.insert_all!([{ role: :admin }])
    raise unless k.admin.sole.admin? && k.not_admin.sole == row
    raise unless k.where(role: :admin).sole.role == "admin"
    raise if kept && k.new.valid?
    raise unless c.select_value("SELECT role FROM #{k.table_name} ORDER BY id DESC LIMIT 1") == value
    (kept ? kept[type] : [k.roles, k.defined_enums["role"]]).each do |h|
      raise unless h[:admin] == value && h.fetch("admin") == value && h.values.last == value
      raise unless { **h }.fetch("admin") == value && {}.merge(h).fetch("admin") == value
      raise unless matches(k, h[:admin]) == ["admin"]
      raise unless k.where("role = :admin", h).pluck(:role) == ["admin"]
      raise unless k.find_by_sql(["SELECT * FROM #{k.table_name} WHERE role = :admin", h]).map(&:role) == ["admin"]
    end
    puts "#{adapter} #{type}: stored=#{value.inspect} raw(1)=#{matches(k, 1).inspect} raw('admin')=#{matches(k, 'admin').inspect}"
    row.admin!
    raise unless row.reload.admin? && k.admin.count == 2
  end
  if kept
    k = models[:integer]
    k.table_name = models[:string].table_name
    raise unless kept[:integer].all? { |h| h[:admin] == "admin" }
    k.table_name = "esl_integer"
    k.reset_column_information
    raise unless kept[:integer].all? { |h| h[:admin] == 1 }
    puts "#{adapter}: kept mappings followed both schema changes"
  end
ensure
  types.each { |type| c.drop_table("esl_#{type}", if_exists: true) }
  c.drop_enum(:esl_role) if adapter == "postgresql"
end
