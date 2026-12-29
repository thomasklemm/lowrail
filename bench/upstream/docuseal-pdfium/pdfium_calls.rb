# Loaded with RUBYOPT=-r: counts calls into Docuseal's Pdfium FFI functions per RSpec example and writes
require "bundler/setup" if ENV["BUNDLE_GEMFILE"]
# PDFIUM_CALLS (JSON: example id => {function => calls}) at exit.
require "json"

module PdfiumCalls
  CALLS = Hash.new { |h, k| h[k] = Hash.new(0) }
  @current = "(outside examples)"
  class << self
    attr_accessor :current

    def wrap(mod)
      return if mod.singleton_class.include?(Counter)
      fns = mod.singleton_methods.select { |m| m.to_s.start_with?("FPDF", "FORM_") }
      counter = Module.new do
        fns.each do |fn|
          define_method(fn) do |*args, &blk|
            PdfiumCalls::CALLS[PdfiumCalls.current][fn.to_s] += 1
            super(*args, &blk)
          end
        end
      end
      counter.include(Counter)
      mod.singleton_class.prepend(counter)
    end
  end
  module Counter; end
end

TracePoint.new(:end) do |tp|
  PdfiumCalls.wrap(tp.self) if Module.instance_method(:name).bind_call(tp.self) == "Pdfium"
end.enable

at_exit { File.write(ENV.fetch("PDFIUM_CALLS"), JSON.pretty_generate(PdfiumCalls::CALLS)) }

module PdfiumCallsRSpec
  def self.install
    return unless defined?(RSpec) && RSpec.respond_to?(:configure)
    RSpec.configure do |c|
      c.around do |ex|
        PdfiumCalls.current = ex.id
        ex.run
      ensure
        PdfiumCalls.current = "(outside examples)"
      end
    end
  end
end
require "rspec/core" rescue nil
PdfiumCallsRSpec.install
