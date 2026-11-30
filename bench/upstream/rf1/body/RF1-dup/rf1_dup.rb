# RF1 control: explicit formats with duplicates, which the branch validates before de-duplicating.
require "rails"
require "action_controller/railtie"
require "action_view"
ActionView::Base

lookup_context = ActionView::LookupContext.new([])
formats = [:html, :json] * 4
UpstreamBench.report("LookupContext#formats = [:html, :json] * 4") { lookup_context.formats = formats }
UpstreamBench.report("LookupContext#formats = [:json]") { lookup_context.formats = [:json] }
