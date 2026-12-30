require 'active_record'
require 'json'
require 'securerandom'
PG_TEST = ARGV[0] == 'pg'
AR = ActiveRecord::Base
AR.establish_connection(PG_TEST ? { adapter: 'postgresql', database: 'lowrail_tsd1' } : { adapter: 'sqlite3', database: ':memory:' })
ActiveRecord::Encryption.configure(primary_key: SecureRandom.hex(32), deterministic_key: SecureRandom.hex(32), key_derivation_salt: SecureRandom.hex(32))
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:users, force: true) { |t| t.string :name }
  create_table(:projects, force: true) { |t| t.string :name }
  create_table(:memberships, force: true) do |t|
    t.integer :project_id, :user_id, :level, :kind
    t.string :type, :role, :tag, :user_type, :code, :normalized
    t.text :payload, :secret, :list
    t.date :starts_on
    t.datetime :at
    t.time :clock
    t.decimal :weight, precision: 8, scale: 2
    t.string :labels, array: true if PG_TEST
  end
  create_table(:connections, force: true, primary_key: %i[project_id tag]) { |t| t.integer :project_id, :user_id; t.string :tag, :role }
  create_table(:permissions, force: true, id: false) { |t| t.integer :project_id, :user_id; t.string :tag, :role }
  create_table(:nodes, force: true) { |t| t.integer :parent_id, :child_id; t.string :tag, :role }
end
class User < AR
  has_many :memberships
end
class Prefix < ActiveRecord::Type::String
  def serialize(value)
    value && "!#{value}"
  end
end
class Membership < AR
  belongs_to :project
  belongs_to :user
  belongs_to :participant, polymorphic: true, foreign_key: :user_id, foreign_type: :user_type
  enum :kind, { owner: 1, admin: 2, guest: 3 }
  serialize :payload, coder: JSON, type: Hash
  serialize :list, coder: JSON, type: Array
  encrypts :secret, deterministic: true
  attribute :code, Prefix.new
  normalizes :normalized, with: ->(v) { v.strip.downcase.presence }
end
class Staff < Membership; end
class Senior < Staff; end
class Outsider < Membership; end
class Connection < AR
  self.primary_key = [:project_id, :tag]
  belongs_to :project
  belongs_to :user
end
class Permission < AR; end
class Node < AR
  has_many :links, class_name: 'Node', foreign_key: :parent_id
  belongs_to :child, class_name: 'Node'
  has_many :friends, -> { where(links_friends: {role: %w[owner admin]}) }, through: :links, source: :child
  has_many :active_friends, -> { where(role: %w[active pending]) }, through: :links, source: :child
end
class Project < AR
  has_many :memberships
  has_many :staff_rows, class_name: 'Staff'
  has_many :allowed_rows, -> { where(level: [1, 3]) }, class_name: 'Membership'
  has_many :managing_rows, -> { where(role: %w[owner admin]) }, class_name: 'Membership'
  has_many :connections
  has_and_belongs_to_many :members, -> { where(permissions: { role: %w[owner admin] }) }, class_name: 'User', join_table: :permissions
  has_many :first_rows, -> { order(:id).limit(1) }, class_name: 'Membership', **(respond_to?(:limits_per_record_by_default) ? { limits_per_record: true } : {})
end
class Roles < Array; end
class MyRole < String; end
class Input
  def initialize(value) = @value = value
  def id = @value
end
LEVELS = %w[owner admin guest] + [nil]
DATES = (1..3).map { |i| Date.new(2026,1,i) }
TIMES = (1..3).map { |i| Time.utc(2026,1,i,i,15,20,123456) }
CLOCKS = (1..3).map { |i| Time.utc(2000,1,1,i,3,4) }
LABELS = [%w[a b], %w[c d], %w[e f]]
u = User.create!(name: 'U')
p = Project.create!(name: 'P')
other = Project.create!(name: 'Q')
root = Node.create!(tag: 'root'); leaf = Node.create!(tag: 'leaf', role: 'active')
LEVELS.each_with_index do |r,i|
  attrs = {project_id: p.id, user_id: u.id, role: r, tag: 'OAGN'[i]}
  Permission.create!(attrs)
  Connection.create!(attrs)
  Node.create!(parent_id: root.id, child: leaf, role: r, tag: attrs[:tag])
  Membership.create!(attrs.merge(type: %w[Staff Outsider Senior Staff][i], user_type: (i == 1 ? 'Project' : 'User'), level: r && i+1, weight: r && "#{i+1}.11", kind: r, starts_on: DATES[i], at: TIMES[i], clock: CLOCKS[i], secret: r, code: r, normalized: r, payload: r && {'r'=>r}, list: LABELS[i], **(PG_TEST ? {labels: LABELS[i]} : {})))
end
Membership.create!(project: other, user: u, tag: 'X', role: 'owner')
conditions = {
  managers: -> { where(memberships: { role: ['owner', 'admin'] }) },
  one: -> { where(memberships: {role: ['owner']}) },
  empty: -> { where(memberships: {role: []}) },
  dupes: -> { where(memberships: {role: %w[owner owner]}) },
  mixed_nil: -> { where(memberships: {role: ['owner', 'admin', nil]}) },
  only_nil: -> { where(memberships: {role: [nil]}) },
  subquery: -> { where(memberships: {role: Membership.where(level: [1,2]).select(:role)}) },
  subquery_id: -> { where(memberships: {id: Membership.where(level: [1,2])}) },
  eq_in: -> { where(memberships: {role: 'owner'}).where(memberships: {role: %w[owner admin]}) },
  in_eq: -> { where(memberships: {role: %w[owner admin]}).where(memberships: {role: 'owner'}) },
  double_in: -> { where(memberships: {role: %w[owner guest]}).where(memberships: {role: %w[owner admin]}) },
  disjoint: -> { where(memberships: {role: 'owner'}).where(memberships: {role: %w[guest admin]}) },
  via_or: -> { where(memberships: {role: 'owner'}).or(where(memberships: {role: 'admin'})) },
  via_and: -> { where(memberships: {role: 'owner'}).and(where(memberships: {role: %w[owner admin]})) },
  via_and2: -> { where(memberships: {level: [1,3]}).and(where(memberships: {role: %w[owner admin]})) },
  via_rewhere: -> { where(memberships: {role: 'owner'}).rewhere(memberships: {role: %w[owner admin]}) },
  via_merge: -> { where(memberships: {role: 'owner'}).merge(Membership.where(role: %w[owner admin])) },
  integer: -> { where(memberships: {level: ['1',2]}) },
  decimal: -> { where(memberships: {weight: ['1.11',BigDecimal('2.11')]}) },
  enum: -> { where(memberships: {kind: [:owner, :admin]}) },
  serialized: -> { where(memberships: {payload: [{'r'=>'owner'}, {'r'=>'admin'}]}) },
  serialized_eq: -> { where(memberships: {list: LABELS.first}) },
  date: -> { where(memberships: {starts_on: [DATES.first, '2026-01-02']}) },
  time: -> { where(memberships: {clock: CLOCKS.first(2)}) },
  timestamp: -> { where(memberships: {at: TIMES.first(2)}) },
  deterministic: -> { where(memberships: {secret: %w[owner admin]}) },
  prefix: -> { where(memberships: {code: %w[owner admin]}) },
  normalized: -> { where(memberships: {normalized: [' OWNER ', 'Admin']}) },
  blank: -> { where(memberships: {normalized: [' OWNER ', 'Admin', ' ']}) },
  subclasses: -> { where(memberships: {role: Roles[MyRole.new('owner').freeze, 'admin'.freeze].freeze}) },
  duck: -> { where(memberships: {role: [Input.new('owner'), Input.new('admin')]}) },
  sti_type: -> { where(memberships: {type: %w[Staff Senior]}) },
  through_only: nil,
  limits: nil,
  composite: -> { where(connections: {role: %w[owner admin]}) }
}
%i[nullify poly sti through_both limits_in].each { |k| conditions[k] = conditions[:managers] }
if PG_TEST
  conditions[:pg_eq] = -> { where(memberships: {labels: LABELS.first}) }
  conditions[:pg_in] = -> { where(Membership.arel_table[:labels].in(LABELS.first(2))) }
  conditions[:pg_sub] = -> { where(memberships: {labels: Membership.where(level: [1,2]).select(:labels)}) }
end
via = {through_only: :managing_rows, through_both: :allowed_rows, sti: :staff_rows, composite: :connections, limits: :first_rows, limits_in: :first_rows}
conditions.each do |k, cond|
  opts = {through: via.fetch(k, :memberships), source: :user}
  opts[:dependent] = :nullify if k == :nullify
  opts.merge!(source: :participant, source_type: 'User') if k == :poly
  Project.has_many(k, cond, **opts)
end
if ENV['ALT']
  load ENV['ALT']
end
(conditions.keys + [:members, :friends, :active_friends]).each do |name|
  next if ENV['ONLY'] && !name.to_s.match?(Regexp.new(ENV['ONLY']))
  model = {composite: Connection, members: Permission, friends: Node, active_friends: Node}.fetch(name,Membership)
  base, target = model == Node ? [root, leaf] : [p,u]
  key = model == Node ? :child_id : :user_id
  assoc = base.reload.public_send(name)
  begin
    sql = assoc.to_sql
    tags = assoc.pluck("#{model == Node ? "links_#{name}" : model.table_name}.tag").sort.join
    puts "#{name} read=#{tags}"
    if ENV['VERBOSE']
      puts sql
      h = assoc.scope.where_clause.to_h(model.table_name)
      puts "attrs=#{h}"
    end
  rescue => ex
    puts "#{name} read_error=#{ex.class} #{ex.message.lines.first.chomp}"
    puts sql if ENV['VERBOSE']
  end
  %w[delete destroy = _ids= clear delete_all destroy_all].each do |op|
    AR.transaction do
      owner = base.reload
      a = owner.public_send(name)
      ret = case op
      when '=' then owner.public_send("#{name}=", [])
      when '_ids=' then owner.public_send("#{name.to_s.singularize}_ids=", [])
      when 'delete', 'destroy' then a.public_send(op, target)
      else a.public_send(op)
      end
      outs = model.where(tag: %w[O A G N X]).order(:tag).pluck(:tag, key).map { |tag,id| id ? tag : tag.downcase }.join
      value = case ret
      when Array then "Array:#{ret.length}"
      when Numeric then ret
      else ret.equal?(a) ? 'self' : ret.class.name
      end
      puts "#{name} #{op} left=#{outs} ret=#{value}"
      raise ActiveRecord::Rollback
    end
  rescue => ex
    puts "#{name} #{op} error=#{ex.class} #{ex.message.lines.first.chomp}"
    warn ex.backtrace.first(3) if ENV['VERBOSE']
  end
end
