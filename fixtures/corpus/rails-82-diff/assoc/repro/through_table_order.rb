# Preloading a has_many :through whose scope orders or filters on the through table, alone and after a sibling that
# preloads the same through association or its source (the shapes Mastodon and Casa declare).
#   ruby through_table_order.rb sqlite|pg|mysql
require "active_record"

case ARGV[0]
when "pg" then ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "lowrail_assoc_repro")
when "mysql" then ActiveRecord::Base.establish_connection(adapter: "mysql2", database: "lowrail_assoc_repro", username: "user", socket: "/run/mysqld/mysqld.sock")
else ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
end
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:accounts, force: true)
  create_table(:follows, force: true) { |t| t.integer :account_id; t.integer :target_account_id; t.boolean :active; t.integer :position }
end

class Follow < ActiveRecord::Base
  belongs_to :account
  belongs_to :target_account, class_name: "Account"
end
class Account < ActiveRecord::Base
  has_many :active_relationships, class_name: "Follow", foreign_key: :account_id
  has_many :following, through: :active_relationships, source: :target_account
  has_many :following_hash_order, -> { order(follows: { id: :desc }) }, through: :active_relationships, source: :target_account
  has_many :following_reorder, -> { reorder(follows: { position: :asc, id: :asc }) }, through: :active_relationships, source: :target_account
  has_many :following_string_order, -> { order("follows.position, follows.id") }, through: :active_relationships, source: :target_account
  has_many :following_active, -> { where(follows: { active: true }) }, through: :active_relationships, source: :target_account
  has_many :following_active_ordered, -> { where(follows: { active: true }).order(:id) }, through: :active_relationships, source: :target_account
end

r = Random.new(7)
12.times { |i| Account.create!(id: i + 1) }
id = 0
(1..12).each do |a|
  (1..12).to_a.sample(r.rand(0..6), random: r).each do |b|
    Follow.create!(id: (id += 1), account_id: a, target_account_id: b, active: r.rand < 0.6, position: r.rand(0..3))
  end
end

ids = ->(list) { list.map(&:id) }
%i[following_hash_order following_reorder following_string_order following_active following_active_ordered].each do |name|
  lazy = Account.order(:id).map { |a| ids.(Account.find(a.id).public_send(name)) }
  [[], [:following], [:active_relationships], [{ active_relationships: :target_account }]].each do |sibling|
    result = begin
      loaded = Account.order(:id).preload(*sibling, name).map { |a| ids.(a.public_send(name)) }
      loaded == lazy ? "same as lazy" : (loaded.map(&:sort) == lazy.map(&:sort) ? "ORDER differs from lazy" : "RECORDS differ from lazy")
    rescue => e
      "#{e.class}: #{e.message[0, 70]}"
    end
    puts "#{name} preload(#{(sibling + [name]).inspect}): #{result}"
  end
end
