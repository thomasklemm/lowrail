# where a request's query: and body: arrive
require "logger"; require "action_controller"; require "action_dispatch"; require "minitest"; require "active_support/test_case"; require "action_dispatch/testing/integration"; require "rack/test"
class UsersController < ActionController::Base
  skip_forgery_protection rescue nil
  def x = render(json: { m: request.request_method, media: request.media_type, q: request.query_string, raw: request.raw_post, qp: request.query_parameters, rp: request.request_parameters })
end
R = ActionDispatch::Routing::RouteSet.new
R.draw { match "/x", to: "users#x", via: :all }
s = ActionDispatch::Integration::Session.new(R)
{ "body" => { body: { a: 1, b: [2] } }, "body json" => { body: { a: 1, b: [2] }, as: :json }, "body String" => { body: "a=1" }, "body String json" => { body: "a", as: :json }, "body {}" => { body: {}, as: :json }, "query+body json" => { query: { q: 2 }, body: { a: 1 }, as: :json },
  "params" => { params: { a: 1 } }, "params String" => { params: "a=1" }, "params json" => { params: { a: 1 }, as: :json }, "body + ct header" => { body: '{"a":1}', headers: { "CONTENT_TYPE" => "application/json" } }, "body html" => { body: { a: 1 }, as: :html } }.each { |n, o|
  %i[get post delete].each { |m| puts "#{m} #{n}: #{(s.public_send(m, "/x", **o); s.response.body) rescue "#{$!.class}: #{$!.message.lines.first.strip[0, 90]}"}" } }
