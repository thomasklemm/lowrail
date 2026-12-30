# Changes to collections of new and saved owners, with scopes and counter caches. Prints the outcome and the rows left.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:projects) { |t| t.string :name; t.integer :members_count, default: 0; t.integer :notes_count, default: 0 }
  create_table(:people) { |t| t.string :name; t.string :kind; t.integer :members_count, default: 0; t.integer :sponsor_project_id }
  create_table(:members) { |t| t.integer :project_id; t.integer :person_id; t.string :role; t.integer :level; t.boolean :active; t.string :owner_type; t.integer :owner_id }
  create_table(:notes) { |t| t.integer :project_id; t.string :subject_type; t.integer :subject_id; t.string :body; t.integer :rank }
end
class Person < ActiveRecord::Base
  has_many :members
  has_many :notes, as: :subject
end
class Member < ActiveRecord::Base
  belongs_to :project, counter_cache: true, optional: true
  belongs_to :person, optional: true
end
class Note < ActiveRecord::Base
  belongs_to :project, counter_cache: true, optional: true
  belongs_to :subject, polymorphic: true, optional: true
end
JOIN = {
  plain: nil, eq: -> { where(members: { role: "admin" }) }, list: -> { where(members: { role: %w[admin owner] }) },
  one_list: -> { where(members: { role: %w[admin] }) }, null: -> { where(members: { role: nil }) }, null_list: -> { where(members: { role: [nil, "admin"] }) },
  range: -> { where(members: { level: 1..2 }) }, bool: -> { where(members: { active: true }) },
  target: -> { where(kind: "human") }, target_list: -> { where(kind: %w[human bot]) },
  two: -> { where(members: { role: "admin", level: 1 }) }, join_not: -> { where.not(members: { role: "guest" }) },
  sql: -> { where("members.role = 'admin'") }, or: -> { where(members: { role: "admin" }).or(where(members: { role: "owner" })) },
  ordered: -> { order("members.level") }, distinct: -> { distinct },
}
THROUGH = { plain: nil, eq: -> { where(role: "admin") }, list: -> { where(role: %w[admin owner]) }, null: -> { where(role: nil) }, order: -> { order(:level) }, not: -> { where.not(role: "guest") }, range: -> { where(level: 1..2) }, dependent: :destroy }
HM = { plain: nil, eq: -> { where(body: "a") }, list: -> { where(body: %w[a b]) }, null: -> { where(body: nil) }, range: -> { where(rank: 1..2) }, limit: -> { limit(1) }, order: -> { order(:rank) } }
class Project < ActiveRecord::Base
  has_many :members
  THROUGH.each { |n, s| s.is_a?(Proc) ? has_many(:"m_#{n}", s, class_name: "Member") : has_many(:"m_#{n}", class_name: "Member", **(n == :dependent ? { dependent: s } : {})) }
  JOIN.each { |n, s| has_many :"j_#{n}", s, through: :members, source: :person }
  THROUGH.each_key { |n| has_many :"t_#{n}", through: :"m_#{n}", source: :person }
  has_many :d_destroy, through: :members, source: :person, dependent: :destroy
  has_many :d_nullify, through: :members, source: :person, dependent: :nullify
  [nil, :destroy, :delete_all, :nullify].each { |d| HM.each { |n, s| has_many :"n_#{n}_#{d || "none"}", s, class_name: "Note", **(d ? { dependent: d } : {}) } }
  has_many :note_people, through: :n_plain_none, source: :subject, source_type: "Person"
  has_one :first_member, -> { order(:level) }, class_name: "Member"
  has_one :sponsor, class_name: "Person", foreign_key: :sponsor_project_id
  has_one :lead, -> { where(members: { role: %w[admin owner] }) }, through: :first_member, source: :person
end
ROLES = [["admin", 1, true], ["owner", 2, true], ["guest", 3, false], [nil, nil, nil]]
def reset
  [Project, Person, Member, Note].each(&:delete_all); ActiveRecord::Base.connection.execute("DELETE FROM sqlite_sequence")
  $ann, $bob = Person.create!(name: "ann", kind: "human"), Person.create!(name: "bob", kind: "bot")
  $p = Project.create!(name: "p")
  ROLES.each { |r, l, a| [$ann, $bob].each { |x| Member.create!(project_id: $p.id, person_id: x.id, role: r, level: l, active: a) } }
  ["a", "b", nil, "c"].each_with_index { |b, i| Note.create!(project_id: $p.id, body: b, rank: i, subject: i.even? ? $ann : $bob) }
  $p = Project.find($p.id)
end
def dump
  [Project.order(:id).pluck(:name, :members_count, :notes_count), Person.order(:id).pluck(:name, :kind, :sponsor_project_id),
   Member.order(:id).pluck(:project_id, :person_id, :role, :level, :active), Note.order(:id).pluck(:project_id, :subject_id, :body, :rank)].inspect
end
item = ->(a, o) { a.klass == Person ? $ann : (o.association(a.name).scope.first || Note.where(body: "a").first || Member.first) }
OPS = {
  delete: ->(o, a) { o.public_send(a.name).delete(item[a, o]) }, delete_loaded: ->(o, a) { c = o.public_send(a.name); c.load; c.delete(item[a, o]) },
  destroy: ->(o, a) { o.public_send(a.name).destroy(item[a, o]) }, clear: ->(o, a) { o.public_send(a.name).clear },
  delete_all: ->(o, a) { o.public_send(a.name).delete_all }, destroy_all: ->(o, a) { o.public_send(a.name).destroy_all },
  assign: ->(o, a) { o.public_send(:"#{a.name}=", [item[a, o]]); o.save! }, assign_empty: ->(o, a) { o.public_send(:"#{a.name}=", []); o.save! },
  assign_new: ->(o, a) { o.public_send(:"#{a.name}=", [a.klass.new]); o.save! },
  ids: ->(o, a) { o.public_send(:"#{a.name.to_s.singularize}_ids=", [item[a, o].id]); o.save! },
  push: ->(o, a) { o.public_send(a.name) << item[a, o]; o.save! }, push_twice: ->(o, a) { o.public_send(a.name).push(item[a, o], item[a, o]); o.save! },
  build: ->(o, a) { o.public_send(a.name).build; o.save! }, create: ->(o, a) { o.public_send(a.name).create! },
  build_then_delete: ->(o, a) { r = o.public_send(a.name).build; o.public_send(a.name).delete(r); o.save! },
  build_then_clear: ->(o, a) { o.public_send(a.name).build; o.public_send(a.name).clear; o.save! },
  build_then_assign: ->(o, a) { o.public_send(a.name).build; o.public_send(:"#{a.name}=", [item[a, o]]); o.save! },
  through_build_then_assign: ->(o, a) { o.members.build(person: $bob, role: "admin", level: 1); o.public_send(:"#{a.name}=", [item[a, o]]); o.save! },
  through_build_then_clear: ->(o, a) { o.members.build(person: $ann, role: "admin", level: 1); o.public_send(a.name).delete($ann); o.save! },
  first_or_create: ->(o, a) { o.public_send(a.name).where(a.klass == Person ? { name: "new" } : { rank: 9 }).first_or_create! },
  read: ->(o, a) { [o.public_send(a.name).to_a.map(&:id), o.public_send(a.name).count, o.public_send(a.name).exists?] },
  dup_assign: ->(o, a) { d = o.dup; d.public_send(:"#{a.name}=", [item[a, o]]); d.save! },
  destroy_owner: ->(o, a) { o.destroy },
}
Project.reflect_on_all_associations(:has_many).each do |a|
  %i[saved new].each do |state|
    OPS.each do |name, op|
      reset
      owner = state == :new ? Project.new(name: "new") : $p
      out = begin r = op.(owner, a); name == :read ? r.inspect : "ok"; rescue => e; "#{e.class}: #{e.message.lines.first.strip[0, 110]}" end
      puts "#{a.name} | #{state} | #{name} | #{out} | #{dump} | mem #{[owner.members_count, owner.notes_count]}"
    end
  end
end
one = { set: ->(o, n) { o.public_send(:"#{n}=", $bob); o.save! }, nil: ->(o, n) { o.public_send(:"#{n}=", nil); o.save! }, build: ->(o, n) { o.public_send(:"build_#{n}"); o.save! }, create: ->(o, n) { o.public_send(:"create_#{n}") }, read: ->(o, n) { o.public_send(n) } }
%i[sponsor lead].each { |n| %i[saved new].each { |state| one.each { |name, op| reset; owner = state == :new ? Project.new(name: "new") : $p
  out = begin r = op.(owner, n); name == :read ? r.inspect : "ok"; rescue => e; "#{e.class}: #{e.message.lines.first.strip[0, 110]}" end
  puts "#{n} | #{state} | #{name} | #{out} | #{dump}" } } }
