$LOAD_PATH.unshift(*%w[activesupport activejob activemodel activerecord].map { File.join(ENV.fetch("RAILS"), _1, "lib") })
require "active_support/all"; require "active_job"; require "active_job/arguments"
ActiveJob::Base.logger = Logger.new(nil); ActiveJob::Base.queue_adapter = :inline
SEEN=[]
class KJ < ActiveJob::Base; def perform(id, notify: :default) = SEEN << [id, notify]; end
def m(id, notify: :default) = [id, notify]
L = ->(id, notify: :default) { [id, notify] }
def y(j) = yield(*j.arguments)
j = KJ.new(1, notify: false); puts ActiveJob.gem_version
{ "perform_later" => -> { KJ.perform_later(*j.arguments); SEEN.last }, "new.perform_now" => -> { KJ.new(*j.arguments).perform_now; SEEN.last },
  "perform_now" => -> { KJ.perform_now(*j.arguments); SEEN.last }, "job.perform" => -> { j.perform(*j.arguments); SEEN.last },
  "method" => -> { m(*j.arguments) }, "lambda" => -> { L.call(*j.arguments) }, "plain block" => -> { y(j) { |id, notify: :default| [id, notify] } },
}.each { |n,c| puts "#{n}: #{(c.call.inspect rescue "#{$!.class}: #{$!.message}")}" }
