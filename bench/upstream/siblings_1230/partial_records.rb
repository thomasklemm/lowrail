# Single-record writes on records loaded without some columns or with readonly ones. Prints one line per case.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord.raise_on_assign_to_attr_readonly = true
ActiveRecord::Schema.define do
  create_table(:posts) { |t| t.string :title; t.integer :comments_count, default: 0; t.integer :views, default: 0; t.timestamps }
  create_table(:locked_posts) { |t| t.string :title; t.integer :comments_count, default: 0; t.integer :views, default: 0; t.integer :lock_version, default: 0; t.timestamps }
  create_table(:comments) { |t| t.integer :post_id; t.integer :locked_post_id; t.string :body; t.timestamps }
end
class Post < ActiveRecord::Base; has_many :comments; end
class LockedPost < ActiveRecord::Base; has_many :comments; end
class Comment < ActiveRecord::Base
  belongs_to :post, counter_cache: true, touch: true, optional: true
  belongs_to :locked_post, counter_cache: true, touch: true, optional: true
end
class CountOnly < ActiveRecord::Base
  self.table_name = "comments"
  belongs_to :post, counter_cache: :comments_count, optional: true
  belongs_to :locked_post, counter_cache: :comments_count, optional: true
end
class ReadonlyStamp < ActiveRecord::Base
  self.table_name = "posts"
  attr_readonly :updated_at
end

OLD = Time.utc(2020)
OPS = {
  "increment!" => ->(r) { r.increment!(:views) },
  "increment! touch" => ->(r) { r.increment!(:views, touch: true) },
  "increment! touch: :created_at" => ->(r) { r.increment!(:views, touch: :created_at) },
  "decrement! touch" => ->(r) { r.decrement!(:views, touch: true) },
  "toggle-like update_column" => ->(r) { r.update_column(:views, 5) },
  "update_columns touch" => ->(r) { r.update_columns(views: 5, touch: true) },
  "update_attribute" => ->(r) { r.update_attribute(:views, 5) },
  "update" => ->(r) { r.update!(views: 5) },
  "touch" => ->(r) { r.touch },
  "touch in transaction" => ->(r) { r.class.transaction { r.touch } },
  "touch_later" => ->(r) { r.class.transaction { r.touch_later } },
  "destroy" => ->(r) { r.destroy! },
  "with_lock" => ->(r) { r.with_lock { } },
  "increment! then with_lock" => ->(r) { r.increment!(:views, touch: true); r.with_lock { } },
  "increment! rolled back" => ->(r) { r.class.transaction { r.increment!(:views, touch: true); raise ActiveRecord::Rollback } },
  "child create (count+touch)" => ->(r) { Comment.create!(assoc(r) => r) if assoc(r) },
  "child create via has_many" => ->(r) { r.comments.create!(body: "x") if assoc(r) },
  "child destroy (count+touch)" => ->(r) { Comment.where("#{assoc(r)}_id": r.id).first.tap { |c| c.public_send("#{assoc(r)}=", r) }.destroy! if assoc(r) },
  "child create (count)" => ->(r) { CountOnly.create!(assoc(r) => r) if assoc(r) },
  "dup save" => ->(r) { r.dup.save! },
  "becomes save" => ->(r) { b = r.becomes(r.class); b.views = 9; b.save! },
}
def assoc(r) = { Post => :post, LockedPost => :locked_post }[r.class]

{ Post => %i[updated_at created_at title comments_count], LockedPost => %i[lock_version updated_at], ReadonlyStamp => [nil] }.each do |klass, drops|
  [nil, *drops].uniq.each do |drop|
    OPS.each do |name, op|
      klass.delete_all; Comment.delete_all
      id = klass.insert!({ title: "t", created_at: OLD, updated_at: OLD }, returning: :id).rows[0][0]
      Comment.insert!({ body: "b", assoc(klass.new) ? :"#{assoc(klass.new)}_id" : :post_id => id, created_at: OLD, updated_at: OLD })
      record = drop ? klass.select(klass.column_names - [drop.to_s]).find(id) : klass.find(id)
      out = begin op.(record); "ok"; rescue => e; "#{e.class}: #{e.message.lines.first.strip[0, 90]}" end
      row = klass.connection.select_one("SELECT * FROM #{klass.table_name} WHERE id = #{id}")
      row = row&.map { |k, v| k.end_with?("_at") ? [k, v.to_s.start_with?("2020") ? "old" : "new"] : [k, v] }&.to_h
      changed = begin record.changed; rescue => e; e.class; end
      puts "#{klass}#{" without #{drop}" if drop} | #{name} | #{out} | db #{row.inspect} | changed #{changed.inspect}"
    end
  end
end
