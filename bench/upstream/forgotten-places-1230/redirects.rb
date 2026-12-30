# frozen_string_literal: true

require "action_controller"
require "action_dispatch/middleware/flash"
require "action_view"
require "rack/mock"

[ActionController::Base, ActionController::API].each do |parent|
  controller = Class.new(parent) do
    self.action_on_open_redirect = :raise
    def url_for(options) = "/posts?#{options.to_query}"
    def index
      redirect_to(*request.env.fetch("args"))
      response.headers["x-result"] = [flash[:notice], flash[:undo]].inspect if respond_to?(:flash)
    end
  end
  app = Rack::MockRequest.new(controller.action(:index))
  ["/posts", "https://other.example.org/posts", { page: 2, status: :see_other }, proc { "/posts" }].product(
    [{}, { status: 301, notice: "Saved", flash: { undo: true } }, { allow_other_host: true },
     { allow_other_host: false }, Hash.new(true), { notice: false }.with_indifferent_access]
  ).each_with_index do |(url, options), i|
    args = [url.dup, options.dup]
    %i[first shared fresh frozen].each do |mode|
      args = [url.dup, options.dup] if mode == :fresh || mode == :frozen
      args.each(&:freeze) if mode == :frozen
      response = app.get("/", "args" => args)
      p [parent.name, i, mode, response.status, response["location"], response["x-result"]]
    rescue StandardError => e
      p [parent.name, i, mode, e.class]
    end
  end
end
