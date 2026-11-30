# VARIANT=0 main, 1 public _get, 2 = 1 + method_missing reads with _get(method); CASE picks the read; N reads.
require "active_support"
require "active_support/ordered_options"
v = Integer(ENV.fetch("VARIANT"))
ActiveSupport::OrderedOptions.send(:public, :_get) if v >= 1
if v >= 2
  ActiveSupport::OrderedOptions.class_eval do
    def method_missing(method, arg = nil)
      if method.end_with?("=")
        self[method.name.chomp("=")] = arg
      elsif method.end_with?("!")
        name_string = method.name.chomp("!")
        self[name_string].presence || raise(KeyError.new(":#{name_string} is blank"))
      else
        _get(method)
      end
    end
  end
end
if v == 3
  ActiveSupport::OrderedOptions.class_eval do
    def method_missing(method, arg = nil)
      if !method.end_with?("=", "!")
        self[method]
      elsif method.end_with?("=")
        self[method.name.chomp("=")] = arg
      else
        name_string = method.name.chomp("!")
        self[name_string].presence || raise(KeyError.new(":#{name_string} is blank"))
      end
    end
  end
end
base = ActiveSupport::OrderedOptions.new
base.asset_host = "x"
c1 = ActiveSupport::InheritableOptions.new(base)  # ActionController::Base
c2 = ActiveSupport::InheritableOptions.new(c1)    # ApplicationController
c3 = ActiveSupport::InheritableOptions.new(c2)    # PostsController
view = c3.inheritable_copy                        # the view's copy
reads = {
  "view.asset_host" => -> { view.asset_host },
  "c3[:asset_host]" => -> { c3[:asset_host] },
  "base.asset_host" => -> { base.asset_host },
  "base[:asset_host]" => -> { base[:asset_host] },
}
r = reads.fetch(ENV.fetch("CASE"))
3000.times { r.() }
GC.start; GC.disable
n = Integer(ENV.fetch("N"))
[r].cycle(n) { |c| c.() }
