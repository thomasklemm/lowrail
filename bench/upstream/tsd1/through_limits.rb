# removal through limited or singular join associations, without limits_per_record unless named lpr
require "active_record"; AR = ActiveRecord::Base
AR.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users); create_table(:projects); create_table(:memberships) { |t| t.integer :project_id, :user_id; t.string :role } }
class User < AR; end
class Membership < AR; belongs_to :user; end
NEW = AR.respond_to?(:limits_per_record_by_default)
class Project < AR
  { lim: -> { order(:id).limit(1) }, off: -> { order(:id).offset(1).limit(1) } }.each do |n, s|
    has_many :"#{n}_rows", s, class_name: "Membership"
    has_many :"#{n}lpr_rows", s, class_name: "Membership", **(NEW ? { limits_per_record: true } : {})
  end
  has_one :one_rows, -> { order(:id) }, class_name: "Membership"
  %w[lim off limlpr offlpr one].each { |n| has_many :"#{n}_users", -> { where(memberships: { role: %w[admin guest] }) }, through: :"#{n}_rows", source: :user }
end
u = User.create!; p1 = Project.create!; %w[owner admin guest].each { |r| Membership.create!(project_id: p1.id, user: u, role: r) }
%w[lim off limlpr offlpr one].each { |n| AR.transaction { a = p1.reload.public_send("#{n}_users"); read = a.pluck("memberships.role").join(","); a.delete(u); puts "#{n}: read=#{read} left=#{Membership.order(:id).pluck(:role).join(",")}"; raise ActiveRecord::Rollback } }
