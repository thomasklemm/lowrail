# Real Kafka: the server stops while a cursor job runs; the job must interrupt itself with reason
# :stopping and send its resume, with the saved cursor, to the topic.
ENV["KARAFKA_CLI"] = "true"
Bundler.require(:default)
require "tempfile"
require "active_job"
require "active_job/karafka"
ActiveJob::Base.extend Karafka::ActiveJob::JobExtensions
ActiveJob::Base.queue_adapter = :karafka
setup_karafka { |config| config.concurrency = 1 }
draw_routes { active_job_topic DT.topic }

class SlowJob < ActiveJob::Base
  include ActiveJob::Continuable
  queue_as DT.topic
  self.resume_options = { wait: 0 }
  def perform
    DT[:runs] << true
    step(:items, start: 0) { |s| (s.cursor...100).each { |i| DT[:items] << i; sleep 0.05; s.advance! } }
  end
end
ActiveSupport::Notifications.subscribe("interrupt.active_job") { |*, p| DT[:reasons] << p[:reason] }
SlowJob.perform_later
start_karafka_and_wait_until { DT[:items].size >= 5 }
messages = Karafka::Admin.read_topic(DT.topic, 0, 50).map { |m| JSON.parse(m.raw_payload)["continuation"] }
$stderr.puts "RESULT runs=#{DT[:runs].size} items=#{DT[:items].size} reasons=#{DT[:reasons].inspect} messages=#{messages.inspect}"
