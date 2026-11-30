class Post < ApplicationRecord
  has_many :people
  belongs_to :author, class_name: "Writer"
  belongs_to :subject, polymorphic: true
  validates :title, presence: true, slug: true
end
