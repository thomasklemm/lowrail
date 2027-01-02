# The eighth pass's findings. Run with the lib directories of a Rails checkout on the load path. DB_URL picks another database, which loses its tables.
require "active_record"
ActiveRecord::Base.establish_connection(ENV["DB_URL"] || { adapter: "sqlite3", database: ":memory:" })
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:users, force: true) { |t| t.string :name; t.integer :profiles_count, default: 0; t.integer :lock_version, default: 0 }
  create_table(:profiles, force: true) { |t| t.integer :user_id }
  create_table(:tags, force: true) { |t| t.integer :taggings_count, default: 0 }
  create_table(:taggings, force: true) { |t| t.integer :user_id, :tag_id, :position }
end
class Profile < ActiveRecord::Base
  self.table_name = "profiles"
  belongs_to :account, class_name: "Account", foreign_key: :user_id, counter_cache: :profiles_count, optional: true
end
# The explicit foreign key keeps Rails from finding the inverse.
class Account < ActiveRecord::Base
  self.table_name = "users"
  has_one :deleted, class_name: "Profile", foreign_key: :user_id, dependent: :delete
  has_one :destroyed, class_name: "Profile", foreign_key: :user_id, dependent: :destroy
  has_one :inverse, class_name: "Profile", foreign_key: :user_id, dependent: :delete, inverse_of: :account
end
class Tagging < ActiveRecord::Base
  belongs_to :user, optional: true
  belongs_to :tag, counter_cache: true, optional: true
end
class Tag < ActiveRecord::Base; end
class User < ActiveRecord::Base
  has_many :first_taggings, -> { order(:position).limit(3) }, class_name: "Tagging"
  has_many :first_tags, through: :first_taggings, source: :tag
end

def show(label)
  result = begin yield.inspect rescue "#{$!.class}: #{$!.message.lines.first.strip[0, 90]}" end
  puts "#{label}: #{result}"
end

# 1. An owner with lock_version can't be saved after its has_one record is removed (61400 for destroy, 61405 for delete).
%i[deleted destroyed inverse].each do |name|
  { "= nil" => ->(a) { a.public_send("#{name}=", nil) }, "build" => ->(a) { a.public_send("build_#{name}") }, "create" => ->(a) { a.public_send("create_#{name}!") } }.each do |call, remove|
    show("1. #{name}, #{call}, then save") do
      id = Account.create!.tap { |a| a.public_send("create_#{name}!") }.id
      account = Account.find(id)
      remove.(account)
      account.update!(name: "New")
      [:saved, { rows: Profile.where(user_id: id).count, counter: Account.find(id).profiles_count }]
    end
  end
end

# 2. MySQL: with a limit and an order that has ties, the join rows that are counted aren't always the ones deleted (61313).
# Before 61313 every try was wrong, because the counters of tags that keep their join rows went down too.
{ "ties" => -> { rand(1..2) }, "no ties" => -> { Tagging.count } }.each do |label, position|
  show("2. delete through a limit, #{label}: tries of 200 with wrong counters") do
    srand(1)
    200.times.count do
      user = User.create!
      tags = Array.new(6) { Tag.create! }
      8.times { Tagging.create!(user: user, tag: tags.sample(random: Random.new(rand(1000))), position: position.()) }
      user.first_tags.delete(*tags)
      tags.any? { |tag| Tagging.where(tag_id: tag.id).count != Tag.find(tag.id).taggings_count }
    end
  end
end

# 3. A record moved in memory but not saved: removing it lowers the counter of the owner it was going to (61400, 61405).
%i[deleted destroyed].each do |name|
  show("3. #{name}, moved and not saved, then removed: old and new owner") do
    a, b = Array.new(2) { Account.create!.tap { |x| x.public_send("create_#{name}!") } }.map { |x| Account.find(x.id) }
    a.public_send(name).account = b
    a.public_send("#{name}=", nil)
    [a, b].map { |x| { rows: Profile.where(user_id: x.id).count, counter: Account.find(x.id).profiles_count } }
  end
end
