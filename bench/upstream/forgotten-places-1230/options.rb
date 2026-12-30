# frozen_string_literal: true

# Run with the checkout's activesupport/lib and actionview/lib first on the load path.
require "active_support/all"
require "action_view"
include ActionView::Helpers::FormOptionsHelper

class Choices
  include Enumerable
  def initialize(rows) = @rows = rows
  def each(&block) = @rows.each(&block)
end

class Label < String; end
class Rows < Array; end
class Choice
  def initialize(value) = @value = value
  def method_missing(name, ...) = name == :value ? @value : super
  def respond_to_missing?(name, ...) = name == :value || super
  def label = value.to_s
end

rows = [true, false, nil, 0, Label.new("<&").freeze].map { |v| Choice.new(v).freeze }.freeze
[rows, Rows.new(rows).freeze, Choices.new(rows).freeze].each_with_index do |collection, index|
  [:selected, :disabled].each do |kind|
    rows.each_with_index do |target, position|
      calls = []
      predicate = ->(row) { calls << row.value; row.equal?(target) }
      [:value, ->(row) { row.value }].each_with_index do |method, m|
        calls.clear
        html = options_from_collection_for_select(collection, method, :label, kind => predicate)
        raise unless calls == rows.map(&:value) && html.html_safe?
        expected = options_from_collection_for_select(collection, method, :label, kind => target.value)
        raise if html != expected && target.value != false
        p [index, kind, position, m, html == expected]
      end
    end
  end
end

rows = [true, false]
def rows.each(&block) = super(&block)
rows.freeze
begin
  options_from_collection_for_select(rows, :itself, :to_s, ->(v) { raise ArgumentError, "stop" unless v })
rescue ArgumentError => e
  raise unless e.message == "stop"
else
  raise "missing exception"
end

fiber = Fiber.new do
  options_from_collection_for_select(rows, :itself, :to_s, ->(v) { Fiber.yield v; !v })
end
raise unless fiber.resume == true && fiber.resume == false
puts fiber.resume
