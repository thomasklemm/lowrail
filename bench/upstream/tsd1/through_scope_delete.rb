require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose=false
ActiveRecord::Schema.define{ create_table(:users){|t| t.string :name }; create_table(:projects){|t| t.string :name }; create_table(:memberships){|t| t.integer :user_id; t.integer :project_id; t.string :role } }
AB=ActiveRecord::Base
class User<AB; end
class Membership<AB; belongs_to :user; belongs_to :project; end
class Project<AB; has_many :memberships
 has_many :users, through: :memberships
 {array: ->{where(memberships: {role: %w[owner admin]})}, one: ->{where(memberships: {role: "owner"})}, one_el: ->{where(memberships: {role: ["owner"]})}, range: ->{where(memberships: {role: "a".."p"})}, not: ->{where.not(memberships: {role: "guest"})}, sql: ->{where("memberships.role <> 'guest'")}}.each{|n,s|
  [nil,:destroy,:delete_all].each{|d| has_many :"#{n}_#{d}", s, through: :memberships, source: :user, **(d ? {dependent: d} : {}) } }
end
%i[array one one_el range not sql].each{|n| [nil,:destroy,:delete_all].each{|d|
 {delete:->(as,u){as.delete(u)},destroy:->(as,u){as.destroy(u)},assign:->(as,u){as.replace([])},clear:->(as,u){as.clear},delete_all:->(as,u){as.delete_all}}.each{|on,o|
  Membership.delete_all; User.delete_all; Project.delete_all
  u=User.create!(name:"u"); pr=Project.create!(name:"p"); %w[owner guest].each{|r| Membership.create!(user:u,project:pr,role:r)}
  r=begin; o.(pr.public_send(:"#{n}_#{d}"),u); Membership.order(:id).pluck(:role); rescue => e; "#{e.class}: #{e.message[0,80]}"; end
  puts "#{n} dep=#{d.inspect} #{on}: left=#{r.inspect}" } } }
