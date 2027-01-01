class C; def foo = :C; end
module M; end
class D < C; include M; end
Module.new { refine(M) { def foo = :M } }
r = [D.new.foo, (D.new.send(:foo) rescue $!.class), (D.new.public_send(:foo) rescue $!.class), (D.new.method(:foo).call rescue $!.class), D.new.respond_to?(:foo)]
Module.new { refine(Kernel) { def ==(o) = false } }
puts "R direct/send/public_send/method/respond_to #{r} Object != #{((Object.new != 1) rescue $!.class)}"
