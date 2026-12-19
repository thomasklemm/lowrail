# frozen_string_literal: true

rails = ENV.fetch("MEC_RAILS")
require File.join(rails, "activesupport/lib/active_support/messages/rotator")

class Sink
  def read_message(message, **options) = message
end
class PriceReader < Sink
  prepend ActiveSupport::Messages::Rotator
end

# Successful reads only. The controls discard errors instead of trying another key.
module YieldControl
  private
    def catch_rotation_error
      catch(:invalid_message_format) { catch(:invalid_message_serialization) { yield } }
    end
end
module InlineControl
  def read_message(message, on_rotation: @on_rotation, **options)
    catch(:invalid_message_format) { catch(:invalid_message_serialization) { return super(message, **options) } }
  end
end

class InlineReader < Sink
  prepend InlineControl
end
control = ENV.fetch("UPSTREAM_BENCH_TREE") != rails
reader = PriceReader.new.fall_back_to(Sink.new)
reader.extend(YieldControl) if control
inline = control ? InlineReader.new : reader
callback = -> { raise }
UpstreamBench.report("yield") { reader.read_message("data", purpose: "cookie.session", on_rotation: callback) }
UpstreamBench.report("inline") { inline.read_message("data", purpose: "cookie.session", on_rotation: callback) }
