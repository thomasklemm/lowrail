# My own check of the top three leftovers of the limits audit
require "active_record"
require "active_record/encryption"
require "active_support/all"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Encryption.configure(primary_key: "a" * 32, deterministic_key: "b" * 32, key_derivation_salt: "c" * 32)
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:teams) { |t| t.string :name }; create_table(:users) { |t| t.string :name; t.string :type; t.string :phone, limit: 255 }
  create_table(:mems) { |t| t.integer :team_id, :user_id }; create_table(:lines) { |t| t.integer :team_id; t.string :name }
end
class User < ActiveRecord::Base; encrypts :phone; end
class Admin < User; end
class Mem < ActiveRecord::Base; belongs_to :user; belongs_to :team; end
class Line < ActiveRecord::Base; belongs_to :team; end
class Team < ActiveRecord::Base
  has_many :mems; has_many :users, through: :mems; has_many :lines; accepts_nested_attributes_for :lines
  cattr_accessor :probe
  validate { users.public_send(probe) if probe }
  after_create { mems.create!(user: User.first) }
end
puts "Active Record #{ActiveRecord.version}"
def attempt = (yield.inspect rescue "#{$!.class}: #{$!.message[0, 80]}")
User.create!(name: "Ann")
%i[size empty? any? none? many? one? exists? count ids].each { |m| Team.probe = m; t = (Team.create!(name: "a") rescue (puts "1 #{m}: #{$!.class} #{$!.message[0, 160]} @ #{$!.backtrace.first[-70..]}"; next)); puts "1 users.#{m} in validate, after save: #{t.users.map(&:name)} size=#{t.users.size}" }
Team.probe = nil
t = Team.new(lines_attributes: [{ name: "a" }, { name: "b" }]); puts "1b new owner, 2 built: many?=#{t.lines.many?} one?=#{t.lines.one?} any?=#{t.lines.any?} size=#{t.lines.size}"
t = Team.create!(name: "x"); t.lines.create!(name: "s"); t = Team.find(t.id); t.lines.build; puts "1b saved owner, 1 stored 1 built: many?=#{t.lines.many?} one?=#{t.lines.one?} size=#{t.lines.size}"
puts "2 #{Admin.new(phone: "1" * 300).tap(&:valid?).errors.full_messages}"
Time.zone = "Europe/Berlin"; x = Time.zone.local(2026, 3, 28, 2, 30)
puts "3 to_time + 1.day: #{attempt { x.to_time + 1.day }}  TimeWithZone: #{attempt { x + 1.day }}"
ActiveSupport.to_time_preserves_timezone = :zone rescue nil
puts "3 with preserves :zone: #{attempt { x.to_time + 1.day }}"
