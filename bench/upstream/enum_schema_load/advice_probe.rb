# Ways to validate against an array enum's names, compared with reading the mapping under the 8.1 defaults.
# usage: BUNDLE_GEMFILE=<rails>/Gemfile bundle exec ruby advice_probe.rb
require "active_record"
ActiveRecord.deprecator.silenced = true
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false

NAMES = %w[member admin].freeze
SYMBOLS = [:member, :admin].freeze
WAYS = {
  "keys, 8.1" => [false, proc { enum :role, [:member, :admin]; validates :role, inclusion: { in: roles.keys } }],
  "keys, 8.2" => [true, proc { enum :role, [:member, :admin]; validates :role, inclusion: { in: roles.keys } }],
  "-> { roles.keys }" => [true, proc { enum :role, [:member, :admin]; validates :role, inclusion: { in: -> { roles.keys } } }],
  "%w constant" => [true, proc { enum :role, NAMES; validates :role, inclusion: { in: NAMES } }],
  "symbol constant" => [true, proc { enum :role, SYMBOLS; validates :role, inclusion: { in: SYMBOLS.map(&:to_s) } }],
  "validate: true" => [true, proc { enum :role, [:member, :admin], validate: true }],
}
INPUTS = [:admin, "admin", "member", nil, "", "nope", 1, 7, false]

def attempt
  yield
rescue => e
  e.class.name
end

def validate(klass)
  INPUTS.map { |input| attempt { r = klass.new; r.role = input; [r.valid?, r.role, r.errors.details, r.errors.full_messages] } }
end

def declare(name, parent = ActiveRecord::Base, table: nil, abstract: false, &body)
  Class.new(parent) do
    define_singleton_method(:name) { name }
    self.abstract_class = true if abstract
    self.table_name = table if table
    class_eval(&body) if body
  end
end

reference = nil
WAYS.each do |label, (flag, body)|
  ActiveRecord.enum_array_uses_column_type = flag
  ActiveRecord::Base.connection.drop_table(:users, if_exists: true)
  klass = attempt { declare("User", table: "users", &body) }
  base = attempt { declare("Base", abstract: true, &body) }
  ActiveRecord::Schema.define { create_table(:users) { |t| t.integer :role } }
  result = {
    "no table" => klass.is_a?(Class) ? "ok" : klass,
    "concrete" => klass.is_a?(Class) ? validate(klass) : "-",
    "subclass" => klass.is_a?(Class) ? validate(declare("Sub", klass) { enum :role, [:member, :admin, :guest] }) : "-",
    "abstract" => base.is_a?(Class) ? validate(declare("Concrete", base, table: "users")) : base,
    "options" => klass.is_a?(Class) ? klass.validators_on(:role).first.options[:in].class.name : "-",
  }
  reference ||= result
  puts "%-20s %s" % [label, result.map { |k, v|
    shown = v.is_a?(String) ? v : (v == reference[k] ? "same" : "differs (#{(v.zip(reference[k]).find { |a, b| a != b })[0].inspect[0, 60]})")
    "#{k}: #{shown}" }.join("; ")]
end
