require "active_support"
require "active_support/ordered_options"

# A controller's config: the instance's options inherit from its class's, which inherit from the parent class's.
base = ActiveSupport::OrderedOptions.new
base.asset_host = "https://assets.example.com"
leaf = ActiveSupport::InheritableOptions.new(ActiveSupport::InheritableOptions.new(base))

UpstreamBench.report("config[:asset_host]") { leaf[:asset_host] }
UpstreamBench.report("config.asset_host") { leaf.asset_host }
