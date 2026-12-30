# frozen_string_literal: true

require "action_controller"
require "active_model"
require "active_job"
require "rack/mock"

class Conditions < Array; end
class WrappedConditions
  def initialize(log) = @log = log
  private def to_ary
    @log << :convert
    [:enabled?]
  end
end

[:only, :except].product([:if, :unless], [:index, :show], [true, false]).each do |scope, key, action, enabled|
  log = []
  [nil, :enabled?, [:enabled?], Conditions.new([:enabled?]), WrappedConditions.new(log), -> { enabled }].each_with_index do |condition, i|
    log.clear
    klass = Class.new(ActionController::Base) do
      before_action :audit, scope => :show, key => condition
      define_method(:enabled?) { log << :check; enabled }
      define_method(:audit) { log << :audit }
      def index = head(:ok)
      def show = head(:ok)
    end
    Rack::MockRequest.new(klass.action(action)).get("/")
    p [scope, key, action, enabled, i, log]
  end
end

conditions = [:enabled?].freeze
contexts = [:update, :create].freeze
Class.new do
  include ActiveSupport::Callbacks
  define_callbacks :save, scope: [:kind, :name].freeze
  set_callback :save, :before, :audit, if: conditions, unless: conditions
  skip_callback :save, :before, :audit, if: conditions, unless: conditions
end
Class.new do
  include ActiveModel::Validations
  include ActiveModel::Validations::Callbacks
  extend ActiveModel::Callbacks
  define_model_callbacks :save, only: [:before, :after].freeze
  after_save :audit, if: conditions, unless: conditions
  [:validate, :before_validation, :after_validation].each do |name|
    public_send(name, :audit, on: contexts, except_on: contexts, if: conditions, unless: conditions)
  end
end
Class.new(ActiveJob::Base) do
  %i[before_enqueue around_enqueue after_enqueue before_perform around_perform after_perform].each do |name|
    public_send(name, :audit, if: conditions, unless: conditions)
  end
end
