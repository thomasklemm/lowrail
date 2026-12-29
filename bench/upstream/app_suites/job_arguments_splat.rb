# RAILS=path ruby job_arguments_splat.rb
# An app or gem that splats job.arguments into its own method, lambda or callback (rubygems.org, Solid Queue's
# concurrency keys). 8.1 passes the job's keyword arguments as keywords; exit 1 if any case loses them.
$LOAD_PATH.unshift(*%w[activesupport activejob activemodel activerecord].map { File.join(ENV.fetch("RAILS"), _1, "lib") })
require "active_support/all"
require "active_job"
ActiveJob::Base.logger = Logger.new(nil)
ActiveJob::Base.queue_adapter = :inline
class KeywordJob < ActiveJob::Base
  def perform(id, notify: :default) = [id, notify]
end
def audit(id, notify: :default) = [id, notify]
KEY = ->(id, notify: :default) { [id, notify] }
job = KeywordJob.new(1, notify: false)
restored = KeywordJob.deserialize(job.serialize).tap { _1.send(:deserialize_arguments_if_needed) }
failed = false
puts ActiveJob.gem_version
{ "new job" => job, "deserialized job" => restored }.each do |label, j|
  { "method(*arguments)" => -> { audit(*j.arguments) }, "instance_exec(*arguments, &lambda)" => -> { j.instance_exec(*j.arguments, &KEY) },
    "job.perform(*arguments)" => -> { j.perform(*j.arguments) },
    "job_class.new(*arguments).perform_now" => -> { KeywordJob.new(*j.arguments).perform_now } }.each do |name, call|
    puts "#{label}, #{name}: #{call.call.inspect}"
  rescue ArgumentError => e
    failed = true
    puts "#{label}, #{name}: ArgumentError: #{e.message}"
  end
end
puts "Hash.ruby2_keywords_hash?(arguments.last): #{Hash.ruby2_keywords_hash?(job.arguments.last)}"
exit(failed ? 1 : 0)
