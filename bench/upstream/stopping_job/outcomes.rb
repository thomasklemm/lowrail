# Runs continuable jobs through a gem's adapter with sending captured in memory, for one Rails tree.
# A run after the first is a resume Active Job asked for; the capture accepts every send. ruby outcomes.rb shoryuken|karafka
gem_name = ARGV.fetch(0)
require "logger"
require "active_job"
require "active_job/continuable" rescue nil
require "active_support/time"
if gem_name == "shoryuken"
  require "shoryuken"
  require "active_job/queue_adapters/shoryuken_adapter"
  adapter = ActiveJob::QueueAdapters::ShoryukenAdapter.new
  $stop = false
  launcher = Object.new
  launcher.define_singleton_method(:stopping?) { $stop }
  Shoryuken::Runner.instance.instance_variable_set(:@launcher, launcher)
else
  ENV["KARAFKA_CLI"] = "true"
  require "karafka"
  require "active_job/karafka"
  adapter = ActiveJob::QueueAdapters::KarafkaAdapter.new
  $stop = false
  Karafka::App.define_singleton_method(:done?) { $stop }
end
$queue = []
adapter.define_singleton_method(:enqueue) { |job, *| $queue << job.serialize }
adapter.define_singleton_method(:enqueue_at) { |job, *| $queue << job.serialize }
ActiveJob::Base.logger = Logger.new(nil)
ActiveJob::Base.queue_adapter = adapter

class Base < ActiveJob::Base
  include ActiveJob::Continuable
  self.resume_options = { wait: 0 }
end
class OneStep < Base; def perform; step(:a) { $done << :a }; end; end
class ThreeSteps < Base; def perform; %i[a b c].each { |n| step(n) { $done << n } }; end; end
class Cursor < Base
  def perform; step(:items, start: 0) { |s| (s.cursor...4).each { |i| $done << i; s.advance! } }; end
end
class CheckpointBeforeProgress < Base
  def perform; step(:a) { |s| $done << :before; s.checkpoint!; $done << :after }; end
end
class ErrorsNotResumed < Base
  self.resume_errors_after_advancing = false
  def perform; %i[a b c].each { |n| step(n) { $done << n } }; end
end
class StopAfterTwo < Base
  def perform
    step(:items, start: 0) { |s| (s.cursor...4).each { |i| $done << i; $stop = (i == 1 && !$stopped && ($stopped = true)); s.advance! } }
  end
end
$reasons = []
ActiveSupport::Notifications.subscribe("interrupt.active_job") { |*, payload| $reasons << payload[:reason] }

puts "#{gem_name} on Active Job #{ActiveJob.version}, stopping? arity #{adapter.method(:stopping?).arity}, returns #{adapter.stopping?.inspect}"
[OneStep, ThreeSteps, Cursor, CheckpointBeforeProgress, ErrorsNotResumed, StopAfterTwo].each do |job|
  $done, $stop, $stopped, runs, error = [], false, false, 0, nil
  $reasons.clear
  $queue << job.new.serialize
  while (data = $queue.shift) && runs < 20
    runs += 1
    $stop = false
    begin ActiveJob::Base.execute(data)
    rescue Exception => e then error = "#{e.class}: #{e.message}" end
  end
  puts format("%-25s runs=%d done=%p interrupts=%p %s", job, runs, $done, $reasons, error ? "FAILED #{error}" : (data ? "RUN LIMIT" : "finished"))
end
