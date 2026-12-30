# frozen_string_literal: true

require "active_record"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false

ActiveRecord::Schema.define do
  create_table :users, force: true do |t|
    t.string :name
  end

  create_table :projects, force: true do |t|
    t.string :name
    t.string :chosen_tag
  end

  create_table :memberships, force: true do |t|
    t.integer :user_id
    t.string :tag
    t.string :role
  end
end

class User < ActiveRecord::Base; end

class Membership < ActiveRecord::Base
  belongs_to :user
end

class DefaultLprProject < ActiveRecord::Base
  self.table_name = "projects"
  self.limits_per_record_by_default = true

  belongs_to :chosen_membership, -> { order(id: :desc).limit(1) },
    class_name: "Membership", foreign_key: :chosen_tag, primary_key: :tag, optional: true
  has_many :chosen_managers, -> { where(memberships: { role: %w[owner admin] }) },
    through: :chosen_membership, source: :user
end

ActiveRecord::Base.transaction do
  u = User.create!(name: "alice")
  p = DefaultLprProject.create!(name: "p", chosen_tag: "x")
  m1 = Membership.create!(user: u, tag: "x", role: "owner")
  m2 = Membership.create!(user: u, tag: "x", role: "guest")

  assoc = p.reload.chosen_managers
  read = assoc.pluck("memberships.role")
  sqls = []
  cb = ->(*args) { d = args.last; sqls << d[:sql] if d[:sql].start_with?("DELETE") }
  ActiveSupport::Notifications.subscribed(cb, "sql.active_record") do
    assoc.delete(u)
  end
  left = Membership.order(:id).pluck(:id, :role)
  puts "belongs_to non-unique pk + limit(1) + lpr_by_default:"
  puts "  chosen_membership = [#{p.reload.chosen_membership&.id}, #{p.reload.chosen_membership&.role.inspect}]"
  puts "  read = #{read.inspect}"
  puts "  left = #{left.inspect} (m1=#{m1.id}, m2=#{m2.id})"
  puts "  sql  = #{sqls.first}"
  raise ActiveRecord::Rollback
end
