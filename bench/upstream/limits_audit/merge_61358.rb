# Random merges of a limited disable_joins association, compared as sets with the joined one.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors) {}; create_table(:posts) { |t| t.integer :author_id, :position }; create_table(:comments) { |t| t.integer :post_id, :score, :kind }; create_table(:votes) { |t| t.integer :comment_id, :n }
end
class Author < ActiveRecord::Base
  has_many :posts, -> { order(:position) }
  has_many :j, through: :posts, source: :comments; has_many :d, through: :posts, source: :comments, disable_joins: true
end
class Post < ActiveRecord::Base; has_many :comments; end
class Comment < ActiveRecord::Base; has_many :votes; end
class Vote < ActiveRecord::Base; belongs_to :comment; end
R = Random.new(Integer(ENV["SEED"] || 1)); diffs = Hash.new(0); n = 0
25.times do
  [Author, Post, Comment, Vote].each(&:delete_all); a = Author.create!; b = Author.create!
  (1..8).to_a.shuffle(random: R).each { |pos| p = Post.create!(author_id: [a.id, a.id, b.id].sample(random: R), position: pos); c = Comment.create!(post_id: p.id, score: R.rand(5), kind: R.rand(2)); R.rand(3).times { Vote.create!(comment_id: c.id, n: R.rand(3)) } }
  80.times do
    conds = ->(r, k) { k.each { |x| r = case x when 0 then r.where("score > 1") when 1 then r.where(kind: 1) when 2 then r.where.not(score: 3) when 3 then r.where(score: [1, 2, 4]) end }; r }
    l = R.rand(4) == 0 ? nil : R.rand(1..4); o = R.rand(2) == 0 ? nil : R.rand(0..3); l ||= 2 unless o
    ca, cb = Array.new(R.rand(3)) { R.rand(4) }, Array.new(R.rand(3)) { R.rand(4) }; shape = R.rand(4)
    f = ->(rel) { rel = conds.(rel, ca); rel = rel.limit(l) if l; rel = rel.offset(o) if o
      case shape
      when 0, 1 then conds.(Comment.all, cb).merge(rel).map(&:id).sort
      when 2 then conds.(Comment.all, cb).merge(rel).count
      when 3 then Comment.transaction { x = conds.(Comment.all, cb).merge(rel).delete_all; r = [x, Comment.ids.sort]; $r = r; raise ActiveRecord::Rollback }; $r
      end }
    x, y = [a.j, a.d].map { |r| f.(r) rescue $!.class.name }; n += 1
    (diffs[shape] += 1; puts [shape, ca, cb, l, o, x, y].inspect if diffs[shape] < 3) if x != y
  end
end
puts "#{n} merges, differences #{diffs}"
