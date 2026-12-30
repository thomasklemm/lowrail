# Partials of a collection against the same partials rendered one by one.
require "action_controller"
require "action_view"
require "action_view/testing/resolvers"
Item = Struct.new(:id, :hidden) { def to_partial_path = "items/item"; def to_s = "i#{id}" }
PARTIALS = {
  plain: "<li><%= item %></li>\n",
  return_first: "<% return if item.hidden %><li><%= item %></li>\n",
  return_after_markup: "<li><% return if item.hidden %><%= item %></li>\n",
  return_after_text: "<%# visible items only %>\n<h2>Item</h2>\n<% return if item.hidden %>\n<p><%= item %></p>\n",
  return_other: "<li>a<% return render('items/plain', item: item) if item.hidden %></li>",
  return_string: "é<% return '<u>' if item.hidden %>",
  return_empty: "<li><% return '' if item.hidden %></li>",
  return_from_capture: "<li><%= tag.b do %>x<% return if item.hidden %><% end %></li>",
  return_from_yield: "é<%= yield %><% return if item.hidden %>z",
  return_number: "a<% return item.id if item.hidden %>b",
  next_loop: "<% [1, 2].each do |i| %><% next if item.hidden %><b><%= i %></b><% end %>",
  capture: "<% x = capture do %><i><%= item %></i><% end %>[<%= x %>]",
  content_for: "<% content_for(:side) { item.to_s } %><p><%= item %></p>",
  provide: "<% provide(:t, item.to_s) %>.",
  concat: "<% concat(item.to_s); concat('<b>') %>",
  buffer: "<%= output_buffer.to_s.length %>|<%= item %>",
  buffer_reset: "<% output_buffer.clear if output_buffer.respond_to?(:clear) %><%= item %>",
  nested: "<ul><%= render partial: 'items/plain', collection: [item, item], as: :item %></ul>",
  tag_block: "<%= tag.p do %><%= item %><% end %>",
  content_tag_block: "<%= content_tag(:p) do %><% return if item.hidden %>x<% end %>",
  rescue_part: "<% begin %><p><% raise 'x' if item.hidden %></p><% rescue %>oops<% end %>",
  raise_all: "<p><% raise 'boom' if item.hidden %></p>",
  yields: "<p><%= yield %></p>",
  yields_item: "<p><%= yield item %></p>",
  empty: "",
  blank: "<% if false %>x<% end %>",
  counter: "<%= item_counter %>/<%= item_iteration.size %><%= ',' unless item_iteration.last? %>",
  unsafe: "<%= '<b>' %>",
  locals_write: "<% item_x = (item_x || 0) + 1 %><%= item_x %>",
  strict: "<%# locals: (item:, a: 1) -%>\n<%= item %>-<%= a %>",
  frozen: "x",
  instance: "<% @n = (@n || 0) + 1 %><%= @n %>"
}
files = PARTIALS.to_h { |k, v| ["items/_#{k}.html.erb", v] }.merge(
  "items/_item.html.erb" => PARTIALS[:return_after_markup], "items/_spacer.html.erb" => "<hr>", "items/_spacer_return.html.erb" => "<hr><% return %>x", "items/_wrap.html.erb" => "{<%= yield %>}",
  "items/_note.text.erb" => "<b> & <%= '<i>' %><% return if item.hidden %>.\n", "items/_raw.html.raw" => "raw <b>", "items/_ruby.html.ruby" => "'<b>' + item.to_s")
view = -> { ActionView::Base.with_empty_template_cache.with_view_paths([ActionView::FixtureResolver.new(files)]) }
items = [Item.new(1), Item.new(2, true), Item.new(3)]
def show(name)
  value = begin
    yield
  rescue StandardError => e
    "#{e.class}: #{e.message[0, 90]}"
  end
  puts "#{name} => #{value.inspect} safe=#{value.html_safe? if value.respond_to?(:html_safe?)}"
end
(PARTIALS.keys + %i[raw ruby]).each do |name|
  show("#{name} each") { v = view.call; items.map { |i| v.render(partial: "items/#{name}", locals: { item: i }) }.join }
  show("#{name} collection") { view.call.render(partial: "items/#{name}", collection: items, as: :item) }
  show("#{name} collection spacer") { view.call.render(partial: "items/#{name}", collection: items, as: :item, spacer_template: "items/spacer") }
  show("#{name} collection layout") { view.call.render(partial: "items/#{name}", collection: items, as: :item, layout: "items/wrap") }
  show("#{name} collection block") { view.call.render(layout: "items/#{name}", collection: items, as: :item) { |*a| "Y#{a.join}" } }
  show("#{name} inside template") { view.call.render(inline: "A<%= render partial: 'items/#{name}', collection: items, as: :item %>B<%= yield :side %>", locals: { items: items }) }
  show("#{name} hidden only") { view.call.render(partial: "items/#{name}", collection: [items[1]], as: :item) }
end
show("objects") { view.call.render(items) }
show("objects hidden") { view.call.render([items[1]]) || "none" }
show("object single") { view.call.render(items[1]) }
show("empty") { view.call.render([]) || "none" }
show("spacer return") { view.call.render(partial: "items/plain", collection: items, as: :item, spacer_template: "items/spacer_return") }
show("text") { v = view.call; v.lookup_context.formats = [:text]; v.render(partial: "items/note", collection: items, as: :item) }
