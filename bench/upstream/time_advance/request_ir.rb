# frozen_string_literal: true

# One arm of request_ir.sh: a census app with main.rb or branch.rb loaded, warmed, then N calls of one workload inside
# Array#cycle, the only code Callgrind counts.
require_relative "../census/harness"
require_relative "../vm1/jit_stats"
app, patch, name, warmup, calls = ARGV
RailsCensus.boot(app)
require File.join(__dir__, "#{patch}.rb")
op = RailsCensus.workloads(app).find { _1.name == name } or raise "no workload #{name}"
count = 0
call = op.call
block = proc { |c| c.call; count += 1 }
Array.new(Integer(warmup), call).reverse_each(&block)
GC.start
GC.disable
jit = -> { defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled? ? RubyVM::YJIT.runtime_stats.values_at(:compiled_iseq_count, :compiled_block_count, :invalidation_count) : [] }
before = jit.call
objects = GC.stat(:total_allocated_objects)
[call].cycle(Integer(calls), &block)
objects = GC.stat(:total_allocated_objects) - objects
puts "RESULT #{JSON.generate(app:, patch:, name:, warmup:, calls:, requests: count, objects: objects.fdiv(Integer(calls)).round(1), jit_before: before, jit_after: jit.call, ruby: RUBY_DESCRIPTION)}"
