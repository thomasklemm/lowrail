# Answering from the positions when the schema can't be read: what a class body keeps once the table exists.
require "active_record"
ActiveRecord.enum_array_uses_column_type = true
ActiveRecord::Enum::ColumnTypeMapping.class_eval do
  eager = instance_method(:for_model)
  define_method(:for_model) do |model, name|
    eager.bind_call(self, model, name)
  rescue ActiveRecord::ActiveRecordError
    positions
  end
end
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
class User < ActiveRecord::Base
  enum :role, [:member, :admin]
  ADMIN = roles[:admin]
  scope :staff, -> { where("role = ?", ADMIN) }
end
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :role } }
User.create!(role: :admin)
p captured: User::ADMIN, now: User.roles[:admin], admins: User.admin.count, staff: User.staff.count, sql: User.staff.to_sql
