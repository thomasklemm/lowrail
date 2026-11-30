# frozen_string_literal: true

# RF1, browser Accept: the request-floor app (rf1_floor.rb's setup) with Chrome's navigation Accept header, which
# keeps */* under the 8.2 default strict_accept_header. Run with --gems "".
eval(File.read(File.join(__dir__, "rf1_floor.rb")).split("\napp = Rails.application").first)
app = Rails.application
accept = "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8,application/signed-exchange;v=b3;q=0.7"
template = Rack::MockRequest.env_for("http://localhost/items/42", "REMOTE_ADDR" => "127.0.0.1",
  "HTTP_HOST" => "localhost", "HTTP_USER_AGENT" => "Mozilla/5.0", "HTTP_ACCEPT" => accept)
UpstreamBench.report("GET /items/42, browser Accept") do
  status, _headers, body = app.call(template.dup)
  raise "HTTP #{status}" unless status == 200
  body.each { }
  body.close if body.respond_to?(:close)
end
