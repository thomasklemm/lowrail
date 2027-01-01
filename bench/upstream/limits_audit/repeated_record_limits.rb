require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:members) { |t| t.string :name }
  create_table(:clubs) { |t| t.string :name; t.integer :hits, default: 0 }
  create_table(:memberships) { |t| t.integer :member_id, :club_id, :position }
  create_table(:badges) { |t| t.integer :club_id; t.string :name }
end
class Badge < ActiveRecord::Base; end
class Club < ActiveRecord::Base; has_many :badges; end
class Membership < ActiveRecord::Base; belongs_to :club; end
class Member < ActiveRecord::Base
  has_many :memberships
  has_many :ordered_memberships, -> { order(:position) }, class_name: "Membership"
  { plain: :memberships, ordered: :ordered_memberships }.each do |n, t|
    has_many :"#{n}_join", through: t, source: :club
    has_many :"#{n}_dj", through: t, source: :club, disable_joins: true
  end
end
puts "Active Record #{ActiveRecord.version}"
def setup
  [Member, Club, Membership, Badge].each(&:delete_all)
  m = Member.create!(id: 1)
  (1..3).each { |i| Club.create!(id: i, name: "c#{i}"); 2.times { |b| Badge.create!(club_id: i, name: "b#{b}") } }
  # club 2 twice, lookup order 1,2,2,3
  [1, 2, 2, 3].each_with_index { |c, i| Membership.create!(member_id: 1, club_id: c, position: i) }
  m
end
CASES = {
  "limit(3).to_a ids"            => ->(r) { r.limit(3).to_a.map(&:id) },
  "limit(3).pluck(:id)"          => ->(r) { r.limit(3).pluck(:id) },
  'limit(3).pluck("clubs.id")'   => ->(r) { r.limit(3).pluck("clubs.id") },
  "limit(3).pluck(upper sql)"    => ->(r) { r.limit(3).pluck(Arel.sql("UPPER(clubs.name)")) },
  "limit(3).count"               => ->(r) { r.limit(3).count },
  "Club.from(limit(3)).count"    => ->(r) { Club.from(r.limit(3), :clubs).count },
  "limit(3).group(:name).count"  => ->(r) { r.limit(3).group(:name).count },
  "group(:name).count"           => ->(r) { r.group(:name).count },
  "limit(2).update_all"          => ->(r) { [r.limit(2).update_all("hits = 1"), Club.where(hits: 1).ids.sort] },
  "limit(3).update_all"          => ->(r) { [r.limit(3).update_all("hits = 1"), Club.where(hits: 1).ids.sort] },
  "eager.limit(3).update_all"    => ->(r) { [r.eager_load(:badges).limit(3).update_all("hits = 1"), Club.where(hits: 1).ids.sort] },
  "eager.limit(3).to_a"          => ->(r) { r.eager_load(:badges).limit(3).to_a.map(&:id) },
  "eager.limit(3).delete_all"    => ->(r) { [(r.eager_load(:badges).limit(3).delete_all), Club.ids.sort] },
}
CASES.each do |name, fn|
  %w[plain ordered].each do |k|
    a, b = %w[join dj].map do |s|
      m = setup
      begin fn.(m.public_send("#{k}_#{s}")) rescue "#{$!.class}: #{$!.message[0, 70]}" end
    end
    puts "#{a == b ? '  ' : '!!'} #{k.ljust(8)}#{name.ljust(30)} join=#{a.inspect}  dj=#{b.inspect}"
  end
end
