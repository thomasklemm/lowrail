# Visibility change on a reused entry, then alias: does master already return a stale entry?
50.times { Object == Object }
class Module; private :==; public :==; end
Module.class_eval { alias_method :==, :equal? }
p [Object.method(:==).super_method&.owner, Module.instance_method(:==).super_method&.owner]
