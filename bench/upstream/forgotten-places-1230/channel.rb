# frozen_string_literal: true

require "action_cable"
require "active_support/all"
require "rack/mock"

ActionCable.server.config.cable = { "adapter" => "test" }
ActionCable.server.config.logger = Logger.new(nil)

class StatusChannel < ActionCable::Channel::Base
  def subscribed
    transmit true
    transmit false
  end
end

class StatusChannelTest < ActionCable::Channel::TestCase
  def test_status
    subscribe
    frames = (respond_to?(:socket, true) ? socket : connection).transmissions
    p frames.select { |frame| frame.key?("message") }.pluck("message")
    p transmissions
  end
end

StatusChannelTest.new("test_status").test_status
