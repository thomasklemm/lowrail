# frozen_string_literal: true

require_relative "../census8/cpu_harness"
require ENV.fetch("CENSUS_CPU_EXT")
app, output = ARGV
RailsCensus.boot(app)
abort "methods generated before fork" if ActiveRecord::Base.descendants.any?(&:attribute_methods_generated?)
GC.start
pid = fork do
  ENV.update("CENSUS_WARMUP" => "0", "CENSUS_REQUESTS" => "1", "CENSUS_CPU_INTERVAL" => "4096")
  ops = nil
  segments = {
    first: -> { RailsCensus::Client.new.get("/", expect: (200..399).to_a) },
    cycle: -> {
      ops = RailsCensus.workloads(app).reject { %i[job mailer].include?(_1.kind) }
      ops.each { |op| op.call.call; RailsCensus.reset_side_effects }
    },
    warm: -> { ops.each { |op| op.call.call; RailsCensus.reset_side_effects } }
  }
  rows = segments.map do |name, run|
    w = RailsCensus.cpu_measure(RailsCensus::Op.new(name, :worker, run), reset: false)
    w[:generated] = ActiveRecord::Base.descendants.count(&:attribute_methods_generated?)
    w
  end
  File.write(output, JSON.generate(app: app, rails: RailsCensus.rails_sha, ruby: RUBY_DESCRIPTION, workloads: rows), mode: "wx")
  exit! 0
end
Process.wait(pid)
abort "worker failed" unless $?.success?
