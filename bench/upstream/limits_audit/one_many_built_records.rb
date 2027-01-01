# one?/many? on an unloaded association must answer as on the loaded one.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:members) { |t| t.string :name }
  create_table(:clubs) { |t| t.string :name }
  create_table(:notes) { |t| t.integer :member_id; t.string :name }
  create_table(:memberships) { |t| t.integer :member_id, :club_id, :position }
end
class Note < ActiveRecord::Base; end
class Club < ActiveRecord::Base; end
class Membership < ActiveRecord::Base; belongs_to :club; belongs_to :member, optional: true; end
class Member < ActiveRecord::Base
  has_many :notes
  has_many :limited_notes, -> { limit(1) }, class_name: "Note"
  has_many :grouped_notes, -> { group(:id) }, class_name: "Note"
  has_many :memberships
  has_many :ordered_memberships, -> { order(:position) }, class_name: "Membership"
  has_many :clubs, through: :memberships
  has_many :dj_clubs, through: :memberships, source: :club, disable_joins: true
  has_many :ordered_dj_clubs, through: :ordered_memberships, source: :club, disable_joins: true
end
n = bad = 0
%i[notes limited_notes grouped_notes clubs dj_clubs ordered_dj_clubs].each do |as|
  [:stored, :new].each do |owner|
    (0..2).each do |stored| (0..2).each do |built|
      next if owner == :new && stored > 0
      make = -> {
        m = owner == :new ? Member.new : Member.create!
        stored.times { |i| as.to_s.include?("notes") ? Note.create!(member_id: m.id) : Membership.create!(member_id: m.id, club: Club.create!, position: i) }
        m = Member.find(m.id) if owner == :stored
        built.times { m.public_send(as).build }
        m.public_send(as) }
      %i[one? many?].each do |q|
        n += 1
        a = (make.().public_send(q) rescue $!.class)
        e = make.().load_target.public_send(q)
        next if a == e
        bad += 1; puts "#{as} #{owner} stored=#{stored} built=#{built} #{q}: #{a} loaded=#{e}"
      end
    end end
  end
end
puts "#{ActiveRecord.version}: #{n} cases, #{bad} differ"
