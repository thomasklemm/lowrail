50.times { Object == Object }
Module.class_eval { alias_method :==, :equal? }
p [Object.method(:==).super_method&.owner, Module.instance_method(:==).super_method&.owner]
