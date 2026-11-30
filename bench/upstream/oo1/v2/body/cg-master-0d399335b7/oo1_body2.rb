require "active_support"
require "active_support/ordered_options"

# The config chain of a request: AbstractController::Base's options, then one InheritableOptions per controller
# class (ActionController::Base, ApplicationController, PostsController), the controller instance's copy and the
# view's copy. The value lives on ActionController::Base's level, as Rails's settings do.
abstract = ActiveSupport::OrderedOptions.new
action_controller = ActiveSupport::InheritableOptions.new(abstract)
action_controller.asset_host = "https://assets.example.com"
action_controller.allow_forgery_protection = true
application = ActiveSupport::InheritableOptions.new(action_controller)
posts = ActiveSupport::InheritableOptions.new(application)
controller = posts.inheritable_copy
view = controller.inheritable_copy

# Controller settings are read through generated readers that call config[key]; view helpers call config.key.
UpstreamBench.report("controller config[:allow_forgery_protection]") { controller[:allow_forgery_protection] }
UpstreamBench.report("view config.asset_host") { view.asset_host }
