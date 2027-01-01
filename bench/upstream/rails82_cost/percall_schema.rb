# frozen_string_literal: true

# Tables, models and rows for percall_cases.rb: 20 authors, 60 posts, 180 comments, tags through taggings.
ActiveRecord::Base.lease_connection.instance_eval do
  tables.each { |t| drop_table(t, force: :cascade) } if adapter_name == "PostgreSQL"
  create_table(:authors) { |t| t.string :name; t.string :email; t.integer :posts_count, default: 0; t.boolean :admin, default: false; t.timestamps }
  create_table(:profiles) { |t| t.integer :author_id; t.string :bio; t.timestamps; t.index :author_id }
  create_table(:posts) do |t|
    t.string :title; t.text :body; t.integer :author_id; t.boolean :published, default: true; t.integer :score, default: 0
    t.integer :status, default: 0; t.integer :comments_count, default: 0; t.timestamps
    t.index :author_id
  end
  create_table(:comments) { |t| t.string :body; t.integer :post_id; t.integer :author_id; t.integer :stars, default: 0; t.timestamps; t.index :post_id }
  create_table(:tags) { |t| t.string :name }
  create_table(:taggings) { |t| t.integer :tag_id; t.string :taggable_type; t.integer :taggable_id; t.index %i[taggable_type taggable_id] }
  create_table(:tickets) { |t| t.string :title; t.json :settings; t.integer :lock_version, default: 0; t.timestamps }
end

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true
end
class Author < ApplicationRecord
  has_one :profile
  has_many :posts
  has_many :published_posts, -> { where(published: true).order(score: :desc) }, class_name: "Post"
  has_many :comments, through: :posts
  has_many :ordered_comments, -> { order(:id) }, through: :posts, source: :comments
  has_many :dj_comments, through: :posts, source: :comments, disable_joins: true
  has_many :tags, -> { distinct }, through: :posts
  has_one :latest_post, -> { order(id: :desc) }, class_name: "Post"
end
class Profile < ApplicationRecord
  belongs_to :author
end
class Post < ApplicationRecord
  belongs_to :author
  has_many :comments, dependent: :destroy
  has_many :taggings, as: :taggable
  has_many :tags, through: :taggings
  has_one :profile, through: :author
  enum :status, { draft: 0, live: 1 }
  validates :title, presence: true, length: { maximum: 200 }
  scope :published, -> { where(published: true) }
  scope :popular, -> { where("posts.score > ?", 5) }
end
class CountedComment < ApplicationRecord
  self.table_name = "comments"
  belongs_to :post, counter_cache: :comments_count, touch: true
end
class Comment < ApplicationRecord
  belongs_to :post
  belongs_to :author, optional: true
end
class Tag < ApplicationRecord
  has_many :taggings
  has_many :posts, through: :taggings, source: :taggable, source_type: "Post"
end
class Tagging < ApplicationRecord
  belongs_to :tag
  belongs_to :taggable, polymorphic: true
end
class Ticket < ApplicationRecord
  store_accessor :settings, :color
end

ActiveRecord::Base.transaction do
  at = Time.utc(2026, 12, 1, 12)
  stamp = { created_at: at, updated_at: at }
  tags = Array.new(6) { |i| Tag.create!(name: "tag#{i}") }
  20.times do |i|
    author = Author.create!(name: "Author #{i}", email: "a#{i}@example.com", admin: i.zero?, **stamp)
    Profile.create!(author: author, bio: "Bio #{i}", **stamp)
    3.times do |j|
      post = Post.create!(title: "Post #{i}-#{j}", body: "Body " * 20, author: author, published: j != 2, score: (i * 3 + j) % 11, status: j % 2, **stamp)
      2.times { |k| Tagging.create!(tag: tags[(i + j + k) % 6], taggable: post) }
      3.times { |k| Comment.create!(body: "Comment #{k}", post: post, author_id: i + 1, stars: k, **stamp) }
    end
  end
  Ticket.create!(title: "T", settings: { "color" => "red" }, **stamp)
end

class PostMailer < ActionMailer::Base
  default from: "from@example.com"
  def created(post)
    @post = post
    mail(to: "to@example.com", subject: "Created")
  end
end
class PostJob < ActiveJob::Base
  def perform(post, options = {}) = nil
end
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
end
class PostsController < ApplicationController
  layout "application"
  def index = @posts = Post.includes(:author).order(:id).limit(20)
  def edit = (@post = Post.find(params[:id]); @authors = Author.order(:name))
  def show = render(json: Post.find(params[:id]).as_json(only: %i[id title score]))
  def update
    post = Post.find(params[:id])
    if post.update(params.expect(post: %i[title body published]))
      redirect_to post_path(post), notice: "Saved"
    else
      head :unprocessable_content
    end
  end
end
class ApiController < ActionController::API
  def show = render(json: { id: 1, name: "x" })
  def none = head(:no_content)
end
Rails.application.routes.draw do
  resources :posts do
    resources :comments, only: %i[index create]
  end
  get "api" => "api#show"
  get "none" => "api#none"
end
Rails.application.routes.default_url_options = { host: "localhost" }
Rails.application.reload_routes_unless_loaded if Rails.application.respond_to?(:reload_routes_unless_loaded)
