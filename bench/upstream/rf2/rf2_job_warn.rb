# frozen_string_literal: true

# RF2 on Active Job: one enqueue and one execute of a serialized job (as a worker runs it), in a production-like
# app whose logger writes to /dev/null at RF2_LOG_LEVEL (info or warn). Tree from UPSTREAM_BENCH_TREE.
tree = ENV.fetch("UPSTREAM_BENCH_TREE")
%w[activesupport activemodel activejob actionpack railties globalid].each { |g| d = File.join(tree, g, "lib"); $LOAD_PATH.unshift(d) if File.directory?(d) }
ENV["RAILS_ENV"] = "production"
require "rails"
require "active_job/railtie"
require "json"

class BenchApp < Rails::Application
  config.load_defaults Rails::VERSION::STRING.to_f
  config.root = __dir__
  config.eager_load = false
  config.secret_key_base = "x" * 64
  config.logger = ActiveSupport::Logger.new(File::NULL)
  config.log_level = "warn".to_sym
end
BenchApp.initialize!

module ActiveJob::QueueAdapters
  class JsonQueueAdapter < AbstractAdapter
    attr_reader :payloads
    def initialize = @payloads = []
    def enqueue(job) = (@payloads.clear; @payloads << JSON.dump(job.serialize))
    def enqueue_at(job, _timestamp) = enqueue(job)
  end
end

class WelcomeJob < ActiveJob::Base
  self.queue_adapter = :json_queue
  def perform(user_id, notify:) = nil
end

adapter = WelcomeJob.queue_adapter
WelcomeJob.perform_later(42, notify: true)
serialized = adapter.payloads.last
UpstreamBench.report("job enqueue") { WelcomeJob.perform_later(42, notify: true) }
UpstreamBench.report("job execute") { ActiveJob::Base.execute(JSON.parse(serialized)) }
