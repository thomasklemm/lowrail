Since this change, `preload` and `includes` can raise or load the wrong records if the through scope joins the source table and the source has a condition written as an SQL string:

```ruby
class Book < ActiveRecord::Base
  has_many :reviews
  has_many :good_reviews, -> { where("stars > 3") }, class_name: "Review"
end

class Author < ActiveRecord::Base
  has_many :reviewed_books, -> { joins(:reviews).distinct }, class_name: "Book"
  has_many :good_reviews, through: :reviewed_books
end

Author.preload(:good_reviews).to_a
# 8.1:  loads the good reviews
# main: ambiguous column name: stars
```

With `where("reviews.stars > 3")`, all reviews of a book that has a good one are loaded. `author.good_reviews` and `eager_load` return only the good ones either way.

Two related changes affect `eager_load`:

```ruby
class Review < ActiveRecord::Base
  belongs_to :genre
end

class Book < ActiveRecord::Base
  has_many :reviews
  has_many :sequels, class_name: "Book", foreign_key: :parent_id
end

class Author < ActiveRecord::Base
  # For a book with one Crime and one Drama review, 8.1 loads both.
  # Since #61028, eager_load(:reviews) loads only the Crime review.
  # The reader and preload still load both.
  has_many :genre_books, -> { joins(reviews: :genre).where(genres: { name: "Crime" }) }, class_name: "Book"
  has_many :reviews, through: :genre_books

  # Since #61000, eager_load(:sequels) no longer joins sequels_books and raises.
  # #61338 fixed this for the reader.
  has_many :books_with_sequels, -> { joins(:sequels).where("sequels_books.pages > 0") }, class_name: "Book"
  has_many :sequels, through: :books_with_sequels
end
```
