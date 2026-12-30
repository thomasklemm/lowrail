require 'active_record'
AR = ActiveRecord::Base
AR.establish_connection(ARGV.first == 'pg' ? { adapter: 'postgresql', database: 'lowrail_tsd1' } : { adapter: 'sqlite3', database: ':memory:' })
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:users, force:true) { |t| t.string :name }
  create_table(:projects, force:true) {}
  create_table(:memberships, force:true) do |t|
    t.integer :project_id, :user_id
    t.string :role
    t.boolean :enabled, default:true
  end
end
class Membership < AR
  belongs_to :user
  belongs_to :project
end
class User < AR
  has_many :memberships
end
class Project < AR
  has_many :memberships
  has_many :users, through: :memberships
  has_many :selected, -> { where(memberships:{role:%w[1 2]}) }, through: :memberships, source: :user
  has_many :floats, -> { where(memberships:{role:[1.0,2.0]}) }, through: :memberships, source: :user
  has_many :nested, -> {
    role = Membership.arel_table[:role]
    where(role.in([1,2]).and(role.in([1.0,2.0])))
  }, through: :memberships, source: :user
end
load ENV['ALT'] if ENV['ALT']
u=User.create!(name:'u'); p=Project.create!
%w[1 2 1.0 2.0].each { |r| Membership.create!(user:u,project:p,role:r) }
%i[users selected nested floats].each do |key|
  [nil,false,true].each do |all|
    next if all.nil? != (key == :nested)
    %i[delete destroy clear delete_all destroy_all assign ids].each do |op|
      AR.transaction do
        p.reload
        scope=p.memberships.where(role:[1,2])
        scope=scope.where(role:[1.0,2.0]) unless key==:floats
        a=p.public_send(key)
        read=all.nil? ? a.pluck('memberships.role') : scope.pluck(:role) & a.pluck('memberships.role')
        run=-> {
          case op
          when :assign then p.public_send("#{key}=",[])
          when :ids then p.public_send("#{key.to_s.singularize}_ids=",[])
          when :delete,:destroy then a.public_send(op,u)
          else a.public_send(op)
          end
        }
        sql=[]
        cb=->(*args){d=args.last; sql << [d[:sql],d[:binds].map(&:value_for_database)] if d[:sql].start_with?('DELETE')}
        ActiveSupport::Notifications.subscribed(cb,'sql.active_record') do
          all.nil? ? run.call : scope.scoping(all_queries:all,&run)
        end
        left = Membership.order(:id).pluck(:role)
        puts "#{key} #{all.inspect} #{op} read=#{read.inspect} left=#{left.inspect}"
        puts [all.nil? ? a.to_sql : scope.to_sql,sql.inspect] if ENV['SHOW'] && op==:delete
        raise ActiveRecord::Rollback
      end
    end
  end
end
