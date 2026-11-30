# Differential probe for RF4: Request#request_parameters and the rack.request.* env keys on base Rails main and
# on the measurement-only nopost upper bound, across request shapes a bodyless-GET shortcut must not change.
#   BUNDLE_GEMFILE=<app>/Gemfile.<tree> ruby -rbundler/setup post_probe.rb   (prints one JSON line per case)
require "json"
require "stringio"
require "action_dispatch"
require "puma/null_io"

def env_for(method, body: nil, input: :default, **headers)
  env = Rack::MockRequest.env_for("/x", method: method, input: body)
  env.delete("CONTENT_LENGTH") if headers.delete(:no_length)
  env.delete("CONTENT_TYPE") unless headers.key?(:type)
  env["CONTENT_TYPE"] = headers.delete(:type) if headers.key?(:type)
  env["rack.input"] = input unless input == :default
  env.delete("rack.input") if input.nil?
  headers.each { |k, v| env[k] = v }
  env
end

cases = {
  "GET, Puma NullIO" => env_for("GET", input: Puma::NullIO.new),
  "GET, no rack.input" => env_for("GET", input: nil),
  "HEAD, Puma NullIO" => env_for("HEAD", input: Puma::NullIO.new),
  "POST form, length set" => env_for("POST", body: "a=1&b[c]=2", type: "application/x-www-form-urlencoded"),
  "POST, no type, length set" => env_for("POST", body: "a=1"),
  "POST, no type, no length" => env_for("POST", body: "a=1", no_length: true),
  "POST form, no length" => env_for("POST", body: "a=1", type: "application/x-www-form-urlencoded", no_length: true),
  "POST form, chunked" => env_for("POST", body: "a=1", type: "application/x-www-form-urlencoded", no_length: true,
    "HTTP_TRANSFER_ENCODING" => "chunked"),
  "GET form body, length set" => env_for("GET", body: "a=1", type: "application/x-www-form-urlencoded"),
  "POST JSON" => env_for("POST", body: '{"a":1}', type: "application/json"),
  "POST text/plain" => env_for("POST", body: "a=1", type: "text/plain"),
  "POST form, depth 40" => env_for("POST", body: "a#{'[x]' * 40}=1", type: "application/x-www-form-urlencoded"),
}
cases.each do |name, env|
  request = ActionDispatch::Request.new(env)
  result = begin
    request.request_parameters.to_h
  rescue => e
    "#{e.class}: #{e.message[0, 60]}"
  end
  keys = env.keys.grep(/\Arack\.request\./).sort
  puts JSON.generate(case: name, params: result, rack_keys: keys)
end
