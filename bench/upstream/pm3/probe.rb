# PM3 differential probe: ruby probe.rb RAILS_TREE > out.json, then diff main against the branch.
# Records consumes?, emit's logged lines and logger lookups for framework and custom EventReporter::LogSubscribers
# across logger levels, nil loggers, broadcasts with mixed levels, log_at, log conditions and switching overrides.
tree = ARGV.fetch(0)
%w[activesupport activemodel actionview actionpack activerecord activejob].each { $LOAD_PATH.unshift File.join(tree, _1, "lib") }
require "json"
require "logger"
require "stringio"
require "active_support"
require "active_support/all"
require "action_controller"
require "action_controller/log_subscriber"
require "action_dispatch/log_subscriber"
require "action_view"
require "action_view/log_subscriber"
require "active_job"
require "active_job/log_subscriber"
require "active_record"
require "active_record/log_subscriber"

class ProbeSubscriber < ActiveSupport::EventReporter::LogSubscriber
  self.namespace = "probe"
  def self.default_logger = $probe_default
  %i[debug info warn error].each do |level|
    define_method(:"#{level}_ev") { |event| public_send(level, "#{level} #{event[:name]}") }
    event_log_level :"#{level}_ev", level
  end
  def cond_ev(event) = info("cond #{event[:name]}")
  event_log_level :cond_ev, :info, if: -> { $probe_cond }
  def none_ev(event) = info("none")
end

# A logger override that returns the next logger from a list on each call.
class SwitchingSubscriber < ProbeSubscriber
  attr_accessor :queue, :lookups
  def logger
    @lookups = (@lookups || 0) + 1
    @queue.empty? ? nil : @queue.shift
  end
end

def mk(level)
  io = StringIO.new
  l = ActiveSupport::Logger.new(io)
  l.formatter = proc { |sev, _, _, msg| "#{sev}:#{msg}\n" }
  l.level = level
  [l, io]
end

LEVELS = [Logger::DEBUG, Logger::INFO, Logger::WARN, Logger::ERROR, Logger::FATAL]
events = %w[probe.debug_ev probe.info_ev probe.warn_ev probe.error_ev probe.cond_ev probe.none_ev]
results = []
record = ->(key, value) { results << [key, value] }

logger_shapes = {}
LEVELS.each do |lv|
  logger_shapes["plain #{lv}"] = -> { l, io = mk(lv); [l, [io]] }
  logger_shapes["tagged #{lv}"] = -> { l, io = mk(lv); [ActiveSupport::TaggedLogging.new(l), [io]] }
  LEVELS.each do |lv2|
    logger_shapes["broadcast #{lv}+#{lv2}"] = -> { a, ia = mk(lv); b, ib = mk(lv2); [ActiveSupport::BroadcastLogger.new(a, b), [ia, ib]] }
  end
  logger_shapes["log_at #{lv}"] = -> { l, io = mk(Logger::FATAL); [l, [io], lv] }
end
logger_shapes["nil"] = -> { [nil, []] }

[true, false].each do |cond|
  $probe_cond = cond
  logger_shapes.each do |shape, build|
    logger, ios, at = build.call
    $probe_default = logger
    sub = ProbeSubscriber.new
    events.each do |name|
      run = lambda do
        c = begin; sub.consumes?(name); rescue => e; "raise #{e.class}"; end
        begin; sub.emit(name: name, payload: {}); rescue => e; c = "#{c} emit raise #{e.class}"; end
        c
      end
      c = at ? logger.log_at(at) { run.call } : run.call
      record.(["probe", cond, shape, name], [c, ios.map(&:string)])
      ios.each { _1.truncate(0); _1.rewind }
    end
  end
end

# Switching overrides: the boundary PM3 discloses (one lookup per call instead of two).
pairs = [[Logger::INFO, Logger::ERROR], [Logger::ERROR, Logger::INFO], [Logger::INFO, nil], [nil, Logger::INFO], [Logger::DEBUG, Logger::DEBUG]]
pairs.each do |a, b|
  %w[probe.info_ev probe.debug_ev].each do |name|
    [:consumes?, :emit].each do |m|
      la, ia = a && mk(a); lb, ib = b && mk(b)
      sub = SwitchingSubscriber.new
      sub.queue = [la, lb, la, lb]
      r = begin
        m == :consumes? ? sub.consumes?(name) : sub.emit(name: name, payload: {})
      rescue => e
        "raise #{e.class}"
      end
      record.(["switching", a, b, name, m], [m == :consumes? ? r : nil, sub.lookups, [ia, ib].compact.map(&:string)])
    end
  end
end

# Framework subscribers: consumes? for every declared event method at each level, through the default logger.
{ ActionController::LogSubscriber => ActionController::Base, ActionView::LogSubscriber => ActionView::Base,
  ActiveRecord::LogSubscriber => ActiveRecord::Base, ActiveJob::LogSubscriber => ActiveJob::Base }.each do |klass, owner|
  LEVELS.each do |lv|
    l, _ = mk(lv)
    owner.logger = l
    sub = klass.new
    klass.log_levels.keys.sort.each do |m|
      record.(["framework", klass.name, lv, m], sub.consumes?("#{klass.namespace}.#{m}"))
    end
    owner.logger = nil
    record.(["framework nil", klass.name, lv], sub.consumes?("#{klass.namespace}.#{klass.log_levels.keys.first}"))
  end
end

puts JSON.pretty_generate(results)
