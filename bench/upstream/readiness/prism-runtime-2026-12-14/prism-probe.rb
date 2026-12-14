loaded = -> { $LOADED_FEATURES.any? { |f| f.end_with?("/prism.rb") } }
puts "ruby=#{RUBY_DESCRIPTION}"
puts "after boot (eager_load=#{Rails.application.config.eager_load}): prism loaded=#{loaded.call} render_tracker=#{ActionView.render_tracker}"
finder = ApplicationController.new.lookup_context
ActionView::Digestor.digest(name: "posts/index", format: :html, finder: finder)
puts "after cache digest of posts/index: prism loaded=#{loaded.call}"
