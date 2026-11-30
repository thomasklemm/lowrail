require "active_support/all"
require "active_model"

class Article
  include ActiveModel::Model
  attr_accessor :title, :body, :password, :password_confirmation
  validates :title, presence: true
  validates :body, length: { minimum: 10 }
  validates :password, confirmation: true
end

article = Article.new(body: "Too short", password: "secret", password_confirmation: "other")
article.valid?

simple = I18n::Backend::Simple.new
fallbacks = Class.new(I18n::Backend::Simple) { include I18n::Backend::Fallbacks }.new

UpstreamBench.report("full_messages") { I18n.backend = simple; article.errors.full_messages }
UpstreamBench.report("full_messages, fallbacks") { I18n.backend = fallbacks; article.errors.full_messages }
