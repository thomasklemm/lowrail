require 'active_record'
AR = ActiveRecord::Base
AR.establish_connection(ARGV.first == 'pg' ? {adapter: 'postgresql', database: 'lowrail_tsd1'} : {adapter:'sqlite3',database:':memory:'})
ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define do
  create_table(:users,force:true)
  create_table(:projects,force:true){ |t| t.integer :chosen_id }
  create_table(:memberships,force:true) do |t|
    t.integer :project_id,:user_id
    t.string :type,:role,:tag
    t.boolean :disabled
  end
end
NEW=AR.respond_to?(:limits_per_record_by_default)
AR.limits_per_record_by_default = true if NEW && ENV['GLOBAL']
class Membership < AR
  belongs_to :user
  belongs_to :project
end
class Owner < Membership; end
class Admin < Membership; end
class Guest < Membership; end
class User < AR
  has_many :memberships
end
class Project < AR
  self.limits_per_record_by_default = true if NEW && ENV['MODEL']
  has_many :memberships
  has_many :always, class_name:'Membership', **(NEW ? {limits_per_record:true} : {})
  has_many :never, class_name:'Membership', **(NEW ? {limits_per_record:false} : {})
  has_many :second, ->{order(:id).offset(1).limit(1)}, class_name:'Membership'
  has_many :rest, ->{order(:id).offset(1)}, class_name:'Membership'
  has_many :first, ->{order(:id).limit(1)}, class_name:'Membership'
  has_one :top, ->{order(:id)}, class_name:'Membership'
  belongs_to :chosen, class_name:'Membership'
  %i[memberships always never first second rest top chosen].each do |via|
    has_many :"#{via}_users", -> {where(memberships:{role:%w[admin guest]})}, through:via, source: :user
  end
  %i[rest second].each do |via|
    has_many :"#{via}_double", -> {where(memberships:{role:%w[admin guest]}).where(memberships:{role:%w[owner admin]})}, through:via, source: :user
    has_many :"#{via}_sti", -> {where(memberships:{type:%w[Admin Guest]}).where.not(memberships:{disabled:true})}, through:via, source: :user
    has_many :"#{via}_read_limit", -> {where(memberships:{type:%w[Admin Guest]}).limit(1)}, through:via, source: :user
    has_many :"#{via}_double_limit", -> {where(memberships:{role:%w[admin guest]}).where(memberships:{role:%w[owner admin]}).limit(1)}, through:via, source: :user
  end
end
load ENV['ALT'] if ENV['ALT']
u=User.create!; p=Project.create!
%w[owner admin guest].each_with_index do |role,i|
  role='admin' if ENV['TWICE'] && i==2
  Membership.create!(project:p,user:u,role:role,tag:%w[O A G][i],type:role.capitalize,disabled:i==2)
end
p.update!(chosen_id:Membership.first.id)
Project.reflect_on_all_associations(:has_many).select{|r|r.options[:through]}.map(&:name).each do |key|
  (ENV['ALL'] ? %i[delete destroy clear delete_all destroy_all assign ids] : [:delete]).each do |op|
    AR.transaction do
      a=p.reload.public_send(key)
      read=a.pluck('memberships.tag').join
      trace=[]
      cb=->(*args){d=args.last; trace << [d[:sql],d[:binds].map(&:value_for_database)] if d[:sql].start_with?('DELETE')}
      ActiveSupport::Notifications.subscribed(cb,'sql.active_record') do
        case op
        when :assign then p.public_send("#{key}=",[])
        when :ids then p.public_send("#{key.to_s.singularize}_ids=",[])
        when :delete,:destroy then a.public_send(op,u)
        else a.public_send(op)
        end
      end
      puts "#{key} #{op} read=#{read} left=#{Membership.order(:id).pluck(:tag).join}"
      puts [a.to_sql,trace.inspect] if ENV['SHOW'] && op==:delete
      raise ActiveRecord::Rollback
    end
  rescue => e
    puts "#{key} #{op} #{e.class} #{e.message.lines.first.strip}"
  end
end
