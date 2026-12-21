# frozen_string_literal: true

require "active_support"
require "action_view"
require "action_controller"

I18n.backend.store_translations(:en, {
  hello: "Hello world",
  greeting: "Hello %{name}",
})

class Th1View
  include ActionView::Helpers::TranslationHelper
  def initialize
    @virtual_path = "items/show"
  end
end

class Th1Controller < AbstractController::Base
  include AbstractController::Translation
  def controller_path = "items"
  def action_name = "show"
end

VIEW = Th1View.new
CTRL = Th1Controller.new

UpstreamBench.report("view t(:hello)") { VIEW.translate(:hello) }
