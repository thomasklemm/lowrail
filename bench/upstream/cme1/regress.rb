def assert_equal(e, a) = (e == a or raise "expected #{e.inspect}, got #{a.inspect}")
      bound = Object.new
      [
        [Class.new { def foo = :iseq }, [], :iseq],
        [Class.new { define_method(:foo, Kernel.instance_method(:object_id)) }, [], :object_id],
        [Class.new { define_method(:foo, &bound.method(:itself)) }, [], bound],
        [Class.new { attr_reader :foo }, [], nil],
        [Class.new { attr_writer :bar; alias_method :foo, :bar= }, [1], 1],
        [Struct.new(:foo), [], nil],
        [Struct.new(:bar) { alias_method :foo, :bar= }, [1], 1],
      ].each do |klass, args, expected|
        receiver = klass.new
        expected = receiver.object_id if expected == :object_id
        kw = Object.new
        kw.define_singleton_method(:to_hash) do
          klass.remove_method(:foo)
          3.times { GC.start; Array.new(50_000) { Object.new } }
          {}
        end
        assert_equal(expected, receiver.foo(*args, **kw))
      end
puts :ok
