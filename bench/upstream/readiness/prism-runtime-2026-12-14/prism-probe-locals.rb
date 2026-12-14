loaded = -> { $LOADED_FEATURES.any? { |f| f.end_with?("/prism.rb") } }
puts "before: prism loaded=#{loaded.call}"
ApplicationController.render(partial: "posts/amp", locals: { name: "x" })
puts "after rendering strict locals partial with '&': prism loaded=#{loaded.call}"
