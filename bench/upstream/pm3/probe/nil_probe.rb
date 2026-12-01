# usage: ruby -Iactivesupport/lib pm3_nil_probe.rb [main_file]
require "active_support"
require "active_support/event_reporter"
require "active_support/event_reporter/log_subscriber"
require "logger"
load ARGV[0] if ARGV[0]
class Sub < ActiveSupport::EventReporter::LogSubscriber
  self.namespace = "t"
  def initialize(*l) = (@l = l)
  def logger = @l.shift
  def info_only(event) = :handled
  event_log_level :info_only, :info
end
info = Logger.new(nil, level: :info)
[[info, nil]].each do |pair|
  %i[consumes emit].each do |m|
    s = Sub.new(*pair)
    r = begin
      m == :consumes ? s.consumes?("t.info_only") : s.emit(name: "t.info_only")
    rescue => e
      "#{e.class}: #{e.message[0, 60]}"
    end
    puts "#{ARGV[0] ? "main" : "head"} info->nil #{m}: #{r.inspect}"
  end
end
