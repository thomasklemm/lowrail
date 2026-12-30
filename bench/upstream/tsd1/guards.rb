# Every order of one to four memberships of two users in one project, for ten kinds of through association.
# Prints association|rows|rows read|rows deleted for a deletion of the first user. D=1 turns limits_per_record_by_default on.
#   D=0 bundle exec ruby -W0 -Ilib guards.rb > OUT/fix-0.txt     # in activerecord/, once per version and D
require "active_record"; AR = ActiveRecord::Base
AR.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
AR.limits_per_record_by_default = ENV["D"] == "1" if AR.respond_to?(:limits_per_record_by_default=)
ActiveRecord::Schema.define { create_table(:users); create_table(:projects) { |t| t.integer :chosen_id }; create_table(:memberships) { |t| t.integer :project_id, :user_id; t.string :role } }
class User < AR; end
class Membership < AR; belongs_to :user; end
S = -> { where(memberships: { role: %w[owner admin] }) }
class Project < AR; end
def def_through(name, macro, scope, **o)
  Project.public_send(macro, name, scope, class_name: "Membership", **o)
  Project.has_many :"#{name}_users", S, through: name, source: :user
end
def_through :all, :has_many, -> { order(:id) }
def_through :lim1, :has_many, -> { order(:id).limit(1) }
def_through :lim2, :has_many, -> { order(:id).limit(2) }
def_through :off1, :has_many, -> { order(:id).offset(1).limit(9) }
def_through :off1lim1, :has_many, -> { order(:id).offset(1).limit(1) }
if AR.respond_to?(:limits_per_record_by_default)
  def_through :lim1pr, :has_many, -> { order(:id).limit(1) }, limits_per_record: true
  def_through :lim2pr, :has_many, -> { order(:id).limit(2) }, limits_per_record: true
  def_through :off1lim1pr, :has_many, -> { order(:id).offset(1).limit(1) }, limits_per_record: true
end
def_through :one, :has_one, -> { order(:id) }
def_through :chosen, :belongs_to, -> { limit(1) }, foreign_key: :chosen_id, optional: true
names = Project.reflect_on_all_associations.map(&:name).grep(/_users$/)
kinds = %w[owner admin guest].product([0, 1])
(1..4).flat_map { |n| kinds.repeated_permutation(n).to_a }.each do |rows|
  next unless rows.any? { _1[1] == 0 }
  names.each do |n|
    AR.transaction do
      us = [User.create!, User.create!]; p = Project.create!
      ids = rows.map { |role, i| Membership.create!(project_id: p.id, user: us[i], role: role).id }; p.update!(chosen_id: ids.last)
      a = p.reload.public_send(n)
      read = Membership.where(id: a.pluck("memberships.id"), user_id: us[0].id).ids
      a.delete(us[0]); gone = ids - Membership.pluck(:id)
      puts [n, rows.map { |r, i| "#{r[0]}#{i}" }.join(","), read.uniq.sort.map { ids.index(_1) }.join(","), gone.sort.map { ids.index(_1) }.join(",")].join("|")
      raise ActiveRecord::Rollback
    end
  end
end
