# integration-test requests with as: :json; run with the tree's libs on -I
require "logger"; require "action_controller"; require "action_dispatch"; require "minitest"; require "active_support/test_case"; require "action_dispatch/testing/integration"; require "rack/test"
class UsersController < ActionController::Base
  wrap_parameters format: [:json]
  skip_forgery_protection rescue nil
  def x = render(json: { m: request.request_method, media: request.media_type, ct: request.content_type, fmt: request.format.to_s, qp: request.query_parameters, rp: request.request_parameters, wrapped: params.key?(:user), ovr: request.headers["X-Http-Method-Override"] })
end
R = ActionDispatch::Routing::RouteSet.new
R.draw { match "/x", to: "users#x", via: :all }
A = ActionDispatch::MiddlewareStack.new.tap { _1.use Rack::MethodOverride }.build(R)
s = ActionDispatch::Integration::Session.new(A)
def t(n) = puts("#{n}: #{(yield rescue "#{$!.class}: #{$!.message.lines.first}")}")
%i[get post put patch delete].each { |m|
  t("#{m} no params") { s.public_send(m, "/x", as: :json); s.response.body }
  t("#{m} params {}") { s.public_send(m, "/x", params: {}, as: :json); s.response.body }
  t("#{m} params {a: 1}") { s.public_send(m, "/x", params: { a: 1, b: nil, c: [], d: true }, as: :json); s.response.body }
  t("#{m} header ct") { s.public_send(m, "/x", headers: { "CONTENT_TYPE" => "application/json" }); s.response.body }
}
