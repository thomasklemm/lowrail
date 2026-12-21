# frozen_string_literal: true

class Parent
  def check(allow_retry:, reconnectable:) = allow_retry && !reconnectable
end

class Bare < Parent
  def check(allow_retry:, reconnectable:) = super
end

class Explicit < Parent
  def check(allow_retry:, reconnectable:) = super(allow_retry:, reconnectable:)
end

puts RUBY_DESCRIPTION, RUBY_REVISION
[Bare, Bare, Explicit].each do |klass|
  puts RubyVM::InstructionSequence.of(klass.instance_method(:check)).disasm.lines.grep(/newhash|invokesuper/)
  instance = klass.new
  call = -> { instance.check(reconnectable: false, allow_retry: true) }
  20_000.times { raise unless call.call }
  GC.start
  GC.disable
  counts = [1000, 10_000, 20_000].map do |n|
    before = GC.stat(:total_allocated_objects)
    n.times { call.call }
    GC.stat(:total_allocated_objects) - before
  end
  GC.enable
  p [klass, counts, (counts.last - counts[1]) / 10_000.0]
end
