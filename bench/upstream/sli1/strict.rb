# Attachment partials with strict locals, in the editor and on the page. Run from TREE/actiontext with -Ilib:test
require "test_helper"; Minitest.singleton_class.define_method(:autorun) {}
$stdout.sync = true
class ApplicationController < ActionController::Base; end unless defined?(ApplicationController)
require "action_view/testing/resolvers"
per = Person.create!(name: "Ann")
{ "strict (person:, in_gallery: false)" => "<%# locals: (person:, in_gallery: false) -%><b><%= person.name %></b>", "strict (person:)" => "<%# locals: (person:) -%><b><%= person.name %></b>", "strict (person:, **)" => "<%# locals: (person:, **) -%><b><%= person.name %></b>" }.each do |label, src|
  ApplicationController.view_paths = [ActionView::FixtureResolver.new("people/_strict.html.erb" => src), *ActionController::Base.view_paths]
  %i[to_trix_content_attachment_partial_path to_editor_content_attachment_partial_path to_attachable_partial_path].each { |m| Person.define_method(m) { "people/strict" } }
  m = Message.create!(subject: "s", content: %(<action-text-attachment sgid="#{per.attachable_sgid}"></action-text-attachment>))
  ActionText::Content.with_renderer(ApplicationController.renderer) do
    r = ->(&b) { b.call.to_s[/<b>.*?<\/b>|&lt;b.*?\/b/] || "no partial output" rescue "#{$!.class}: #{$!.message.lines.first.strip}" }
    puts "#{label}\teditor: #{r.() { CGI.unescapeHTML(CGI.unescapeHTML(ApplicationController.renderer.render(inline: "<%= form_with(model: m, url: '/') { |f| f.rich_text_area :content } %>", locals: { m: Message.find(m.id) }))) }}\tpage: #{r.() { Message.find(m.id).content.to_s }}"
  end
end
exit!(0)
