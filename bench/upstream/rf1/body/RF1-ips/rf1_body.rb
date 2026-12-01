# RF1: an API action rendering JSON, called through the app with different Accept headers, and the
# LookupContext assignment it makes.
require "rails"
require "action_controller/railtie"

class BenchApp < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.eager_load = true
  config.api_only = true
  config.logger = Logger.new(nil)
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
{ "*/*" => "Accept: */*", "application/json" => "Accept: application/json" }.each do |accept, name|
  env = Rack::MockRequest.env_for("http://localhost/items/42", "REMOTE_ADDR" => "127.0.0.1", "HTTP_ACCEPT" => accept)
  UpstreamBench.report("GET /items/42, #{name}") do
    _, _, body = app.call(env.dup)
    body.each { }
    body.close if body.respond_to?(:close)
  end
end

lookup_context = ActionView::LookupContext.new([])
UpstreamBench.report("LookupContext#formats = [\"*/*\"]") { lookup_context.formats = ["*/*"] }
