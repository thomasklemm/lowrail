# Compares an ordered disable_joins association with the same joined association.
require "active_record"
ActiveRecord.async_query_executor = :global_thread_pool
ActiveRecord::Base.asynchronous_queries_tracker.start_session
ActiveRecord::Base.establish_connection(ENV["DB"] == "pg" ? { adapter: "postgresql", database: "postgres" } : { adapter: "sqlite3", database: ":memory:" })
if ENV["DB"] == "pg"
  ActiveRecord::Base.lease_connection.execute("CREATE SCHEMA IF NOT EXISTS dj_matrix60")
  ActiveRecord::Base.establish_connection(adapter: "postgresql", database: "postgres", schema_search_path: "dj_matrix60")
end
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors, force: true) { |t| t.string :name }
  create_table(:posts, force: true) { |t| t.integer :author_id, :position }
  create_table(:comments, force: true) { |t| t.integer :post_id, :score; t.string :body }
  create_table(:votes, force: true) { |t| t.integer :comment_id }
  create_table(:parts, primary_key: [:post_id, :num], force: true) { |t| t.integer :post_id, :num }
  create_table(:reviews, force: true) { |t| t.integer :post_id, :num }
end
module CommentExt
  def top; where(score: 4).first; end
end
class Author < ActiveRecord::Base
  has_many :posts, -> { order(:position) }
  has_many :fallbacks, -> { fallback_order(:position) }, class_name: 'Post'
  has_many :parts, -> { order(num: :desc) }, through: :posts
  has_one :leading, -> { order(:position) }, class_name: 'Post'
  [:j, :d].each do |name|
    opt = name == :j ? {} : { disable_joins: true }
    has_many name, through: :posts, source: :comments, extend: CommentExt, **opt
    has_many :"#{name}_fallback", through: :fallbacks, source: :comments, **opt
    has_many :"#{name}_votes", through: name, source: :votes, **opt
    has_many :"#{name}_reviews", through: :parts, source: :reviews, **opt
    has_many :"#{name}_short", -> { limit(2) }, through: :posts, source: :comments, **opt
    has_one :"#{name}_lead", through: :leading, source: :lead, **opt
  end
end
class Vote < ActiveRecord::Base; end
class Review < ActiveRecord::Base; end
class Part < ActiveRecord::Base; has_many :reviews, foreign_key: [:post_id, :num]; end
class Post < ActiveRecord::Base; belongs_to :author, optional: true; has_many :comments; has_many :parts; has_one :lead, class_name: 'Comment'; end
class Comment < ActiveRecord::Base; belongs_to :post, optional: true; has_many :votes; scope(:high, -> { where("score > 1") }); end
A = Author.create!(name: "a")
# comment ids ascend while post positions descend, so order by key differs from id order
C = [4, 3, 2, 1].map.with_index { |pos, i| Comment.create!(post: Post.create!(author: A, position: pos), score: i + 1, body: "b#{i % 2}") }
Comment.create!(post: Post.create!(position: 0), score: 9, body: "x")
IDS = C.map(&:id)
C.each_with_index do |c,i|
  Part.create!(id:[c.post_id,i]); Review.create!(post_id:c.post_id,num:i)
  c.post.comments.create!(score: 10+i, body:'c') if ENV['MULTI']
end
Comment.order(:id).each { |c| c.votes.create! }
EMPTY = Author.create!
OWN_IDS = Comment.where(post_id: C.map(&:post_id)).ids
CASES = {
  "to_a" => -> r { r.to_a }, "first" => -> r { r.first }, "first(2)" => -> r { r.first(2) }, "second" => -> r { r.second },
  "third_to_last" => -> r { r.third_to_last }, "second_to_last" => -> r { r.second_to_last },
  "last" => -> r { r.last }, "last(2)" => -> r { r.last(2) }, "last!" => -> r { r.last! },
  "take in set" => -> r { OWN_IDS.include?(r.take.id) }, "take(2).size" => -> r { r.take(2).size }, "take!" => -> r { OWN_IDS.include?(r.take!.id) },
  "find" => -> r { r.find(IDS[1]) }, "find 2" => -> r { r.find(IDS[0], IDS[1]).map(&:id).sort }, "find []" => -> r { r.find([IDS[0]]) },
  "find missing" => -> r { r.find(999) }, "find foreign" => -> r { r.find(5) },
  "find_by" => -> r { r.find_by(score: 2) }, "find_by!" => -> r { r.find_by!(score: 2) }, "find_by miss" => -> r { r.find_by(score: 77) },
  "sole" => -> r { r.where(score: 2).sole }, "sole many" => -> r { r.sole }, "find_sole_by" => -> r { r.find_sole_by(score: 3) },
  "limit(2).to_a" => -> r { r.limit(2).to_a }, "limit(2).where" => -> r { r.limit(2).where("score < 4").to_a }, "where.limit" => -> r { r.where("score < 4").limit(2).to_a },
  "limit.offset" => -> r { r.limit(2).offset(1).to_a }, "offset.limit" => -> r { r.offset(1).limit(2).to_a }, "limit.reorder" => -> r { r.limit(2).reorder(:id).to_a }, "limit(1).limit(3)" => -> r { r.limit(1).limit(3).to_a },
  "limit(nil)" => -> r { r.limit(nil).to_a }, "limit('2')" => -> r { r.limit("2").to_a }, "limit(0)" => -> r { r.limit(0).to_a },
  "limit.count" => -> r { r.limit(2).count }, "limit.size" => -> r { r.limit(2).size }, "limit.pluck" => -> r { r.limit(2).pluck(:id) }, "limit.ids" => -> r { r.limit(2).ids }, "limit.sum" => -> r { r.limit(2).sum(:score) },
  "limit.exists?" => -> r { r.limit(2).exists? }, "limit.empty?" => -> r { r.limit(2).empty? }, "limit.last" => -> r { r.limit(2).last }, "limit.first" => -> r { r.limit(2).first }, "limit(3).first(2)" => -> r { r.limit(3).first(2) },
  "limit.includes" => -> r { r.limit(2).includes(:post).to_a }, "limit.high" => -> r { r.limit(2).high.to_a }, "Comment.where(id: limit)" => -> r { Comment.where(id: r.limit(2)).order(:id).to_a },
  "count" => -> r { r.count }, "size" => -> r { r.size }, "empty?" => -> r { r.empty? }, "any?" => -> r { r.any? }, "none?" => -> r { r.none? }, "one?" => -> r { r.one? }, "many?" => -> r { r.many? }, "one? where" => -> r { r.where(score: 2).one? }, "many? where" => -> r { r.where("score > 2").many? },
  "exists?" => -> r { r.exists? }, "exists?(id)" => -> r { r.exists?(IDS[0]) }, "include?" => -> r { r.include?(C[0]) }, "include? foreign" => -> r { r.include?(Comment.find(5)) }, "where.include?" => -> r { r.where("score > 0").include?(C[0]) }, "member?" => -> r { r.where("score>0").member?(C[2]) },
  "pluck" => -> r { r.pluck(:id) }, "pick" => -> r { r.pick(:id) }, "ids" => -> r { r.ids }, "pluck loaded" => -> r { r.load; r.pluck(:id) },
  "offset" => -> r { r.offset(1).to_a }, "reverse_order" => -> r { r.reverse_order.to_a }, "order" => -> r { r.order(:score).to_a }, "reorder" => -> r { r.reorder(:score).to_a }, "unscope order" => -> r { r.unscope(:order).order(:score).to_a }, "in_order_of" => -> r { r.in_order_of(:id, IDS.reverse).to_a },
  "find_each" => -> r { r.find_each.map(&:id) }, "find_each desc" => -> r { r.find_each(order: :desc).map(&:id) }, "find_in_batches" => -> r { r.find_in_batches(batch_size: 3).map { |b| b.map(&:id) } }, "in_batches" => -> r { r.in_batches(of: 3).map { |b| b.map(&:id).sort } }, "in_batches load" => -> r { r.in_batches(of: 3, load: true).map { |b| b.map(&:id) } }, "in_batches.update_all" => -> r { r.in_batches(of: 3).update_all("score = score") },
  "select col" => -> r { r.select(:id).map(&:id) }, "select id,post_id" => -> r { r.select(:id, :post_id).map(&:id) }, "distinct" => -> r { r.distinct.map(&:id) }, "group.count" => -> r { r.group(:body).count },
  "or" => -> r { r.where(score: 1).or(r.where(score: 2)).to_a }, "merge" => -> r { r.merge(Comment.high).to_a }, "Comment.merge" => -> r { Comment.merge(r.where("score>0")).map(&:id).sort },
  "load_async" => -> r { r.where("score>0").load_async.to_a }, "records" => -> r { r.records }, "none" => -> r { r.none.to_a }, "excluding" => -> r { r.excluding(C[0]).to_a }, "sum" => -> r { r.sum(:score) }, "maximum" => -> r { r.maximum(:score) },
  "[]" => -> r { r[1] }, "[-1]" => -> r { r[-1] }, "loaded last" => -> r { r.load; r.last }, "loaded take" => -> r { r.load; OWN_IDS.include?(r.take.id) }, "where(id: rel)" => -> r { Comment.where(id: r).order(:id).to_a }, "to_sql limit?" => -> r { r.where("score>0").to_sql.is_a?(String) },
  "update_all" => -> r { r.update_all("score = score") }, "limit.update_all" => -> r { r.limit(2).update_all("score = score") }, "where.touch" => -> r { r.where(score: 1).update_all(body: "b0") },
}
def show(v)
  case v
  when ActiveRecord::Base then "##{v.id}"
  when Hash then v.sort.inspect
  when Array then "[" + v.map { |x| show(x) }.join(",") + "]"
  else v.inspect end
end
def run(c, name)
  a = Author.find(A.id); r = a.public_send(name)
  show(c.call(r))
rescue NotImplementedError, StandardError => e
  "#{e.class}: #{e.message.lines.first.to_s.strip[0, 70]}"
end
CASES.merge!({
  'distinct.pluck' => ->r {r.distinct.pluck(:id)}, 'distinct.ids' => ->r {r.distinct.ids},
  'distinct.first' => ->r {r.distinct.first}, 'distinct.limit' => ->r {r.distinct.limit(2).to_a},
  'distinct.order' => ->r {r.distinct.order(:id).first}, 'distinct.last' => ->r {r.distinct.last},
  'distinct.offset async' => ->r {r.distinct.offset(1).limit(2).load_async.to_a},
  'group id first' => ->r {r.group(:id).first}, 'group id array' => ->r {r.group(:id).to_a},
  'distinct.order array' => ->r {r.distinct.order(:id).to_a}, 'distinct.select key' => ->r {r.distinct.select(:post_id,:id).first},
  'eager_load.first' => ->r {r.eager_load(:post).first}, 'includes.ids' => ->r {r.includes(:post).ids},
  'eager_load.ids' => ->r {r.eager_load(:post).ids}, 'eager_load.limit' => ->r {r.eager_load(:post).limit(2).to_a},
  'distinct.eager_load' => ->r {r.distinct.eager_load(:post).first}, 'distinct.reverse' => ->r {r.distinct.reverse_order.to_a},
  'post_id select' => ->r {r.select(:post_id, :id).limit(2).to_a}, 'post_id select all' => ->r {r.select(:post_id,:id).to_a},
  'in_batches ids' => ->r {r.in_batches(of: 3).map { |b| b.ids.sort }},
  'group.pluck' => ->r {r.group(:score).pluck(:score).sort}, 'pluck aggregate' => ->r {r.pluck(Arel.sql('COUNT(*)'))},
  'distinct.group.count' => ->r {r.distinct.group(:score).count}, 'merge order' => ->r {r.merge(Comment.order(:score)).to_a},
  'merge out' => ->r { Comment.merge(r.where('score > 0')).to_a }, 'extension' => ->r {r.top},
  'extension scope' => ->r {r.where('score > 0').top}, 'load_async limited' => ->r {r.limit(2).load_async.to_a},
  'async_pluck' => ->r {r.async_pluck(:id).value}, 'async_ids' => ->r {r.async_ids.value},
  'explicit tie' => ->r {r.order(score: :desc).limit(3).ids}, 'where.ids' => ->r {r.where('score > 1').ids},
  'delete_all' => ->r { mutate(r, :delete_all) }, 'limit.delete_all' => ->r {mutate(r.limit(2), :delete_all)},
  'limit.update ids' => ->r {mutate(r.limit(2), :update_all, score: 500)},
  'scope delete_all' => ->r {mutate(r.where('score > 2'), :delete_all)},
  'loaded limit' => ->r {r.load; r.limit(2).to_a}, 'load self' => ->r {s=r.where('score>0'); s.load.equal?(s)},
})
def mutate(r, *args)
  out=nil
  Comment.transaction do
    count = r.public_send(*args)
    out = [count, Comment.order(:id).pluck(:id,:score)]
    raise ActiveRecord::Rollback
  end
  out
end
%w[fallback votes reviews short].each do |suffix|
  {array: ->r {r.to_a}, first: ->r {r.first}, ids: ->r {r.ids}, explicit: ->r {r.order(:id).to_a}}.each do |n,c|
    CASES["#{suffix}.#{n}"] = ->r {c.call(Author.find(A.id).public_send("#{r.proxy_association.reflection.name}_#{suffix}"))}
  end
end
CASES['has_one'] = ->r {Author.find(A.id).public_send("#{r.proxy_association.reflection.name}_lead")}
CASES['preload'] = ->r {n=r.proxy_association.reflection.name; a=Author.preload(n).find(A.id); [a.association(n).loaded?,a.public_send(n).to_a]}
CASES['empty'] = ->r {s=EMPTY.public_send(r.proxy_association.reflection.name); [s.first,s.last,s.ids,s.limit(2).to_a]}
bad = 0
CASES.each do |n, c|
  j, d = run(c, :j), run(c, :d)
  puts "#{n}\t#{j}\t#{d}" if ENV['ALL']
  next if j == d
  bad += 1
  puts "%-26s joined=%-34s dj=%s" % [n, j[0, 34], d]
end
puts "#{bad} of #{CASES.size} differ"
