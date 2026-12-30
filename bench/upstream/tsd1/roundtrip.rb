require 'active_record'
require 'json'
AR = ActiveRecord::Base
PG_MODE = ARGV.first == 'pg'
AR.establish_connection((PG_MODE ? {adapter:'postgresql',database:'lowrail_tsd1'} : {adapter:'sqlite3',database:':memory:'}).merge(prepared_statements:ENV['PREP']!='0'))
ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define do
  create_table(:users,force:true) { |t| t.string :name }
  create_table(:projects,force:true) { |t| t.string :name }
  create_table(:memberships,force:true) do |t|
    t.integer :project_id, :user_id
    t.string :tag, :role, :grade
    t.text :payload
    t.string :labels, array:true if PG_MODE
  end
end
class User < AR
  has_many :memberships
end
class Membership < AR
  belongs_to :user
  belongs_to :project
  serialize :payload, coder: JSON, type: Array
end
class ScopedUser < AR
  self.table_name = 'users'
  has_many :memberships, foreign_key: :user_id
  class_attribute :scope_calls, default: 0
  default_scope do
    ScopedUser.scope_calls += 1
    where(memberships: {role: ScopedUser.scope_calls.odd? ? 'owner' : 'guest'})
  end
end
class ScopedMembership < AR
  self.table_name = 'memberships'
  belongs_to :scoped_user, class_name:'ScopedUser', foreign_key: :user_id
end
class Token < String
  def id = 'guest'
end
class Wrapper < String
  def id = Token.new(self)
end
class Project < AR
  has_many :memberships
  has_many :scoped_memberships, class_name:'ScopedMembership'
  has_many :dynamic, through: :scoped_memberships, source: :scoped_user
  has_many :split, through: :memberships, source: :user, disable_joins:true
  has_many :managers, -> { where(memberships:{role: %w[owner admin]}) }, through: :memberships, source: :user
  has_many :wrapped, -> { where(memberships:{role:[Wrapper.new('owner'),Wrapper.new('admin')]}) }, through: :memberships, source: :user
  has_many :selected, -> { where(memberships:{payload: Set[%w[a], %w[b c]]}) }, through: :memberships, source: :user
  has_many :one_list, -> { where(memberships:{payload: %w[a]}) }, through: :memberships, source: :user
  has_many :pg_one, -> { where(memberships:{labels: %w[a]}) }, through: :memberships, source: :user
  has_many :pg_ragged, -> { where(memberships:{labels: Set[%w[a], %w[b c]]}) }, through: :memberships, source: :user
  has_many :pg_arel, -> { where(Membership.arel_table[:labels].in([%w[a], %w[b c]])) }, through: :memberships, source: :user
  has_many :pg_regular, -> { where(memberships:{labels: Set[%w[a], %w[b]]}) }, through: :memberships, source: :user
  has_many :pg_empty, -> { where(memberships:{labels: Set.new}) }, through: :memberships, source: :user
  has_many :pg_strings, -> { where(memberships:{labels: Set['{a}', '{b,c}']}) }, through: :memberships, source: :user
end
load ENV['ALT'] if ENV['ALT']
u=User.create!(name:'u'); p=Project.create!
rows = [['O','owner',%w[a]],['A','admin',%w[b c]],['G','guest',%w[d]],['N','none',nil]]
rows = rows.first(2) if ENV['MATCH']
rows << ['T','two',[%w[a], %w[b]]] if ENV['MATRIX']
rows << ['E','empty',[]] if ENV['MATRIX']
rows.each do |tag,role,list|
  Membership.create!(project:p,user:u,tag:tag,role:role,payload:list,**(PG_MODE ? {labels:list} : {}))
end
keys=%i[managers selected one_list dynamic split wrapped]
keys += %i[pg_one pg_ragged pg_arel pg_regular pg_empty pg_strings] if PG_MODE
keys.each do |key|
  next if ENV['ONLY'] && !key.to_s.match?(Regexp.new(ENV['ONLY']))
  target=key==:dynamic ? ScopedUser.unscoped.first : u
  ScopedUser.scope_calls=0
  read=key==:split ? '-' : p.reload.public_send(key).pluck('memberships.tag').sort.join
  puts "READ #{p.public_send(key).to_sql}" if ENV['SHOW']
  (ENV['ALL'] ? %i[delete destroy clear delete_all destroy_all assign ids] : [:delete]).each do |op|
    sql=[]
    cb=->(*args) { d=args.last; sql << d[:sql] if d[:sql].match?(/\A(SELECT|DELETE|UPDATE)/) }
    p.reload
    ScopedUser.scope_calls=0
    proxy=p.public_send(key)
    AR.transaction do
      ActiveSupport::Notifications.subscribed(cb,'sql.active_record') do
        if op==:assign then p.public_send("#{key}=",[])
        elsif op==:ids then p.public_send("#{key.to_s.singularize}_ids=",[])
        elsif [:delete,:destroy].include?(op) then proxy.public_send(op,target)
        else proxy.public_send(op)
        end
      end
      puts "#{key} #{op} read=#{read} left=#{Membership.order(:tag).pluck(:tag).join} queries=#{sql.size} calls=#{ScopedUser.scope_calls}"
      raise ActiveRecord::Rollback
    end
  rescue => e
    puts "#{key} #{op} read=#{read} ERR #{e.class}: #{e.message.lines.first.strip}"
  ensure
    puts sql if ENV['SHOW']
  end
rescue => e
  puts "#{key} READERR #{e.class}: #{e.message.lines.first.strip}"
end
