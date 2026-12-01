# Whole requests of the request-floor app through Rails.application.call, with the env Puma builds for a
# bodyless GET (rack.input is Puma::NullIO, no CONTENT_LENGTH or CONTENT_TYPE), logging as generated (STDOUT to
# /dev/null, sync). For script/upstream-bench with --gems "": the side's Rails tree picks the app's Gemfile.
#   RF4_APP=~/w/rf4/floorapp script/upstream-bench --gems "" --base ~/w/rf4/rails --candidate ~/w/rf4/rails-pfmemo ...
tree = ENV.fetch("UPSTREAM_BENCH_TREE")
app = File.expand_path(ENV.fetch("RF4_APP", "~/w/rf4/floorapp"))
ENV["BUNDLE_GEMFILE"] = File.join(app, "Gemfile.#{File.basename(tree)}")
ENV["RAILS_ENV"] = "production"
ENV["SECRET_KEY_BASE_DUMMY"] = "1"
ENV["DISABLE_BOOTSNAP"] = "1"
# The app logs to STDOUT; the worker reports on a copy of it.
$stdout = STDOUT.dup
STDOUT.reopen(File::NULL, "w")
STDOUT.sync = true
require "bundler/setup"
require File.join(app, "config/application")
# Generated production config turns YJIT on at boot; the worker's mode comes from its command line instead.
Rails.application.config.yjit = false
require File.join(app, "config/environment")
require "puma/null_io"
raise "wrong Rails tree" unless Gem.loaded_specs["actionpack"].full_gem_path.start_with?(tree)

rails = Rails.application
input = Puma::NullIO.new
envs = ["/items/42", "/items/42?page=2&per_page=20", "/ok"].to_h do |uri|
  path, query = uri.split("?")
  [uri, {
    "GATEWAY_INTERFACE" => "CGI/1.2", "HTTP_ACCEPT" => "*/*", "HTTP_HOST" => "localhost",
    "HTTP_USER_AGENT" => "k6/0.50", "PATH_INFO" => path, "QUERY_STRING" => query.to_s, "REMOTE_ADDR" => "127.0.0.1",
    "REQUEST_METHOD" => "GET", "REQUEST_PATH" => path, "REQUEST_URI" => uri, "SCRIPT_NAME" => "",
    "SERVER_NAME" => "localhost", "SERVER_PORT" => "80", "SERVER_PROTOCOL" => "HTTP/1.1", "SERVER_SOFTWARE" => "puma",
    "rack.errors" => $stderr, "rack.input" => input, "rack.multiprocess" => false, "rack.multithread" => true,
    "rack.run_once" => false, "rack.url_scheme" => "http", "rack.version" => [1, 6],
  }.freeze]
end

envs.each do |uri, base_env|
  UpstreamBench.report("GET #{uri}") do
    env = base_env.dup
    env["rack.after_reply"] = []
    finished = env["rack.response_finished"] = []
    status, headers, body = rails.call(env)
    body.each { }
    body.close
    finished.each { |callback| callback.call(env, status, headers, nil) }
    raise "status #{status}" unless status == 200
  end
end
