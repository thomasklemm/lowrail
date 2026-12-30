# Renders two edit forms and two scope-only forms on one page. Run from TREE/actiontext with -Ilib:test; ARGV[0] = output, ARGV[1] = trix.js
require "test_helper"; Minitest.singleton_class.define_method(:autorun) {}
class ApplicationController < ActionController::Base; end unless defined?(ApplicationController)
a, b = %w[first second].map { |t| Message.create!(subject: t, content: "<div>#{t} body</div>") }
html = ApplicationController.renderer.render(inline: <<~ERB, locals: { a: a, b: b })
  <% [a, b].each_with_index do |m, i| %>
    <%= form_with(model: m, url: "/", id: "edit\#{i}") { |f| f.rich_textarea(:content) } %>
  <% end %>
  <% 2.times do |i| %>
    <%= form_with(scope: :comment, url: "/", id: "new\#{i}") { |f| f.rich_textarea(:content) } %>
  <% end %>
ERB
File.write(ARGV[0], "<!doctype html><meta charset=utf-8><script>#{File.read(ARGV[1])}</script>#{html}")
puts html.scan(/<input type="hidden" name="[^"]*content\]" id="[^"]*"/)
exit!(0)
