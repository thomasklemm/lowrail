require 'active_record'
ActiveRecord.enum_array_uses_column_type = true
ActiveRecord::Base.establish_connection(adapter: 'sqlite3', database: ':memory:')
ActiveRecord::Base.connection.create_table(:users) { |t| t.integer :role }
ActiveSupport::Ractors.unshareable_proc_action = :raise
class Eager < ActiveRecord::Base
  self.table_name = 'users'
  enum :role, [:member, :admin]
  validates :role, inclusion: { in: roles.keys }
end
class Deferred < ActiveRecord::Base
  self.table_name = 'users'
  enum :role, [:member, :admin]
  validates :role, inclusion: { in: -> { roles.keys } }
end
class Labels < ActiveRecord::Base
  self.table_name = 'users'
  ROLES = [:member, :admin].freeze
  enum :role, ROLES
  validates :role, inclusion: { in: ROLES.map(&:to_s) }
end
def capture
  yield
rescue => e
  [e.class, e.message, e.backtrace.first]
end
[Eager, Deferred, Labels].each do |k|
  obj = k.new(role: :admin)
  obj.valid?
  validator = k.validators_on(:role).first
  opt = validator.options[:in]
  p [k, :shareable, [k.roles, k._default_attributes, validator, opt].map { |v| Ractor.shareable?(v) }]
  p Ractor.new(k, obj, validator, opt) { |klass, record, validator, option|
    [klass, :reader, capture { klass.roles }, :option, capture { option.is_a?(Proc) ? option.call : option },
     :validator, capture { validator.validate(record); record.errors.empty? }, :valid, capture { record.valid? }]
  }.value
end
