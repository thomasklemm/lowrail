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
  end

  create_table :cpk_memberships, primary_key: [:project_id, :seq], force: true do |t|
    t.integer :project_id, null: false
    t.integer :seq, null: false
    t.integer :user_id
    t.string :role
  end
end

class User < ActiveRecord::Base; end

class CpkMembership < ActiveRecord::Base
  belongs_to :project
  belongs_to :user
end

class OrderedCpkMembership < ActiveRecord::Base
  self.table_name = "cpk_memberships"
  self.primary_key = [:project_id, :seq]
  default_scope { order(seq: :desc) }
  belongs_to :project
  belongs_to :user
end

class Project < ActiveRecord::Base
  has_one :latest_membership, -> { order(seq: :desc) }, class_name: "CpkMembership", limits_per_record: true
  has_many :latest_managers, -> { where(cpk_memberships: { role: %w[owner admin] }) }, through: :latest_membership, source: :user

  has_one :default_ordered_membership, class_name: "OrderedCpkMembership", limits_per_record: true
  has_many :default_ordered_managers, -> { where(cpk_memberships: { role: %w[owner admin] }) }, through: :default_ordered_membership, source: :user

  has_one :owner_ordered_membership, ->(_p) { order(seq: :desc) }, class_name: "CpkMembership", limits_per_record: true
  has_many :owner_ordered_managers, -> { where(cpk_memberships: { role: %w[owner admin] }) }, through: :owner_ordered_membership, source: :user
end

class DefaultLprProject < ActiveRecord::Base
  self.table_name = "projects"
  self.limits_per_record_by_default = true

  has_one :latest_membership, -> { order(seq: :desc) }, class_name: "CpkMembership", foreign_key: :project_id
  has_many :latest_managers, -> { where(cpk_memberships: { role: %w[owner admin] }) }, through: :latest_membership, source: :user
end

[
  ["has_one lpr:true + order lambda", Project, :latest_managers],
  ["has_one lpr:true + default_scope order", Project, :default_ordered_managers],
  ["has_one lpr:true + owner order lambda", Project, :owner_ordered_managers],
  ["has_one lpr_by_default + order lambda", DefaultLprProject, :latest_managers],
].each do |label, klass, assoc_name|
  ActiveRecord::Base.transaction do
    u = User.create!(name: "alice")
    p = klass.create!(name: "p")
    CpkMembership.create!(project_id: p.id, seq: 1, user: u, role: "owner")
    CpkMembership.create!(project_id: p.id, seq: 2, user: u, role: "guest")

    assoc = p.reload.public_send(assoc_name)
    read = assoc.pluck("cpk_memberships.role")
    assoc.delete(u)
    left = CpkMembership.order(:seq).pluck(:seq, :role)
    puts format("%-40s read=%-6s left=%s", label, read.inspect, left.inspect)
    raise ActiveRecord::Rollback
  end
end
