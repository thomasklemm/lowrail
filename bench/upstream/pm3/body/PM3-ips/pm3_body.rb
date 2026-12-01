# PM3 body benchmark: an API action rendering JSON in production-like config with logging as a new app generates it
# (TaggedLogging to STDOUT at :info with the request-id tag; STDOUT goes to /dev/null, sync as under Puma).
require "rails"
require "action_controller/railtie"

$stdout = STDOUT.dup
STDOUT.reopen(File::NULL, "w")
STDOUT.sync = true

class BenchApp < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.eager_load = true
  config.api_only = true
  config.logger = ActiveSupport::TaggedLogging.logger(STDOUT)
  config.log_level = :info
  config.log_tags = [:request_id]
  config.secret_key_base = "x" * 64
  config.hosts.clear
  routes.append { get "/items/:id" => "items#show" }
end
BenchApp.initialize!

class ItemsController < ActionController::API
  def show
    render json: { id: params[:id].to_i, name: "Item" }
  end
end

app = Rails.application
env = Rack::MockRequest.env_for("http://localhost/items/42", "REMOTE_ADDR" => "127.0.0.1", "HTTP_ACCEPT" => "application/json")
UpstreamBench.report("GET /items/42") do
  _, _, body = app.call(env.dup)
  body.each { }
  body.close if body.respond_to?(:close)
end
