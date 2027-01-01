# The sixth pass's findings on SQLite. Run with the lib directories of a Rails checkout on the load path and zeitwerk installed.
require "active_record"
require "tmpdir"
require "zeitwerk"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors) { |t| t.string :name }
  create_table(:books) { |t| t.integer :author_id; t.boolean :published, default: true }
  create_table(:reviews) { |t| t.integer :book_id, :stars; t.string :status }
end
class Review < ActiveRecord::Base
  belongs_to :book
  scope :of_published_books, -> { joins(:book).where(books: { published: true }) }
end
class Book < ActiveRecord::Base
  has_many :reviews
  has_many :good_reviews, -> { where("stars > 3") }, class_name: "Review"
  has_many :qualified_good_reviews, -> { where("reviews.stars > 3") }, class_name: "Review"
  has_many :live_reviews, -> { where(status: "live") }, class_name: "Review"
end
class Author < ActiveRecord::Base
  has_many :live_books, -> { joins(:reviews).merge(Review.where(status: "live")) }, class_name: "Book"
  has_many :reviewed_books, -> { joins(:reviews).distinct }, class_name: "Book"
  has_many :good_reviews, through: :live_books
  has_many :published_good_reviews, -> { of_published_books }, through: :reviewed_books, source: :qualified_good_reviews
  has_many :visible_reviews, -> { where(status: %w[live draft]) }, through: :reviewed_books, source: :live_reviews
end
book = Book.create!(author_id: Author.create!(name: "a").id)
[[5, "live"], [4, "draft"], [1, "live"]].each { |stars, status| Review.create!(book_id: book.id, stars: stars, status: status) }

show = ->(&read) { read.().map { |r| "#{r.stars} #{r.status}" }.uniq.sort.inspect rescue "raises #{$!.message[/ambiguous column name: \w+/] || $!.message[0, 70]}" }
%i[good_reviews published_good_reviews visible_reviews].each do |name|
  puts "#{name}: reader #{show.() { Author.first.public_send(name) }}, preload #{show.() { Author.preload(name).first.public_send(name) }}"
end

# The child's file sorts before the parent's, so eager loading starts with it.
dir = Dir.mktmpdir
Dir.mkdir("#{dir}/blog")
File.write("#{dir}/blog/comment.rb", "class Blog::Comment < ActiveRecord::Base\n  belongs_to :post, counter_cache: true\n  KINDS = %w[a b]\nend")
File.write("#{dir}/blog/post.rb", "class Blog::Post < ActiveRecord::Base\n  validates :kind, inclusion: { in: Blog::Comment::KINDS }\nend")
loader = Zeitwerk::Loader.new
loader.push_dir(dir)
loader.setup
puts "eager load: #{(loader.eager_load; "boots") rescue "raises #{$!.message}"}"

# A type with every method that ActiveModel::Type::Value has in 8.1, which doesn't inherit from it.
class PlainType
  string = ActiveModel::Type::String.new
  (ActiveModel::Type::Value.instance_methods - Object.instance_methods - %i[freezable? normalized?]).each do |name|
    define_method(name) { |*args, &block| string.public_send(name, *args, &block) }
  end
end
class Typed < ActiveRecord::Base
  self.table_name = "reviews"
  attribute :status, PlainType.new
end
puts "plain type: #{Typed.where(status: "live").count rescue "raises #{$!.message}"}"
