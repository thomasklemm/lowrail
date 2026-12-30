# frozen_string_literal: true

require "action_controller"
require "action_dispatch"
require "action_view"
require "rack/mock"
require "rack/common_logger"
require "stringio"

%w[missing-public-dir actionpack/test/fixtures/public].each do |path|
  log = StringIO.new
  app = ->(_) { raise ActionController::RoutingError, "missing" }
  errors = Rack::CommonLogger.new(ActionDispatch::PublicExceptions.new(path), log)
  response = Rack::MockRequest.new(ActionDispatch::ShowExceptions.new(app, errors)).get("/missing")
  p [path, response.status, response.body.empty?, log.string.lines.size]
end
