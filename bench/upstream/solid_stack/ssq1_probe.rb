require File.expand_path("test/dummy/config/environment")

abort unless Rails.env.test? && %w[test_queue db/test_queue.sqlite3].include?(SolidQueue::Record.connection_db_config.database)

ActiveSupport.on_load(:solid_queue_record) do
  after_create do
    if is_a?(SolidQueue::Job) && queue_name == "reenter"
      SolidQueue::Job.find(id).prepare_for_execution
    elsif is_a?(SolidQueue::Job) && queue_name == "self"
      prepare_for_execution
    elsif is_a?(SolidQueue::ReadyExecution) && queue_name == "rollback"
      raise ActiveRecord::Rollback
    end
  end
end

class Plain < ActiveJob::Base
  self.enqueue_after_transaction_commit = false
end

class Nested < Plain
  after_enqueue { Plain.perform_later("inside") }
end

class Limited < Plain
  limits_concurrency to: 1, key: ->(key) { key }
end

class Discard < Plain
  limits_concurrency to: 1, key: ->(key) { key }, on_conflict: :discard
end

J = SolidQueue::Job
R = SolidQueue::ReadyExecution
S = SolidQueue::ScheduledExecution

def probe(name)
  J.delete_all
  SolidQueue::Semaphore.delete_all
  result = yield
  puts [name, result, J.order(:id).map(&:status)].inspect
rescue => e
  puts [name, e.class.name, e.cause&.class&.name].inspect
end

probe(:nested) { Nested.perform_later.successfully_enqueued? }
probe(:limited) { 2.times.map { Limited.perform_later("a").successfully_enqueued? } }
probe(:discard) { 2.times.map { !!Discard.perform_later("a") } }
probe(:bulk) do
  jobs = [Plain.new, Plain.new.set(wait: 1.hour), Limited.new("b"), Limited.new("b")]
  ActiveJob.perform_all_later(jobs)
  jobs.map { |job| job.successfully_enqueued? && !!job.provider_job_id }
end
probe(:commit) { J.transaction { Plain.perform_later.successfully_enqueued? } }
probe(:rollback) { J.transaction { Plain.perform_later; raise ActiveRecord::Rollback } }
probe(:callback_rollback) { Plain.set(queue: "rollback").perform_later.successfully_enqueued? }
probe(:override) do
  Class.new(J) do
    def dispatch
      super
    end
  end.create!(queue_name: "q", class_name: "Plain").status
end
probe(:retry) do
  Plain.perform_later
  id = R.sole.id
  J.sole.failed_with(RuntimeError.new("retry"))
  J.sole.retry
  [id == R.sole.id, SolidQueue::FailedExecution.count]
end
probe(:release) do
  Plain.perform_later
  id = R.sole.id
  worker = SolidQueue::Process.register(kind: "Worker", pid: 42, name: SecureRandom.uuid)
  SolidQueue::ClaimedExecution.create!(job: J.sole, process: worker).release
  worker.destroy!
  [id == R.sole.id, SolidQueue::ClaimedExecution.count]
end
probe(:dispatch) do
  Plain.perform_later
  id = R.sole.id
  J.sole.dispatch
  id == R.sole.id
end
[false, true].each do |later|
  at = later ? 1.hour.from_now : Time.current
  klass = later ? S : R
  probe([:autosave, later]) do
    job = J.create!(queue_name: "q", class_name: "Plain", scheduled_at: at) do |j|
      later ? j.build_scheduled_execution : j.build_ready_execution
    end
    id = klass.sole.id
    job.prepare_for_execution
    klass.sole.id == id
  end
  probe([:same_instance, later]) do
    job = J.create!(queue_name: "q", class_name: "Plain", scheduled_at: at)
    id = klass.sole.id
    job.prepare_for_execution
    klass.sole.id == id
  end
  probe([:reenter, later]) { Plain.set(queue: "reenter", wait_until: at).perform_later.successfully_enqueued? }
  probe([:self, later]) { Plain.set(queue: "self", wait_until: at).perform_later.successfully_enqueued? }
end

if ENV.fetch("TARGET_DB") == "postgres"
  probe(:lock_timeout) do
    ready = Queue.new
    release = Queue.new
    locker = Thread.new do
      J.transaction do
        J.lease_connection.execute("LOCK solid_queue_ready_executions IN ACCESS EXCLUSIVE MODE")
        ready << true
        release.pop
      end
    end
    ready.pop
    J.transaction do
      J.lease_connection.execute("SET LOCAL lock_timeout = '50ms'")
      begin
        Plain.perform_later
      rescue J::EnqueueError => e
        [e.cause.class.name, J.count]
      end
    end
  ensure
    release << true
    locker.join
  end
end
