# What the app receives from integration test requests: verbs, params, as:, headers, sessions and redirects.
require "action_controller"
require "action_dispatch"
require "active_support/messages/rotation_configuration"
require "active_support/key_generator"
require "active_support/test_case"
require "active_support/testing/autorun"
require "action_dispatch/testing/integration"
Minitest.define_singleton_method(:autorun) { }
APP = ActionDispatch::Cookies.new(ActionDispatch::Session::CookieStore.new(->(env) {
  req = ActionDispatch::Request.new(env)
  case req.path
  when "/redirect", "/redirect307", "/redirect303"
    [{ "/redirect" => 302, "/redirect307" => 307, "/redirect303" => 303 }[req.path], { "location" => "http://www.example.com/echo?from=r", "content-type" => "text/html" }, []]
  else
    body = req.body&.read.to_s.gsub(/-{2,}[\w-]+/, "BOUNDARY")
    seen = [req.request_method, env["REQUEST_METHOD"], req.fullpath, body, req.content_type.to_s, env["CONTENT_LENGTH"].to_s, env["HTTP_ACCEPT"], env["HTTP_X_HTTP_METHOD_OVERRIDE"], env["HTTP_REFERER"], env["HTTP_X_REQUESTED_WITH"], env["HTTP_HOST"], env["rack.url_scheme"], env["HTTP_X_A"], env["my.env"], (req.GET rescue $!.class), (req.POST rescue $!.class)]
    [200, { "content-type" => "application/json" }, [JSON.generate(seen)]]
  end
}, key: "_s"))
APP2 = ->(env) { env["action_dispatch.secret_key_base"] = "a" * 64; env["action_dispatch.key_generator"] = ActiveSupport::KeyGenerator.new("a" * 64, iterations: 1); env["action_dispatch.cookies_rotations"] = ActiveSupport::Messages::RotationConfiguration.new; env["action_dispatch.request.parameter_parsers"] = nil; APP.call(env) }
class T < ActionDispatch::IntegrationTest
  self.app = APP2
end
def show(name)
  t = T.new("x"); t.instance_variable_set(:@integration_session, nil)
  out = begin
    yield t
    t.response.body
  rescue Exception => e
    "#{e.class}: #{e.message[0, 100]}"
  end
  puts "#{name} => #{out}"
end
file = -> { Rack::Test::UploadedFile.new(StringIO.new("data"), "text/plain", original_filename: "a.txt") }
params = { none: nil, empty: {}, hash: { a: 1, "b" => [1, 2], c: { d: nil } }, string: "a=1&b=2", json: '{"a":1}', blank: "", upload: -> { { f: file.call, a: 1 } }, bool: { t: true, f: false }, array: [1, 2] }
verbs = [:get, :post, :patch, :put, :delete, :head, :options]
ases = [nil, :json, :html, :turbo_stream, :xml]
headers = { none: nil, type: { "CONTENT_TYPE" => "application/json" }, type2: { "Content-Type" => "application/vnd.api+json" }, accept: { "Accept" => "text/csv", "X-A" => "1" } }
verbs.product(params.to_a, ases, headers.to_a, ["/echo", "/echo?q=1", "https://other.example/echo"]).each do |verb, (pn, pv), as, (hn, hv), path|
  pv = pv.call if pv.respond_to?(:call)
  opts = { params: pv, headers: hv&.dup, as: as }.compact
  show("#{verb} #{pn} as=#{as.inspect} h=#{hn} #{path}") { |t| t.integration_session.public_send(verb, path, **opts) }
end
[:get, :post, :head, "GET", "POST", "get", "HEAD", :GET, :trace].product([nil, { a: 1 }, "raw"], [nil, :json]).each do |m, pv, as|
  show("process #{m.inspect} #{pv.inspect} as=#{as.inspect}") { |t| t.integration_session.process(m, "/echo", params: pv, as: as) }
end
show("xhr") { |t| t.get "/echo", xhr: true, params: { a: 1 } }
show("env") { |t| t.post "/echo", env: { "my.env" => "x", "CONTENT_TYPE" => "text/plain" }, params: "raw" }
show("frozen headers") { |t| t.get "/echo", headers: { "X-A" => "1" }.freeze }
show("frozen headers json") { |t| t.get "/echo", headers: { "X-A" => "1" }.freeze, params: { a: 1 }, as: :json }
%w[/redirect /redirect307 /redirect303].product([:get, :post, :patch], [nil, :json]).each do |path, verb, as|
  show("follow #{path} #{verb} #{as.inspect}") { |t| t.public_send(verb, path, params: { a: 1 }, as: as); t.follow_redirect! }
  show("follow #{path} #{verb} #{as.inspect} opts") { |t| t.public_send(verb, path); t.follow_redirect!(headers: { "X-A" => "2" }, params: { z: 1 }, as: as) }
end
h = { "X-A" => "1" }
show("follow keeps the caller's headers") { |t| t.get "/redirect"; t.follow_redirect!(headers: h) }
puts "caller headers after follow: #{h}"
show("options runner") { |t| t.options "/echo"; }
show("get_via positional") { |t| t.get "/echo", { a: 1 } }
show("open_session") { |t| t.open_session { |s| s.get "/echo", params: { a: 1 }, as: :json; puts s.response.body }; t.get "/echo" }
T.register_encoder(:csvx, param_encoder: ->(p) { p.inspect }, response_parser: ->(b) { b }) rescue puts "register: #{$!.class}"
Mime::Type.register "text/csvx", :csvx
T.register_encoder(:csvx, param_encoder: ->(p) { "enc:#{p}" }, response_parser: ->(b) { "parsed" })
verbs.product([nil, "p"]).each { |v, pv| show("custom encoder #{v} #{pv.inspect}") { |t| t.public_send(v, "/echo", params: pv, as: :csvx) } }
