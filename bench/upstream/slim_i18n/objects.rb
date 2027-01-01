# frozen_string_literal: true

# Objects per README call, one line: I18N_LIB=DIR/lib ruby objects.rb
require_relative "setup"
puts README_CALLS.map { |name, call|
  3000.times { call.call }
  GC.start
  GC.disable
  a, b = [1000, 2000].map { |n| s = GC.stat(:total_allocated_objects); n.times { call.call }; GC.stat(:total_allocated_objects) - s }
  GC.enable
  "#{name}: #{(b - a) / 1000.0}"
}.join("  ")
