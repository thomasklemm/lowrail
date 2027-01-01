# frozen_string_literal: true

# Does a workload do the same work on both versions? Run in an app copy by same_work.sh, natively, without sampling:
# the last response, SQL, cache events, rendered templates and mails of two warm operations, plus the config that
# decides defaults. compare_work.rb diffs two outputs.
require_relative "../census/harness"

app, output = ARGV
RailsCensus.boot(app)
RailsCensus::Client.prepend(Module.new do
  def request(...) = super.tap { ($responses ||= []) << _1 }
end)
plain = lambda do |body|
  body.gsub(/(csrf-token" content=|authenticity_token" value=|nonce=|data-csrf=)"[^"]*"/, '\1"?"')
    .gsub(/[A-Za-z0-9_\-+\/=%]{40,}/, "TOKEN").gsub(/\d{4}-\d\d-\d\d[T ]\d\d:\d\d:\d\d(\.\d+)?/, "TIME").gsub(/\b\d{6,}\b/, "N")
end
rows = RailsCensus.workloads(app).map do |op|
  run = -> { op.call.call; RailsCensus.reset_side_effects }
  20.times { run.call }
  sql, cache, views = [], [], []
  thread = Thread.current
  subscribers = [
    ActiveSupport::Notifications.subscribe("sql.active_record") do |*, p|
      next if !Thread.current.equal?(thread)
      sql << { name: p[:name], cached: !!p[:cached], sql: p[:sql].to_s.gsub(/'(?:[^']|'')*'/, "?").gsub(/(?<![\w)$])-?\b\d+(?:\.\d+)?\b/, "?"), rows: p[:row_count] }
    end,
    ActiveSupport::Notifications.subscribe(/\Acache_.*active_support\z/) { |name, *, p| cache << [name, p[:hit]] },
    ActiveSupport::Notifications.subscribe(/\Arender_.*action_view\z/) { |name, *, p| views << [name, p[:identifier].to_s.split("/").last(2).join("/"), p[:count]] },
  ]
  $responses = []
  2.times { run.call }
  subscribers.each { ActiveSupport::Notifications.unsubscribe(_1) }
  last = $responses.last
  { workload: op.name, kind: op.kind, requests: $responses.size, status: last&.status, body: last && plain.call(last.body.to_s),
    type: last&.headers&.[]("content-type"), headers: last&.headers&.keys&.map(&:downcase)&.sort, sql: sql, cache: cache.tally.to_a.sort_by(&:inspect), views: views.tally.to_a }
end
config = Rails.application.config
File.write(output, JSON.generate(app: app, rails: Rails.version, sha: RailsCensus.rails_sha, load_defaults: config.loaded_config_version,
  cache_store: Rails.cache.class.name, adapter: ActiveRecord::Base.connection_db_config.adapter, log_level: Rails.logger.level,
  event_debug: (Rails.event.debug_mode? if Rails.respond_to?(:event)), workloads: rows))
puts "#{app} #{Rails.version} load_defaults #{config.loaded_config_version}, #{rows.size} workloads"
