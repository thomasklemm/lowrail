# frozen_string_literal: true

# Per-test outcomes of an app's Minitest or RSpec suite, loaded through RUBYOPT="-r.../test_outcomes.rb" with
# TEST_OUTCOMES=path, so the app's Gemfile stays untouched. Every process that reports writes `<path>.<pid>` with
# {"pid", "ppid", "tests" => {"Class#test_name" => {"result" => "pass|fail|error|skip", "failure" => "Class: line"}}};
# a Minitest process also merges the files of its direct children (Rails' forked workers) into `<path>`.
# The recording is the lowering engine's outcome reporter (engine-archive-2026-12-21) without its unit statistics.
require_relative "../gem/lib/lowrail/loaded_constant"

module TestOutcomes
  class << self
    attr_reader :path

    def install(path)
      @path = path
      Object.singleton_class.prepend(ConstHook)
      hook_minitest if defined?(::Minitest) && ::Minitest.respond_to?(:init_plugins)
      RSpecFormatter.watch
      rspec = Lowrail.loaded_constant("RSpec")
      rspec.configuration if rspec.respond_to?(:configuration)
    end

    def hook_minitest
      return if @hooked
      @hooked = true
      ::Minitest.singleton_class.prepend(InitHook)
    end

    def attach(composite)
      return if composite.nil? || composite.reporters.any?(Reporter)
      composite << Reporter.new(@path)
    end

    def write_json(path, data)
      require "json"
      tmp = "#{path}.tmp.#{Process.pid}"
      File.write(tmp, JSON.pretty_generate(data) + "\n")
      File.rename(tmp, path)
    end

    def file_data(tests) = { "pid" => Process.pid, "ppid" => Process.ppid, "tests" => tests, "ruby" => RUBY_DESCRIPTION }

    def write_report(path, tests)
      require "json"
      write_json("#{path}.#{Process.pid}", file_data(tests))
      merged = { "tests" => {}, "processes" => [] }
      children = Dir.glob("#{path}.*").filter_map do |file|
        next unless file.match?(/\.\d+\z/) && file != "#{path}.#{Process.pid}"
        data = JSON.parse(File.read(file)) rescue nil
        data if data && data["ppid"] == Process.pid
      end
      [file_data(tests), *children].each do |data|
        merged["tests"].merge!(data["tests"] || {})
        merged["processes"] << data["pid"]
      end
      write_json(path, merged)
    rescue StandardError, ScriptError => e
      warn "[test_outcomes] could not write #{path}: #{e.class}: #{e.message}"
    end
  end

  # Duck-typed Minitest reporter: CompositeReporter only calls these.
  class Reporter
    def initialize(path)
      @path = path
      @tests = {}
      @mutex = Mutex.new
    end

    def start; end
    def prerecord(_klass, _name); end
    def passed? = true
    def synchronize(&) = @mutex.synchronize(&)

    def record(result)
      key = "#{result.respond_to?(:klass) ? result.klass : result.class.name}##{result.name}"
      entry = { "result" => Reporter.result_of(result) }
      failure = result.failures.first
      entry["failure"] = Reporter.describe(failure) if failure && entry["result"] != "pass"
      @mutex.synchronize { @tests[key] = entry }
    end

    def report = TestOutcomes.write_report(@path, @tests)

    def self.result_of(result)
      if result.skipped? then "skip"
      elsif result.passed? then "pass"
      elsif result.error? then "error"
      else "fail"
      end
    end

    # "ExceptionClass: first line", addresses masked; through Rails' DRb workers the original exception's class.
    def self.describe(failure)
      error = failure.respond_to?(:error) ? failure.error : failure
      klass = error.class.name
      msg = error.message.to_s
      if defined?(::DRb::DRbRemoteError) && error.is_a?(::DRb::DRbRemoteError)
        klass = error.reason
        msg = msg.sub(/ \(#{Regexp.escape(klass.to_s)}\)\z/, "")
      end
      "#{klass}: #{msg.lines.first.to_s.chomp.gsub(/0x\h{4,16}/, "0x?")}"
    end
  end

  class RSpecFormatter
    def self.watch
      rspec = Lowrail.loaded_constant("RSpec") or return
      hook = rspec.respond_to?(:configuration) ? ConfigurationHook : DefinitionHook
      rspec.singleton_class.prepend(hook) unless rspec.singleton_class < hook
    end

    def self.attach(config)
      ::RSpec::Core::Formatters.register(self, :example_passed, :example_failed, :example_pending, :close)
      config.add_formatter(self) unless config.formatters.any?(self)
    end

    def initialize(_output)
      @tests = {}
    end

    def example_passed(notification) = record(notification.example, "pass")
    def example_failed(notification) = record(notification.example, "fail")
    def example_pending(notification) = record(notification.example, "skip")

    def record(example, status)
      entry = { "result" => status }
      error = example.exception || example.execution_result.pending_exception
      if error
        entry["failure"] = "#{error.class.name}: #{error.message}".gsub(/0x\h{4,16}/, "0x?")
      elsif status == "skip"
        entry["failure"] = example.execution_result.pending_message.to_s
      end
      @tests[example.id] = entry
    end

    def close(_notification)
      TestOutcomes.write_json("#{TestOutcomes.path}.#{Process.pid}", TestOutcomes.file_data(@tests))
    rescue StandardError, ScriptError => e
      warn "[test_outcomes] could not write RSpec outcomes: #{e.class}: #{e.message}"
    end
  end

  module ConstHook
    private

    def const_added(name)
      super
      return unless equal?(Object)
      TestOutcomes.hook_minitest if name == :Minitest
      TestOutcomes::RSpecFormatter.watch if name == :RSpec
    end
  end

  module DefinitionHook
    private

    def singleton_method_added(name)
      super
      TestOutcomes::RSpecFormatter.watch if name == :configuration
    end
  end

  module ConfigurationHook
    def configuration = super.tap { TestOutcomes::RSpecFormatter.attach(_1) }
  end

  module InitHook
    def init_plugins(options)
      super
      TestOutcomes.attach(reporter)
    end
  end
end

TestOutcomes.install(ENV["TEST_OUTCOMES"]) unless ENV["TEST_OUTCOMES"].to_s.empty?
