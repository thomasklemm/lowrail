# frozen_string_literal: true

# RF2's unlogged path: one read_fragment.action_controller notification through the request-floor app's subscribers,
# production config as generated (logging at info, or fatal in the -fatal copies, to STDOUT, which goes to /dev/null, sync as under Puma), booted
# from each side's app copy. enable_fragment_cache_logging stays false (the default), so nobody consumes the event.
# Run with --gems "".
tree = ENV.fetch("UPSTREAM_BENCH_TREE")
Dir.chdir(tree)
ENV.update("RAILS_ENV" => "production", "RACK_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1",
  "BUNDLE_GEMFILE" => File.join(tree, "Gemfile"))
ENV.delete("RAILS_LOG_LEVEL")
$stdout = STDOUT.dup
STDOUT.reopen(File::NULL, "w")
STDOUT.sync = true
require "bundler/setup"
require File.join(tree, "config/application")
Rails.application.config.yjit = !!(defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?)
require File.join(tree, "config/environment")
require "rack/mock"

payload = { key: "views/posts/1-20261201/abc123", path: nil }
UpstreamBench.report("read_fragment (unconsumed)") do
  ActiveSupport::Notifications.instrument("read_fragment.action_controller", payload) { }
end
