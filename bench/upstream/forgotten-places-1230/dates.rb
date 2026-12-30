# frozen_string_literal: true

require "action_view"
require "action_controller"

view = ActionView::Base.empty
[Date.new(2024, 2, 29), Time.utc(2024, 2, 29)].product(
  [nil, false, :short, "%Y", :missing], [Hash, ActiveSupport::HashWithIndifferentAccess], [:label, :text, :block]
).each_with_index do |(date, format, type, mode), i|
  options = type.new.merge!(format: format, title: "<today>", datetime: "override")
  2.times do |n|
    text = mode == :text ? ["<now>"] : []
    block = proc { "block" } if mode == :block
    result = view.time_tag(date, *text, options, &block)
    p [i, n, result, result.html_safe?]
  rescue StandardError => e
    p [i, n, e.class]
  end
end
