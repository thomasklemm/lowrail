require "json"

tree, order = ARGV
%w[activesupport actionview actionpack].reverse_each { |name| $LOAD_PATH.unshift(File.join(tree, name, "lib")) }
require "action_dispatch" if order == "dispatch-first"
require "action_view"

results = {}
capture = lambda do |name, values|
  context = ActionView::LookupContext.new([])
  begin
    context.formats = values
    results[name] = { formats: context.formats, fallback: context.html_fallback_for_js,
      input: values, class: context.formats.class.name }
  rescue => error
    results[name] = { error: error.class.name, message: error.message.lines.first.chomp }
  end
end

capture.call("standalone wildcard", ["*/*"]) unless order == "dispatch-first"
require "action_dispatch"
ActionView::Base
original_defaults = ActionView::Base.default_formats

class FormatsArray < Array
  def each = raise("each must not be called")
  def to_a = raise("to_a must not be called")
  def to_ary = raise("to_ary must not be called")
end
capture.call("Array subclass, frozen", FormatsArray.new([:xml, "*/*", :json, :xml]).freeze)

class FrozenCopyArray < Array
  def initialize_dup(other)
    super
    freeze
  end
end
capture.call("frozen intermediate copy", FrozenCopyArray.new(["*/*"]))

class PrivateUniqArray < Array
  private :uniq!
end
capture.call("private uniq!", PrivateUniqArray.new(["*/*"]))

input = ["*/*", :json]
input.define_singleton_method(:to_a) { raise "to_a must not be called" }
input.define_singleton_method(:to_ary) { raise "to_ary must not be called" }
capture.call("singleton conversions", input)

ActionView::Base.default_formats = [:json, :js, :html, :json].freeze
capture.call("custom valid duplicate defaults", [:xml, "*/*", :js, :xml])
capture.call("custom valid duplicates plus invalid explicit", [:bad, "*/*", :bad, :other_bad])

Mime::Type.register("application/x-rf1-review", :rf1_review)
ActionView::Base.default_formats = [:html, :rf1_review].freeze
capture.call("custom registered subset before unregister", ["*/*"])
Mime::Type.unregister(:rf1_review)
capture.call("custom registered subset after unregister", ["*/*"])
capture.call("custom stale subset plus invalid explicit", [:bad, "*/*", :bad])

ActionView::Base.default_formats = [:html, :not_registered]
capture.call("explicit unregistered defaults", ["*/*"])

ActionView::Base.default_formats = original_defaults
Mime.eager_load!
Mime::Type.register("application/x-rf1-review", :rf1_review)
capture.call("normal defaults after frozen-registry register", [:json, "*/*"])
Mime::Type.unregister(:rf1_review)
capture.call("normal defaults after frozen-registry unregister", [:json, "*/*"])

ActionView::Base.default_formats = [:html, :json].freeze
Mime::Type.unregister(:json)
capture.call("custom builtin subset after frozen-registry unregister", ["*/*"])
capture.call("custom builtin subset invalid explicit", [:bad, "*/*"])

puts JSON.pretty_generate(ruby: RUBY_DESCRIPTION, order: order, results: results)
