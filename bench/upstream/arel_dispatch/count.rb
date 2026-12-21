# frozen_string_literal: true

require_relative "../census/harness"
app, path = ARGV
RailsCensus.boot(app)
rows = []
counts = Hash.new(0)
nodes = []
trace = TracePoint.new(:call) do |t|
  case t.method_id
  when :visit
    next unless t.defined_class == Arel::Visitors::Visitor
    klass = t.binding.local_variable_get(:object).class
    collector = t.binding.local_variable_get(:collector)
    nodes << [klass.name, t.self.send(:dispatch).fetch(klass), collector.class.name]
  when :compile
    counts[:compile] += 1 if t.defined_class == Arel::Visitors::ToSql
  when :execute
    counts[:execute] += 1 if t.defined_class == ActiveRecord::StatementCache
  when :cacheable_query
    counts[:build] += 1 if t.self.is_a?(ActiveRecord::ConnectionAdapters::AbstractAdapter)
  end
end
RailsCensus.workloads(app).each do |op|
  next unless op.name.start_with?("GET ", "perform ")
  run = -> { op.call.call; RailsCensus.reset_side_effects }
  10.times { run.call }
  2.times do
    counts.clear
    nodes.clear
    subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |*, payload|
      next if payload[:name] == "SCHEMA"
      counts[:sql] += 1
      counts[:cached] += 1 if payload[:cached]
    end
    trace.enable(target_thread: Thread.current) { run.call }
    ActiveSupport::Notifications.unsubscribe(subscriber)
    rows << { workload: op.name, counts: counts.dup, visits: nodes.size, nodes: nodes.dup }
  end
end
File.write(path, JSON.generate(app: app, rails: RailsCensus.rails_sha, ruby: RUBY_DESCRIPTION,
  lock: Digest::SHA256.file(ENV.fetch("BUNDLE_GEMFILE") + ".lock").hexdigest, rows: rows))
