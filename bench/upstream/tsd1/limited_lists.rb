# Astra's probe: a limited through association, and lists that 8.1 didn't copy (an earlier list on the same column, the STI column).
#   bundle exec ruby -W0 -Ilib limited_lists.rb     # in activerecord/
require "active_record"; AR = ActiveRecord::Base
AR.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users); create_table(:projects); create_table(:memberships) { |t| t.integer :project_id, :user_id; t.string :role, :type } }
class User < AR; end
class Membership < AR; belongs_to :user; end
class Guest < Membership; end
class Owner < Membership; end
class Admin < Membership; end
class Project < AR
  two = -> { where(memberships: { role: %w[owner admin] }).where(memberships: { role: %w[owner guest] }) }
  sti = -> { where(memberships: { type: %w[Owner Admin] }) }
  has_many :all, -> { order(:id) }, class_name: "Membership"
  has_many :lim, -> { order(:id).limit(1) }, class_name: "Membership"
  has_one :one, -> { order(:id) }, class_name: "Membership"
  %i[all lim one].each do |through|
    { two: two, sti: sti }.each do |name, scope|
      has_many :"#{through}_#{name}", -> { instance_exec(&scope).order(memberships: { id: :desc }).limit(1) }, through: through, source: :user
    end
  end
end
{ two: %w[guest owner owner], sti: %w[guest owner admin] }.each do |name, roles|
  %i[all lim one].each do |through|
    AR.transaction do
      user, project = User.create!, Project.create!
      ids = roles.map { |r| Membership.create!(project_id: project.id, user: user, role: r, type: r.capitalize).id }
      association = project.public_send(:"#{through}_#{name}")
      read = association.pluck("memberships.id").map { ids.index(_1) + 1 }
      association.delete(user)
      puts "#{through}_#{name}: rows=#{roles.join(",")} read=#{read.join(",")} deleted=#{(ids - Membership.ids).map { ids.index(_1) + 1 }.join(",")}"
      raise ActiveRecord::Rollback
    end
  end
end
