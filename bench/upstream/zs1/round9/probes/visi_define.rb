50.times { Object == Object }
Module.class_eval { private; define_method(:==, BasicObject.instance_method(:equal?)) }
p [Module.private_method_defined?(:==), Module.instance_method(:==).owner, Module.instance_method(:==).super_method&.owner]
50.times { Object.send(:==, Object) }
p((Object == Object rescue $!.class))
