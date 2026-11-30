require "active_support/all"
require "active_model"

class Article
  include ActiveModel::Model
  attr_accessor :title
  validates :title, presence: true
end

I18n.backend.store_translations(:en, activemodel: { errors: { models: { article: { attributes: { title: { taken: "is already used" } } } } } })

article = Article.new
article.valid?
article.errors.add(:title, :taken)
article.errors.add(:title, :missing_everywhere)
scoped, missing = article.errors.objects.last(2)

UpstreamBench.report("model translation") { scoped.message }
UpstreamBench.report("no translation") { missing.message }
