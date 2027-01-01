require "active_record"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors) { |t| t.string :name }
  create_table(:genres) { |t| t.string :name }
  create_table(:books) { |t| t.integer :author_id, :parent_id, :pages }
  create_table(:reviews) { |t| t.integer :book_id, :genre_id, :stars }
end
class Genre < ActiveRecord::Base; end
class Review < ActiveRecord::Base; belongs_to :genre, optional: true; belongs_to :book; end
class Book < ActiveRecord::Base
  has_many :reviews
  has_many :good_reviews, -> { where("stars > 3") }, class_name: "Review"
  has_many :good_q, -> { where("reviews.stars > 3") }, class_name: "Review"
  has_many :not_bad, -> { where.not("reviews.stars <= 3") }, class_name: "Review"
  has_many :sequels, class_name: "Book", foreign_key: :parent_id
end
class Author < ActiveRecord::Base
  has_many :reviewed_books, -> { joins(:reviews).distinct }, class_name: "Book"
  has_many :good_reviews, through: :reviewed_books
  has_many :good_q, through: :reviewed_books
  has_many :not_bad, through: :reviewed_books
  has_many :genre_books, -> { joins(reviews: :genre).where(genres: { name: "Crime" }) }, class_name: "Book"
  has_many :reviews, through: :genre_books
  has_many :books_with_sequels, -> { joins(:sequels).where("sequels_books.pages > 0") }, class_name: "Book"
  has_many :sequels, through: :books_with_sequels
end
a = Author.create!; c = Genre.create!(name: "Crime"); d = Genre.create!(name: "Drama")
b = Book.create!(author_id: a.id, pages: 1); Book.create!(parent_id: b.id, pages: 5); Book.create!(parent_id: b.id, pages: 0)
Review.create!(book: b, genre: c, stars: 5); Review.create!(book: b, genre: d, stars: 1); Review.create!(book: b, genre: d, stars: 4)
%i[good_reviews good_q not_bad reviews sequels].each do |n|
  r = [-> { Author.find(a.id).public_send(n).to_a }, *%i[preload includes eager_load].map { |m| -> { Author.public_send(m, n).find(a.id).public_send(n).to_a } }]
  puts "#{n.to_s.ljust(13)}" + r.map { |f| (f.call.map(&:id).sort.inspect rescue $!.class.name.split("::").last).ljust(20) }.join
end
