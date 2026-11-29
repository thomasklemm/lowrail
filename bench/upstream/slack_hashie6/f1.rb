# frozen_string_literal: true
# Astra's F1 on SRC1: a subclass whose inherited hook freezes the child before calling super.
require 'slack-ruby-client'
def try
  yield.inspect
rescue Exception => e
  "#{e.class}: #{e.message[0, 70]}"
end
before = Class.new(Slack::Messages::Message) { def self.inherited(child) = (child.freeze; super) }
after = Class.new(Slack::Messages::Message) { def self.inherited(child) = (super; child.freeze) }
puts "freeze before super, ok key | #{try { Class.new(before).new('ok' => true).to_hash }}"
puts "freeze before super, size key | #{try { Class.new(before).new('size' => 7).to_hash }}"
puts "super before freeze, ok key | #{try { Class.new(after).new('ok' => true).to_hash }}"
puts "super before freeze, size key | #{try { Class.new(after).new('size' => 7).to_hash }}"
