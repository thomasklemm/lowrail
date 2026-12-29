# RAILS=path ruby class_attribute_alone.rb
# A library that requires one core extension without `active_support` first, as Solidus core does. On 8.1 and on main
# until dd3407e70 this prints "ok"; since then: NameError, uninitialized constant DescendantsTracker::WeakSet.
$LOAD_PATH.unshift(File.join(ENV.fetch("RAILS"), "activesupport/lib"))
require "active_support/core_ext/class/attribute"
class Search
  class_attribute :terms, default: []
end
puts "ok #{Search.terms.inspect}"
