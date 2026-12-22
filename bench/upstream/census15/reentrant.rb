# frozen_string_literal: true

require_relative "aip1"

class PausingTitle < ActiveRecord::Type::String
  def deserialize(value)
    Fiber.yield(:deserialize) if Thread.current[:pause]
    super
  end

  def serialize(value)
    Fiber.yield(:serialize) if Thread.current[:pause]
    super
  end
end

class Story < Article
  attribute :title, PausingTitle.new
end

class Values < Hash
  def each_pair = raise("iterated caller hash")
  def keys = raise("read caller keys")
end

%i[attributes attributes_for_database attributes_before_type_cast as_json].each do |method|
  %i[mutable frozen].each do |state|
    values = Values["id" => 1, "title" => "memo", "views" => 2, "extra" => "x", "別" => nil]
    def values.to_hash = raise("converted caller hash")
    record = Story.instantiate(values.freeze)
    record.freeze if state == :frozen
    fiber = Fiber.new do
      Thread.current[:pause] = true
      [record.attribute_names, record.public_send(method), record.attribute_names, record.public_send(method)]
    end
    events = []
    while fiber.alive?
      events << fiber.resume
      next unless fiber.alive?
      begin
        record.views = 39
      rescue FrozenError => e
        events << [e.class.name, e.message]
      end
    end
    puts JSON.generate([method, state, events])
  end
end
