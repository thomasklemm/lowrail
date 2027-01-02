require "cases/adapter_test"
ObjectSpace.each_object(Class).select { |c| c < ActiveRecord::TestCase && c.name != "ActiveRecord::AdapterThreadSafetyTest" }.each { |c| c.define_singleton_method(:runnable_methods) { [] } }
class ActiveRecord::AdapterThreadSafetyTest
  m = instance_method("test_#active?_is_synchronized")
  300.times { |i| define_method("test_active_#{i}") { m.bind_call(self) } }
end
