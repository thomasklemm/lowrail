# Put activesupport/lib, actionpack/lib and actionview/lib on the load path.
require "active_support/all"
require "action_controller"
require "action_view"
require "tmpdir"

Card = Struct.new(:cache_key, :title)
class CardsController < ActionController::Base
  self.perform_caching = true
end

Dir.mktmpdir do |path|
  Dir.mkdir("#{path}/cards")
  File.write("#{path}/cards/_card.html.erb", "<%= card.title %>")
  CardsController.prepend_view_path(path)
  stores = [ActiveSupport::Cache::MemoryStore.new,
            ActiveSupport::Cache::RedisCacheStore.new(url: "redis://127.0.0.1:6399/0"),
            ActiveSupport::Cache::MemCacheStore.new("127.0.0.1:11299")]
  stores.each do |store|
    ActionView::CollectionRenderer.collection_cache = store
    render = ->(*cards) { CardsController.render(partial: "cards/card", collection: cards, cached: true) }
    key = "cards/#{SecureRandom.hex}"
    first = Card.new(key, "First")
    second = Card.new(key, "Second")
    raise unless render.call(second) == "Second"
    check = -> { [render.call(first, second), render.call(second)] }
    result = if ARGV.include?("warm")
      store.with_local_cache do
        view = CardsController.new.view_context
        template = view.lookup_context.find_template("cards/card", [], true)
        digest = view.digest_path_from_template(template)
        fragment = view.combined_fragment_cache_key(view.cache_fragment_name(second, digest_path: digest))
        raise unless store.read(fragment) == "Second"
        check.call
      end
    else
      check.call
    end
    p [ActiveSupport.version.to_s, store.class.name, *result]
    raise unless result == %w[SecondSecond Second] if ARGV.include?("fixed")
  end
end
