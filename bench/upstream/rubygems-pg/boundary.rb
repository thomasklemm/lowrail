# frozen_string_literal: true

require_relative "../census/harness"
RailsCensus.boot("rubygems")

class Conditions < Hash
  def transform_keys(&block)
    self.class[super]
  end

  def flat_map(&block)
    parts = super
    Thread.current[:parts] = parts
    parts
  end
end

left = Rubygem.where(Conditions[name: "rubygem0"])
parts = Thread.current.fetch(:parts)
combined = left.or(Rubygem.where(name: "rubygem0"))
parts.clear
raise unless left.count == 3 && combined.count == 1
puts "Clearing the source removes the original filter but leaves the OR filtered."

left = Rubygem.where(Conditions[name: "rubygem0"])
parts = Thread.current.fetch(:parts)
def parts.-(other)
  raise ArgumentError, "empty subtraction" if other.empty?
  super
end
begin
  left.or(Rubygem.all)
  raise "skipped subtraction"
rescue ArgumentError => e
  raise unless e.message == "empty subtraction"
  puts "OR with an unfiltered relation calls the predicate array's subtraction."
end
