# RF2 differential probe: ruby probe.rb RAILS_TREE > out.json, then diff main against the branch.
# Drives the Action Controller structured event subscriber through ActiveSupport::Notifications (start_processing,
# process_action, fragment cache) against an EventReporter whose subscribers vary: filters, consumes? true/false/
# raising, filters raising, log subscribers at every level, debug mode, subscribers added or removed and levels
# changed while the payload is built, and a subscriber that mutates the reporter from inside emit. Records what each
# subscriber receives (name, payload without durations, tags, context, source label), filter and consumes? calls, and reported errors.
tree = ARGV.fetch(0)
%w[activesupport activemodel actionview actionpack].each { $LOAD_PATH.unshift File.join(tree, _1, "lib") }
require "json"
require "logger"
require "stringio"
require "active_support"
require "active_support/all"
require "action_controller"
require "action_controller/log_subscriber"
require "action_controller/structured_event_subscriber"

class Recorder
  attr_reader :events, :name
  def initialize(name) = (@name = name; @events = [])
  def emit(event)
    payload = event[:payload].is_a?(Hash) ? event[:payload].except(:duration_ms, :gc_time_ms).merge(timed: event[:payload].key?(:duration_ms)) : event[:payload]
    @events << [event[:name], payload, event[:tags], event[:context], event[:source_location]&.dig(:label), event.frozen?]
  end
end

class Consuming < Recorder
  attr_accessor :answer, :calls
  def consumes?(name)
    @calls = (@calls || 0) + 1
    raise "consumes? boom" if @answer == :raise
    @answer
  end
end

class ErrorSink
  attr_reader :errors
  def initialize = @errors = []
  def report(error, handled: true, severity: nil, context: {}, source: nil)
    @errors << [error.class.name, error.message[0, 60], source]
  end
end

results = []
record = ->(key, value) { results << [key, value] }

def mk_logger(level)
  io = StringIO.new
  l = ActiveSupport::Logger.new(io)
  l.formatter = proc { |sev, _, _, msg| "#{sev}:#{msg}\n" }
  l.level = level
  [l, io]
end

reporter = ActiveSupport.event_reporter
sink = ErrorSink.new
ActiveSupport.error_reporter.singleton_class.prepend(Module.new { define_method(:report) { |e, **kw| sink.report(e, **kw) } })
reporter.raise_on_error = false

def payload_for(kind)
  case kind
  when :start then { controller: "PostsController", action: "show", format: :json, params: { "controller" => "posts", "action" => "show", "id" => "1", "q" => "x" } }
  when :start_nil_format then { controller: "PostsController", action: "show", format: nil, params: { "id" => "1" } }
  when :complete then { controller: "PostsController", action: "show", status: 200, view_runtime: 1.0, db_runtime: 2.0, queries_count: 3, cached_queries_count: nil }
  when :complete_exc then { controller: "PostsController", action: "show", status: nil, exception: ["ActiveRecord::RecordNotFound", "x"] }
  when :fragment then { key: "views/posts/1", path: nil }
  end
end

NOTIFICATIONS = {
  start: "start_processing.action_controller", start_nil_format: "start_processing.action_controller",
  complete: "process_action.action_controller", complete_exc: "process_action.action_controller",
  fragment: "read_fragment.action_controller",
}

def instrument(kind, hook = nil)
  ActiveSupport::Notifications.instrument(NOTIFICATIONS.fetch(kind), payload_for(kind)) { hook&.call }
end

def clear_subs(reporter) = reporter.subscribers.dup.each { reporter.unsubscribe(_1[:subscriber]) }

setups = {}
setups["plain"] = ->(r) { [r.subscribe(a = Recorder.new("a")) && a] }
setups["filtered in"] = ->(r) { a = Recorder.new("a"); r.subscribe(a) { |e| e[:name].start_with?("action_controller.") }; [a] }
setups["filtered out"] = ->(r) { a = Recorder.new("a"); r.subscribe(a) { |e| e[:name].start_with?("user.") }; [a] }
[true, false, :raise].each do |ans|
  setups["consumes #{ans}"] = ->(r) { a = Consuming.new("a"); a.answer = ans; r.subscribe(a); [a] }
  setups["consumes #{ans} + plain"] = ->(r) { a = Consuming.new("a"); a.answer = ans; r.subscribe(a); r.subscribe(b = Recorder.new("b")); [a, b] }
  setups["plain + consumes #{ans}"] = ->(r) { r.subscribe(b = Recorder.new("b")); a = Consuming.new("a"); a.answer = ans; r.subscribe(a); [b, a] }
end
setups["false, false"] = ->(r) { a = Consuming.new("a"); a.answer = false; b = Consuming.new("b"); b.answer = false; r.subscribe(a); r.subscribe(b); [a, b] }
setups["false, true, false"] = ->(r) { %w[a b c].zip([false, true, false]).map { |n, v| s = Consuming.new(n); s.answer = v; r.subscribe(s); s } }
setups["filter raises"] = ->(r) { a = Recorder.new("a"); r.subscribe(a) { |e| raise "filter boom" }; [a] }
setups["filter raises after consumer"] = ->(r) { r.subscribe(b = Recorder.new("b")); a = Recorder.new("a"); r.subscribe(a) { |e| raise "filter boom" }; [b, a] }
setups["counting filter"] = ->(r) { a = Recorder.new("a"); $filter_calls = 0; r.subscribe(a) { |e| $filter_calls += 1; true }; [a] }
setups["emit raises"] = ->(r) { a = Recorder.new("a"); a.define_singleton_method(:emit) { |_| raise "emit boom" }; r.subscribe(a); r.subscribe(b = Recorder.new("b")); [a, b] }
setups["emit subscribes another"] = ->(r) { c = Recorder.new("c"); a = Recorder.new("a"); a.define_singleton_method(:emit) { |e| super(e); r.subscribe(c) unless r.subscribers.any? { _1[:subscriber].equal?(c) } }; r.subscribe(a); [a, c] }
setups["emit unsubscribes next"] = ->(r) { b = Recorder.new("b"); a = Recorder.new("a"); a.define_singleton_method(:emit) { |e| super(e); r.unsubscribe(b) }; r.subscribe(a); r.subscribe(b); [a, b] }
[Logger::DEBUG, Logger::INFO, Logger::WARN, Logger::FATAL].each do |lv|
  setups["log subscriber #{lv}"] = ->(r) {
    l, io = mk_logger(lv); ActionController::Base.logger = l; $io = io
    r.subscribe(ActionController::LogSubscriber.new, &ActionController::LogSubscriber.subscription_filter); []
  }
  setups["log subscriber #{lv} + filtered recorder"] = ->(r) {
    l, io = mk_logger(lv); ActionController::Base.logger = l; $io = io
    r.subscribe(ActionController::LogSubscriber.new, &ActionController::LogSubscriber.subscription_filter)
    a = Recorder.new("a"); r.subscribe(a) { |e| e[:name].end_with?("_completed") }; [a]
  }
end
setups["none"] = ->(r) { [] }

# Things that happen while the instrumented block or the payload runs.
hooks = {
  "nothing" => nil,
  "subscribe in block" => -> { ActiveSupport.event_reporter.subscribe($late = Recorder.new("late")) },
  "unsubscribe all in block" => -> { clear_subs(ActiveSupport.event_reporter) },
  "logger to fatal in block" => -> { ActionController::Base.logger&.level = Logger::FATAL },
  "logger to debug in block" => -> { ActionController::Base.logger&.level = Logger::DEBUG },
}

# Mutations while the payload is built: params#each_pair for start, payload[:status] for process_action.
class MutatingParams < Hash
  def each_pair(&)
    $mutate&.call
    super
  end
end

[false, true].each do |debug|
  [false, true].each do |fragment_logging|
    ActionController::Base.enable_fragment_cache_logging = fragment_logging
    setups.each do |sname, setup|
      hooks.each do |hname, hook|
        %i[start start_nil_format complete complete_exc fragment].each do |kind|
          next if fragment_logging && kind != :fragment
          clear_subs(reporter)
          ActionController::Base.logger = nil
          $io = nil; $late = nil; $filter_calls = nil
          sink.errors.clear
          subs = setup.call(reporter)
          run = -> { reporter.tagged(:t1, k: 1) { reporter.set_context(c: 2); instrument(kind, hook) } }
          debug ? reporter.with_debug(&run) : run.call
          reporter.clear_context
          got = (subs + [$late]).compact.map { |s| [s.name, s.events, s.respond_to?(:calls) ? s.calls : nil] }
          record.([debug, fragment_logging, sname, hname, kind], [got, $io&.string, $filter_calls, sink.errors.dup])
        end
      end
    end
  end
end

# Subscriber added or removed, or level changed, while the payload itself is built (between main's emitting? and
# notify): the params of start_processing mutate the reporter from inside each_pair.
mutations = {
  "add recorder" => -> { ActiveSupport.event_reporter.subscribe($late = Recorder.new("late")) },
  "remove all" => -> { clear_subs(ActiveSupport.event_reporter) },
  "level to fatal" => -> { ActionController::Base.logger&.level = Logger::FATAL },
}
mutations.each do |mname, mutate|
  ["plain", "log subscriber 1", "log subscriber 1 + filtered recorder"].each do |sname|
    clear_subs(reporter)
    ActionController::Base.logger = nil
    $io = nil; $late = nil
    sink.errors.clear
    subs = setups.fetch(sname).call(reporter)
    params = MutatingParams.new.merge!("id" => "1")
    $mutate = mutate
    ActiveSupport::Notifications.instrument("start_processing.action_controller", controller: "C", action: "a", format: :html, params: params)
    $mutate = nil
    got = (subs + [$late]).compact.map { |s| [s.name, s.events] }
    record.(["payload mutation", mname, sname], [got, $io&.string, sink.errors.dup])
  end
end

clear_subs(reporter)
puts JSON.pretty_generate(results)
