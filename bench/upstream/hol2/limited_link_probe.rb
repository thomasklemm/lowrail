# Eager loads of limited :through associations, alone and beside other associations, against the reader.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:authors); create_table(:posts) { |t| t.integer :author_id; t.integer :rank }; create_table(:comments) { |t| t.integer :post_id, :score } }
class Comment < ActiveRecord::Base; belongs_to :post; end
class Post < ActiveRecord::Base; has_many :comments; end
S = {
  plain: -> { order(id: :desc).limit(2) },
  link_order_sql: -> { order("posts.rank DESC, comments.id DESC").limit(2) },
  link_order_hash: -> { order(Post.arel_table[:rank].desc, id: :desc).limit(2) },
  link_where_sql: -> { where("posts.rank > 1").order(id: :desc).limit(2) },
  link_where_hash: -> { where(posts: { rank: 2.. }).order(id: :desc).limit(2) },
  distinct: -> { order(id: :desc).distinct.limit(2) },
  joins_post: -> { joins(:post).order("posts.rank DESC, comments.id DESC").limit(2) },
  raw_join: -> { joins("INNER JOIN posts p2 ON p2.id = comments.post_id").order("p2.rank DESC, comments.id DESC").limit(2) },
  offset: -> { order(id: :desc).limit(2).offset(1) },
}
class Author < ActiveRecord::Base
  has_many :posts
  has_many :comments, through: :posts
  has_many :ranked_posts, -> { order(rank: :desc).limit(1) }, class_name: "Post", limits_per_record: true
  has_many :ranked_comments, through: :ranked_posts, source: :comments
  S.each { |n, s| has_many n, s, through: :posts, source: :comments, limits_per_record: true }
  has_one :newest, -> { order(id: :desc) }, through: :posts, source: :comments, limits_per_record: true
end
2.times { a = Author.create!; [3, 1, 2].each { |r| q = Post.create!(author_id: a.id, rank: r); 3.times { |i| q.comments.create!(score: i) } } }
ids = ->(a, n) { Array(a.public_send(n)).map(&:id).sort }
bad = ok = 0
(S.keys + [:newest, :ranked_comments]).each do |n|
  want = Author.order(:id).map { ids.(_1, n) } rescue (puts "#{n}: reader #{$!.class}"; next)
  others = { alone: [], posts: [:posts], comments: [:comments], plain2: [:plain], ranked_posts: [:ranked_posts], nested: [{ posts: :comments }] }
  others.each do |on, o|
    next if o == [n]
    [[n, *o], [*o, n]].uniq.each do |list|
      got = begin
        rows = Author.eager_load(*list).order(:id).to_a; rows.map { ids.(_1, n) } == want && rows.all? { |a| o.grep(Symbol).all? { |x| ids.(a, x) == ids.(Author.find(a.id), x) } } ? :ok : :WRONG
      rescue => e then "#{e.class.name.demodulize}: #{e.message[/no such column: \S+|ambiguous \S+ \S+ \S+/] || e.message[0, 50]}"
      end
      puts "#{n} #{list.first == n ? "first" : "last"} beside #{on}: #{got}"
    end
  end
end
