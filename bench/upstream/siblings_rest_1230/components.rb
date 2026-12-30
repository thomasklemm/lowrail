# Components in controllers and views, and the lookup of layouts for other formats.
require "logger"
require "action_controller"
require "action_view"
require "action_view/testing/resolvers"
ActiveSupport::Deprecation.new if false
ActionView.deprecator.behavior = :silence if ActionView.respond_to?(:deprecator)
class Plain; def render_in(view) = "<b>#{view.class.ancestors.include?(ActionView::Base)}|#{view.respond_to?(:hi) && view.hi}</b>".html_safe; end
class Fmt < Plain; def format = :text; end
class FmtNil < Plain; def format = nil; end
class Opt; def render_in(view, **o, &b) = "opt#{o[:locals].class if o.key?(:other)}#{"[" + view.capture(&b).to_s + "]" if b}".html_safe; end
class Kw; def render_in(view, locals: {}, &b) = "kw#{locals.keys.sort.inspect if locals.key?(:only)}#{"[" + b.call(self).to_s + "]" if b}".html_safe; end
class Blk; def render_in(view, &b) = "blk#{"[" + view.capture(self, &b).to_s + "]" if b}".html_safe; def label = "L"; end
class Unsafe; def render_in(view) = "<i>&"; end
class Nil; def render_in(view) = nil; end
class Num; def render_in(view) = 5; end
class Tpl; def render_in(view) = view.render(partial: "s/part", locals: { x: 1 }); end
class Inl; def render_in(view) = view.render(inline: "<p><%= x %>&</p>", locals: { x: "<" }); end
class Nest; def render_in(view) = view.render(Plain.new) + view.render(Tpl.new); end
class Coll; def render_in(view) = view.render(partial: "s/part", collection: [1, 2], as: :x); end
class Buf; def render_in(view) = view.instance_exec { concat("c1"); safe_concat("<c2>"); "ret".html_safe }; end
class Raises; def render_in(view) = raise(ArgumentError, "mine"); end
class RaisesNo; def render_in(view) = nil.foo; end
class RaisesName; def render_in(view) = undefined_thing; end
class RaisesInner; def render_in(view) = [].first(1, 2, 3); end
class Str < String; def render_in(view) = "str"; end
class HashC < Hash; def render_in(view) = "hashc".html_safe; end
class ArrC < Array; def render_in(view) = "arrc".html_safe; end
class Model; def to_partial_path = "s/part2"; def render_in(view) = "model".html_safe; end
class Missing; def respond_to_missing?(m, p = false) = m == :render_in || super; def method_missing(m, *a, **k, &b) = m == :render_in ? "mm#{a.size}".html_safe : super; end
class Args; def render_in(*args) = "args".html_safe; end
class Two; def render_in(view, other = nil) = "two#{other.class unless other.nil? || other.is_a?(Hash)}".html_safe; end
COMPONENTS = [Plain, Fmt, FmtNil, Opt, Kw, Blk, Unsafe, Nil, Num, Tpl, Inl, Nest, Coll, Buf, Raises, RaisesNo, RaisesName, RaisesInner, Str, HashC, ArrC, Model, Missing, Args, Two, Object]
FILES = {
  "s/_part.html.erb" => "<p><%= x %></p>", "s/_part2.html.erb" => "part2", "layouts/l.html.erb" => "L(<%= yield %>)<%= hi %>", "layouts/onlytext.text.erb" => "T(<%= yield %>)", "layouts/onlyjs.js.erb" => "J(<%= yield %>)",
  "layouts/var.html+phone.erb" => "P(<%= yield %>)", "layouts/many.html.erb" => "MH(<%= yield %>)", "layouts/many.text.erb" => "MT(<%= yield %>)", "layouts/any.erb" => "ANY(<%= yield %>)", "layouts/de.de.html.erb" => "DE(<%= yield %>)", "layouts/lc.html.erb" => "LC[<%= yield :side %>](<%= yield %>)",
  "s/show.html.erb" => "show&", "s/show.text.erb" => "showtext&", "s/side.html.erb" => "<% content_for :side, 'S' %>x", "s/xmlonly.xml.erb" => "<x/>", "s/any.erb" => "any"
}
class SController < ActionController::Base
  helper_method def hi = "hi"
  prepend_view_path ActionView::FixtureResolver.new(FILES)
end
def show(name)
  value = begin
    yield.inspect
  rescue Exception => e
    "#{e.class}: #{e.message.lines.first.to_s.chomp.gsub(/0x\h+/, "0x")[0, 170]}"
  end
  puts "#{name} => #{value}"
end
def run_action(accept: "text/html", variant: nil, stream: false, layout: nil, &body)
  k = Class.new(SController) { layout(layout) if layout }
  k.define_singleton_method(:name) { "SController" }
  k.define_singleton_method(:controller_path) { "s" }
  k.define_method(:go) { request.variant = variant if variant; instance_exec(&body) }
  env = Rack::MockRequest.env_for("/", "HTTP_ACCEPT" => accept)
  s, h, b = k.action(:go).call(env)
  out = +""; b.each { |x| out << x }
  [s, h["content-type"], out]
end
def view = SController.new.tap { |c| c.request = ActionDispatch::TestRequest.create; c.response = ActionDispatch::Response.new }.view_context
COMPONENTS.each do |c|
  n = c.name
  [nil, "l", "onlytext", "any", false].each do |l|
    lay = l.nil? ? {} : { layout: l }
    show("#{n} controller positional layout=#{l.inspect}") { run_action { render(c.new, **lay) } } unless l == "l"
    show("#{n} controller renderable layout=#{l.inspect}") { run_action { render(renderable: c.new, **lay) } }
    show("#{n} controller renderable default layout=#{l.inspect}") { run_action(layout: "l") { render(renderable: c.new, **lay) } }
    show("#{n} controller to_string layout=#{l.inspect}") { run_action { s = render_to_string(renderable: c.new, **lay); render plain: "#{s.inspect} #{s.html_safe?} #{response.content_type}" } }
  end
  show("#{n} controller status") { run_action { render(renderable: c.new, status: 201, content_type: "text/x") } }
  %w[text/plain application/json text/vnd.turbo-stream.html */* application/xml].each { |a| show("#{n} controller accept #{a}") { run_action(accept: a) { render(renderable: c.new) } } }
  show("#{n} controller formats") { run_action { render(renderable: c.new, formats: [:text]) } }
  show("#{n} controller respond_to") { run_action { respond_to { |f| f.html { render c.new } } } }
  show("#{n} renderer") { SController.renderer.render(c.new) }
  show("#{n} renderer kw") { SController.render(renderable: c.new, layout: "lc") }
  show("#{n} view") { v = view; r = v.render(c.new); [r, r.html_safe?, r.class] }
  show("#{n} view renderable") { r = view.render(renderable: c.new); [r, r.html_safe?] }
  show("#{n} view renderable layout") { view.render(renderable: c.new, layout: "layouts/l") }
  show("#{n} view partial") { view.render(partial: c.new) }
  show("#{n} view collection") { view.render([c.new, c.new]) }
  show("#{n} view partial collection") { view.render(partial: "s/part2", collection: [c.new]) }
  show("#{n} view inline") { view.render(inline: "a<%= render c %>z", locals: { c: c.new }) }
  show("#{n} view inline block") { view.render(inline: "a<%= render c do |x| %><u>in<%= x.class if x %></u><% end %>z", locals: { c: c.new }) }
  show("#{n} view inline capture") { view.render(inline: "<% s = capture { render c } %>[<%= s %>]", locals: { c: c.new }) }
  show("#{n} view inline object") { view.render(inline: "<%= render c, x: 1 %>", locals: { c: c.new }) }
end
lays = %w[l onlytext onlyjs var many any de lc nope layouts/l]
lays.product(%w[text/html text/plain application/json text/javascript application/xml */*], [nil, :phone, :tablet], ["show", "xmlonly", "any", "side"]).each do |l, a, v, t|
  [{ layout: l }, { layout: l, formats: [:html] }, { layout: l, formats: [:text, :html] }].each_with_index do |o, i|
    show("layout #{l} #{a} #{v.inspect} #{t} #{i}") { run_action(accept: a, variant: v) { render(t, **o) } }
  end
  show("layout class #{l} #{a} #{v.inspect} #{t}") { run_action(accept: a, variant: v, layout: l) { render t } }
  show("layout proc #{l} #{a} #{v.inspect} #{t}") { run_action(accept: a, variant: v, layout: -> { l }) { render t } }
  show("layout inline #{l} #{a} #{v.inspect}") { run_action(accept: a, variant: v, layout: l) { render inline: "i&", layout: true } } if t == "show"
  show("layout plain #{l} #{a} #{v.inspect}") { run_action(accept: a, variant: v, layout: l) { render plain: "i&", layout: true } } if t == "show"
  show("layout html #{l} #{a} #{v.inspect}") { run_action(accept: a, variant: v, layout: l) { render html: "i&", layout: l } } if t == "show"
  show("layout stream #{l} #{a} #{v.inspect} #{t}") { run_action(accept: a, variant: v, layout: l) { render t, stream: true } }
end
show("block render") { run_action { render(inline: "x<%= yield %>") { "b" } } }
show("block render template") { run_action { render("show") { "b" } } }
show("block to_string") { run_action { s = render_to_string("show") { "b" }; render plain: s } }
show("render nothing") { run_action { render } }
show("absolute layout") { run_action { render "show", layout: "/x" } }
# Known faults, as a control: locals reach a component (RLL1) and render_in that forwards its arguments (RIN1).
class Seen; def render_in(view, locals: {}, **) = "seen#{locals.keys.sort.inspect}".html_safe; end
class Fwd; def render_in(*args, &b) = Plain.new.render_in(*args, &b); end
show("control locals") { run_action(layout: "l") { render(Seen.new, locals: { a: 1 }) } }
show("control forwarded") { view.render(Fwd.new) }
show("control forwarded controller") { run_action { render(Fwd.new) } }
[Seen, Kw, Blk].each do |c|
  show("#{c} view locals") { view.render(renderable: c.new, locals: { a: 1 }) }
  show("#{c} view positional locals") { view.render(c.new, a: 1) }
  show("#{c} controller block") { run_action { render(c.new) { "B" } } }
  show("#{c} controller renderable block") { run_action { render(renderable: c.new) { "B" } } }
  show("#{c} view renderable block") { view.render(renderable: c.new) { "B" } }
  show("#{c} view layout block") { view.render(layout: "layouts/any", renderable: c.new) { "B" } }
end
events = []
ActiveSupport::Notifications.subscribe(/render_/) { |n, _, _, _, pl| events << [n, pl[:identifier].to_s[/[^\/]*$/], pl[:layout]] }
show("events") { view.render(inline: "<%= render c %><%= render partial: 's/part', locals: { x: c } %>", locals: { c: Nest.new }); events }
