# rf1_ips.rb's case under script/upstream-bench --ips, so every timed report carries the JIT-flat counters.
require "action_controller"
require "action_view"
ActionView::Base

lookup_context = ActionView::LookupContext.new([])
UpstreamBench.report('formats = ["*/*"]') { lookup_context.formats = ["*/*"] }
