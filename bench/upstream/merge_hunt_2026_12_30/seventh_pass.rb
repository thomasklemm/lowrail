# The seventh pass's findings. Run with the lib directories of a Rails checkout on the load path. DB_URL picks another database, which loses its tables.
require "active_record"
ActiveRecord::Base.establish_connection(ENV["DB_URL"] || { adapter: "sqlite3", database: ":memory:" })
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors, force: true) { |t| t.string :name }
  create_table(:books, force: true) { |t| t.integer :author_id }
  create_table(:reviews, force: true) { |t| t.integer :book_id, :stars; t.string :status }
  create_table(:blog_comments, force: true) { |t| t.integer :book_id, :stars; t.string :status }
end
class Review < ActiveRecord::Base
  belongs_to :book
end
class Comment < ActiveRecord::Base
  self.table_name = "blog_comments"
end
class Book < ActiveRecord::Base
  has_many :reviews
  has_many :comments
  has_many :ranked_reviews, -> { order("stars") }, class_name: "Review"
  has_many :good_reviews, -> { where(stars: 4..) }, class_name: "Review"
  has_many :sql_good_reviews, -> { where("stars > 3") }, class_name: "Review"
  has_one :last_review, -> { order(id: :desc) }, class_name: "Review"
end
class Author < ActiveRecord::Base
  has_many :books
  has_many :sql_live_books, -> { joins("INNER JOIN reviews ON reviews.book_id = books.id").where("reviews.status = 'live'") }, class_name: "Book"
  has_many :sql_live_reviews, through: :sql_live_books, source: :reviews

  has_many :live_books, -> { includes(:reviews).where(reviews: { status: "live" }) }, class_name: "Book"
  has_many :reviews, through: :live_books
  has_many :ranked_reviews, -> { order("stars") }, through: :live_books, source: :reviews
  has_many :source_ranked_reviews, through: :live_books, source: :ranked_reviews
  has_many :top_reviews, -> { where(stars: ..4) }, through: :live_books, source: :good_reviews

  has_many :commented_books, -> { joins(:comments).where(comments: { status: "live" }) }, class_name: "Book"
  has_many :good_comments, -> { where("stars > 3") }, through: :commented_books, source: :comments

  has_many :good_live_books, -> { joins(:sql_good_reviews, :reviews).where(reviews: { status: "live" }) }, class_name: "Book"
  has_many :good_live_book_reviews, through: :good_live_books, source: :reviews

  if respond_to?(:limits_per_record_by_default)
    has_one :last_live_book, -> { includes(:reviews).where(reviews: { status: "live" }).order(id: :desc) }, class_name: "Book", limits_per_record: true
  else
    has_one :last_live_book, -> { includes(:reviews).where(reviews: { status: "live" }).order(id: :desc) }, class_name: "Book"
  end
  has_many :last_book_comments, through: :last_live_book, source: :comments
end
book = Book.create!(author_id: Author.create!(name: "a").id)
[[5, "live"], [4, "draft"], [3, "live"], [2, "draft"]].each { |stars, status| [Review, Comment].each { |c| c.create!(book_id: book.id, stars: stars, status: status) } }

show = ->(&read) { read.().map { |r| "#{r.stars} #{r.status}" }.uniq.sort.join(", ") rescue "raises #{$!.message.lines.first.strip[0, 70]}" }
%i[sql_live_reviews reviews ranked_reviews source_ranked_reviews top_reviews good_comments good_live_book_reviews last_book_comments].each do |name|
  puts "#{name}:", "  reader: #{show.() { Author.first.public_send(name) }}", "  preload: #{show.() { Author.preload(name).first.public_send(name) }}",
    "  eager_load: #{show.() { Author.eager_load(name).first.public_send(name) }}"
  puts "  joins: #{Author.joins(name).distinct.pluck(:name).join(", ") rescue "raises #{$!.message.lines.first.strip[0, 70]}"}"
end
