# Astra's probe: the through association has a plain limit and the outer scope picks another row than the first.
#   bundle exec ruby -W0 -Ilib plain_limit.rb     # in activerecord/
require "active_record"; AR = ActiveRecord::Base
AR.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users); create_table(:projects); create_table(:memberships) { |t| t.integer :project_id, :user_id; t.string :role } }
class User < AR; end
class Membership < AR; belongs_to :user; end
class Project < AR
  roles = { memberships: { role: %w[owner admin] } }
  has_many :lim1, -> { order(:id).limit(1) }, class_name: "Membership"
  has_many :last_users, -> { where(roles).order(memberships: { id: :desc }).limit(1) }, through: :lim1, source: :user
  has_many :not_owners, -> { where(roles).where.not(memberships: { role: "owner" }) }, through: :lim1, source: :user
end
%i[last_users not_owners].each do |name|
  AR.transaction do
    user, project = User.create!, Project.create!
    %w[guest owner admin].each { Membership.create!(project_id: project.id, user: user, role: _1) }
    read = project.public_send(name).pluck("memberships.role")
    project.public_send(name).delete(user)
    puts "#{name}: read=#{read.join(",")} left=#{Membership.order(:id).pluck(:role).join(",")}"
    raise ActiveRecord::Rollback
  end
end
