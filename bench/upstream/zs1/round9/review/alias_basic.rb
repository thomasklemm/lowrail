# The PR's regression test scenario, plus variants
50.times { Object == Object }
Module.class_eval { alias_method :==, :equal? }
p [:obj_eq_super, Object.method(:==).super_method]
p [:mod_eq_super, Module.instance_method(:==).super_method]
p [:mod_eq_owner, Module.instance_method(:==).owner]
p [:still_works, Object == Object, Object == String]
