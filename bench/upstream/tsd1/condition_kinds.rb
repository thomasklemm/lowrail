# Which join-table conditions choose the join rows that delete removes: outside row must survive.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
C = ActiveRecord::Base.connection
C.create_table(:projects) { |t| t.string :name }; C.create_table(:users) { |t| t.string :name }
C.create_table(:memberships) { |t| t.integer :project_id; t.integer :user_id; t.integer :role }
class User < ActiveRecord::Base; end
class Membership < ActiveRecord::Base; belongs_to :user; end
S = {
  equality: -> { where(memberships: { role: 1 }) }, list: -> { where(memberships: { role: [1, 2] }) }, list_nil: -> { where(memberships: { role: [1, nil] }) },
  range: -> { where(memberships: { role: 1..2 }) }, not_eq: -> { where.not(memberships: { role: 3 }) }, not_in: -> { where.not(memberships: { role: [3, 4] }) },
  or: -> { where(memberships: { role: 1 }).or(where(memberships: { role: 2 })) }, sql: -> { where("memberships.role < 3") }, subquery: -> { where(memberships: { role: Membership.where(role: 1).select(:role) }) }
}
class Project < ActiveRecord::Base
  has_many :memberships
  S.each { |n, s| has_many :"u_#{n}", s, through: :memberships, source: :user }
end
puts "Active Record #{ActiveRecord.version}"
S.each_key do |n|
  pr = Project.create!; u = User.create!
  a = pr.memberships.create!(user: u, role: 1); b = pr.memberships.create!(user: u, role: 3)
  r = begin pr.public_send(:"u_#{n}").delete(u); Membership.where(project_id: pr.id).pluck(:role); rescue => e; e.class; end
  puts "%-9s left=%-8s %s" % [n, r.inspect, r == [3] ? "ok" : "WRONG"]
end
