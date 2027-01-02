require "active_support/all"
require "active_record"
require "action_controller"
require "action_view"
require "tmpdir"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Base.connection.create_table(:cards) { |t| t.string :title; t.timestamps }

class Card < ActiveRecord::Base
  self.cache_versioning = true
end

class CardsController < ActionController::Base
  self.perform_caching = true
end

old = Card.create!(title: "old", updated_at: Time.utc(2020))
current = Card.find(old.id)
current.update!(title: "new", updated_at: Time.utc(2025))
raise unless old.eql?(current) && old.cache_version != current.cache_version

Dir.mktmpdir do |path|
  Dir.mkdir("#{path}/cards")
  File.write("#{path}/cards/_card.html.erb", "<%= card.title %>")
  CardsController.prepend_view_path(path)
  render = ->(cards, cached) { CardsController.render(partial: "cards/card", collection: cards, cached: cached) }
  [[current, old], [old, current], [current, current]].each do |cards|
    ActionView::CollectionRenderer.collection_cache = ActiveSupport::Cache::MemoryStore.new
    expected = render.call(cards, false)
    raise unless expected == cards.map(&:title).join
    actual = render.call(cards, true)
    later = render.call([cards.first], true)
    p [ActiveRecord.version.to_s, expected, actual, later]
    raise if ARGV.include?("fixed") && (actual != expected || later != cards.first.title)
  end
end
