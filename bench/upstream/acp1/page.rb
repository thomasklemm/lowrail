# frozen_string_literal: true

require "json"
rails = ENV.fetch("UPSTREAM_BENCH_TREE")
$LOAD_PATH.unshift(File.join(rails, "activerecord/lib"))
require "arel/collectors/bind"
require "arel/collectors/sql_string"
require "arel/collectors/composite"

def replay(queries, placeholder)
  queries.each do |parts|
    c = Arel::Collectors::Composite.new(Arel::Collectors::SQLString.new, Arel::Collectors::Bind.new)
    c.retryable = true
    c.preparable = true
    parts.each do |part|
      case part
      when String then c << part
      when :bind then c.add_bind(1, &placeholder)
      when Array then c.add_binds(part, nil, &placeholder)
      else c.retryable = part
      end
    end
    c.value
  end
end

%w[blog codetriage].each do |app|
  rows = File.readlines(File.join(ENV.fetch("ACP_TRACES"), "#{app}40.jsonl")).drop(1).map { JSON.parse(_1) }
  name = app == "blog" ? "GET articles" : "perform SendSingleTriageEmailJob"
  messages = rows.select { _1.fetch("workload") == name }.flat_map { _1.fetch("messages") }.uniq
  raise unless messages.one?
  queries = messages.first.slice_after("value").map do |query|
    raise unless query.shift == "initialize" && query.shift == true && query.pop == "value"
    query.map do |part|
      case part
      when Integer then ("x" * part).freeze
      when "add_bind" then :bind
      when Array then Array.new(part.first, 1)
      else part
      end
    end
  end
  placeholders = Array.new(20) { |i| "$#{i}" }
  placeholder = app == "blog" ? proc { "?" } : proc { |i| placeholders.fetch(i) }
  20.times { replay(queries, placeholder) }
  # One statement-cache miss during warm-up; all measured statements set both flags.
  cold = Arel::Collectors::Composite.new(Arel::Collectors::SQLString.new, Arel::Collectors::Bind.new)
  cold.retryable = true
  14.times { cold << "x" }
  UpstreamBench.report(app) { replay(queries, placeholder) }
end
