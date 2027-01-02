# The three cases still open after rails/rails 61415, as posted there on 2027-01-02. Main e19c77fb68 against 8.1.4.1, SQLite, Ruby 4.1.0.
require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:"); ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:authors); create_table(:books) { |t| t.integer :author_id, :pages; t.boolean :published }; create_table(:reviews) { |t| t.integer :book_id, :stars; t.string :status } }
class Review < ActiveRecord::Base
  belongs_to :book
end

class Book < ActiveRecord::Base
  has_many :reviews
  has_many :recent_reviews, -> { order(id: :desc) }, class_name: "Review"
  has_many :ranked_reviews, -> { order("stars") }, class_name: "Review"
  has_many :top_reviews, -> { where("stars >= (SELECT MAX(stars) FROM reviews)") }, class_name: "Review"
end

class Author < ActiveRecord::Base
  has_many :live_books, -> { joins(:reviews).merge(Review.where(status: "live")) }, class_name: "Book"
  has_many :bad_reviews, -> { where("stars < 4") }, through: :live_books, source: :recent_reviews
  has_many :bad_q, -> { where("reviews.stars < 4") }, through: :live_books, source: :recent_reviews
  has_many :bad_h, -> { where(stars: ...4) }, through: :live_books, source: :recent_reviews

  has_many :raw_books, -> { joins("INNER JOIN reviews r ON r.book_id = books.id") }, class_name: "Book"
  has_many :ranked_reviews, -> { joins(:book).where(books: { published: true }) }, through: :raw_books

  has_many :long_books, -> { joins(:reviews).where("pages > 150") }, class_name: "Book"
  has_many :top_reviews, through: :long_books
end
author = Author.create!; book = Book.create!(author_id: author.id, pages: 200, published: true)
Review.create!(book_id: book.id, stars: 5, status: "live"); Review.create!(book_id: book.id, stars: 3, status: "draft")
%i[bad_reviews bad_q bad_h ranked_reviews top_reviews].each { |n|
  puts "#{n}: " + { reader: -> { author.public_send(n).reload }, preload: -> { Author.preload(n).first.public_send(n) }, eager: -> { Author.eager_load(n).first.public_send(n) } }.map { |h, f| "#{h}=#{f.().map(&:stars).uniq.sort rescue "raises #{$!.message[/(ambig|no such)[^\n]+/]}"}" }.join("  ") }
