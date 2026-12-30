require "action_view"; require "action_controller"; require "action_view/testing/resolvers"
class C; def render_in(ctx, **o) = "body"; def format = :html; end
class Old; def render_in(ctx) = "body"; def format = :html; end
class QController < ActionController::Base
  prepend_view_path ActionView::FixtureResolver.new("layouts/l.html.erb" => "[<%= yield %> title=<%= local_assigns[:title].inspect %> keys=<%= local_assigns.keys %>]", "layouts/h.html.erb" => "[<%= yield %> <%= template rescue $!.class %>]")
  helper_method def template = "my helper"
  layout "l"
end
ActionView.respond_to?(:deprecator) && ActionView.deprecator.behavior = :silence
def t(n) = puts("#{n}: #{(yield rescue "#{$!.class}: #{$!.message.lines.first.strip}")}"[0, 230])
[C, Old].each { |k| puts k
t("render obj") { QController.render(k.new) }
t("render obj, locals: title") { QController.render(k.new, locals: { title: "T" }) }
t("render renderable:, locals: title") { QController.render(renderable: k.new, locals: { title: "T" }) }
t("render obj, title:") { QController.render(k.new, title: "T") }
t("helper named template in layout") { QController.render(k.new, layout: "h") }
t("status") { c = QController.new; c.set_request!(ActionDispatch::TestRequest.create); c.set_response!(ActionDispatch::Response.new); c.render(k.new, status: 422); [c.status, c.response_body.join] }
}
