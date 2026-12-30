# Boots an app with one framework while another framework's gem is missing, loads everything and the test case. ARGV: framework, missing gem.
fw, missing = ARGV
missing_dirs = missing.split(",")
$LOAD_PATH.reject! { |p| missing_dirs.any? { |m| p.end_with?("/#{m}/lib") || p.include?("/gems/#{m}-") } }
module NoGem
  def gem(name, *) = MISSING.include?(name) ? raise(Gem::LoadError, "#{name} is missing") : super
  MISSING = []
end
NoGem::MISSING.concat(missing_dirs); Kernel.prepend(NoGem)
module Kernel
  alias_method :__req, :require
  def require(path)
    raise LoadError.new("cannot load such file -- #{path}").tap { |e| e.instance_variable_set(:@path, path) } if NoGem::MISSING.any? { |m| path == m || path.start_with?(m.sub("action", "action_").sub("active", "active_") + "/") || path == m.sub("action", "action_").sub("active", "active_") }
    __req(path)
  end
end
require "logger"; require "tmpdir"
ENV["DATABASE_URL"] = "sqlite3::memory:"
step = nil
begin
  step = "railtie"; require "rails"; require(fw)
  step = "boot"
  class App < Rails::Application; config.load_defaults Rails::VERSION::STRING.to_f; config.eager_load = true; config.root = Dir.mktmpdir; config.secret_key_base = "a" * 64; config.logger = Logger.new(nil); config.hosts.clear; end
  App.initialize!
  step = "eager load"; Rails.application.config.eager_load_namespaces.each(&:eager_load!)
  step = "test"; ENV["RAILS_ENV"] = "test"
  require "minitest"
  case fw
  when /action_controller/ then require "action_controller/test_case"; require "action_dispatch/testing/integration"; ActionDispatch::IntegrationTest; ActionController::TestCase
  when /action_mailer/ then require "action_mailer/test_helper"; ActionMailer::TestCase
  when /active_job/ then ActiveJob::TestCase; ActiveJob::TestHelper
  when /active_record/ then require "active_record/fixtures"; require "active_record/testing/query_assertions"
  when /action_view/ then ActionView::TestCase
  when /action_cable/ then ActionCable::Channel::TestCase
  end
  puts "ok"
rescue LoadError, NameError, StandardError => e
  puts "#{step}: #{e.class}: #{e.message.lines.first.strip[0, 140]} at #{e.backtrace.grep(/orb-backup/).first.to_s.sub(/.*\/lib\//, "")}"
end
