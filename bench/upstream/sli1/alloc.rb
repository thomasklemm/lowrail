require "action_view"; require "action_view/testing/resolvers"; require "objspace"
v = ActionView::Base.with_empty_template_cache.with_view_paths([ActionView::FixtureResolver.new("a/_p.html.erb" => "hi", "a/_s.html.erb" => "<%# locals: (x:) %>hi")])
{ plain: -> { v.render("a/p") }, strict: -> { v.render("a/s", x: 1) }, hash: -> { v.render(partial: "a/p", locals: {}) } }.each { |k, f| 200.times { f.() }; GC.disable; b = GC.stat(:total_allocated_objects); 1000.times { f.() }; puts "#{k} #{(GC.stat(:total_allocated_objects) - b) / 1000.0}"; GC.enable }
