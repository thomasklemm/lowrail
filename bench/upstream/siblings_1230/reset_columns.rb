# A record that is in use while reset_column_information runs, as in a migration or a spec.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :name; t.string :email; t.string :type } ; create_table(:posts) { |t| t.integer :user_id; t.string :title } }
class User < ActiveRecord::Base
  has_many :posts
  before_save { self.email = email&.downcase }
  def name = super.presence || "anonymous"
  def email=(value); super(value&.strip); end
end
class Admin < User; end
class Post < ActiveRecord::Base; belongs_to :user; def title = super.to_s; end
User.create!(name: "Ann", email: "A@x"); Post.create!(user_id: 1, title: "t")
def try(label) = puts("#{label}: #{begin yield.inspect; rescue => e; "#{e.class} #{e.message.lines.first.strip}"; end}")
n = 0
column = -> { ActiveRecord::Base.connection.add_column(:users, "c#{n += 1}", :string); User.reset_column_information }
{ "read" => ->(u) { u.name }, "write" => ->(u) { u.email = " b " }, "update" => ->(u) { u.update!(name: "Bob") }, "update overridden" => ->(u) { u.update!(email: " C@x ") },
  "reload, read" => ->(u) { u.reload.name }, "association" => ->(u) { u.posts.first.title }, "attributes" => ->(u) { u.attributes.keys.size }, "inspect" => ->(u) { u.inspect.size },
  "as_json" => ->(u) { u.as_json(only: :name) }, "destroy" => ->(u) { u.class.transaction { u.destroy!; raise ActiveRecord::Rollback } }, "dup" => ->(u) { u.dup.name },
  "in_batches" => ->(u) { User.find_each { |x| x.name }; u.name }, "respond_to" => ->(u) { [u.respond_to?(:name), u.respond_to?(:email)] }, "method" => ->(u) { u.method(:id_before_type_cast).call },
  "plain reader" => ->(u) { u.id }, "via post.user" => ->(u) { p = Post.first; p.user; User.reset_column_information; p.user.name } }.each do |label, op|
  u = User.first; column.call; try(label) { op.(u) }
end
a = Admin.create!(name: "Root"); column.call; try("STI subclass record") { a.name }
u = User.first; User.reset_column_information; Admin.new; try("only a subclass was instantiated since") { u.name }
u = User.first; t = Thread.new { 200.times { User.reset_column_information; sleep 0.0005 } }; errors = Hash.new(0)
while t.alive?; begin; u.name; rescue NoMethodError => e; errors[e.class] += 1; end; end
puts "thread: NoMethodError seen=#{errors.any?}"
