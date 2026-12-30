require 'active_record'
AR = ActiveRecord::Base
AR.establish_connection(ARGV.first == 'pg' ? { adapter: 'postgresql', database: 'lowrail_tsd1' } : { adapter: 'sqlite3', database: ':memory:' })
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:users, force:true) { |t| t.string :name }
  create_table(:projects, force:true) {}
  create_table(:memberships, force:true) do |t|
    t.integer :project_id, :user_id
    t.string :role, :type
    t.boolean :enabled, default: true
  end
end
class Membership < AR
  belongs_to :user
  belongs_to :project
end
class Staff < Membership; end
class Other < Membership; end
class User < AR
  has_many :memberships
end
class Project < AR
  has_many :memberships
  has_many :second_rows, -> {order(:id).offset(1).limit(1)}, class_name:'Membership', **(respond_to?(:limits_per_record_by_default) ? {limits_per_record:true} : {})
  has_many :filtered, -> {where(memberships:{role:%w[admin guest]})}, through: :second_rows, source: :user
  has_many :filtered_sti, -> {where(memberships:{type:%w[Other External]})}, through: :second_rows, source: :user
  has_many :enabled_users, -> {where(User.arel_table[:name].eq('u').and(Membership.arel_table[:enabled]))}, through: :memberships, source: :user
  has_many :nested, -> {where(User.arel_table[:name].eq('u').and(Membership.arel_table[:role].in(%w[admin guest]).and(Membership.arel_table[:enabled])))}, through: :memberships, source: :user
end
load ENV['ALT'] if ENV['ALT']
u = User.create!(name:'u')
p = Project.create!
%w[owner admin guest].each_with_index { |role,i| Membership.create!(project:p,user:u,role:role,type:i.zero? ? 'Staff' : 'Other') }
%i[filtered filtered_sti enabled_users nested].each do |name|
  %i[delete destroy clear delete_all destroy_all assign ids].each do |op|
    AR.transaction do
      assoc = p.reload.public_send(name)
      begin
        read = assoc.pluck('memberships.role').join(',')
        case op
        when :assign then p.public_send("#{name}=",[])
        when :ids then p.public_send("#{name.to_s.singularize}_ids=",[])
        when :delete, :destroy then assoc.public_send(op,u)
        else assoc.public_send(op)
        end
        msg = "left=#{Membership.order(:id).pluck(:role).join(',')}"
      rescue => ex
        msg = "#{ex.class} #{ex.message.lines.first.strip}"
        puts ex.backtrace.first(8) if ENV['TRACE'] && op == :delete
      end
      puts "#{name} #{op} read=#{read} #{msg}"
      raise ActiveRecord::Rollback
    end
  end
end
