# frozen_string_literal: true

require "action_controller"
require "rack/mock"

[{ if: [:signed_in?].freeze }, { only: :show, if: [:signed_in?].freeze },
 { except: :show, unless: [:signed_in?].freeze }].each do |options|
  Class.new(ActionController::Base) { before_action :audit, **options }
  p :ok
rescue FrozenError => error
  p [error.class, error.backtrace.first]
end

class PostsController < ActionController::Base
  conditions = [:signed_in?]
  before_action :load_post, only: :show, if: conditions
  before_action :audit, if: conditions

  def index = render(plain: @audited ? "audited" : "missed")
  def show = head(:ok)

  private
    def signed_in? = true
    def load_post = nil
    def audit = @audited = true
end

p Rack::MockRequest.new(PostsController.action(:index)).get("/").body
