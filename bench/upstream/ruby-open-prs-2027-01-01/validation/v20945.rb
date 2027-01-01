module M; def foo = :m; end
class C; include M; end
using Module.new { refine(M) { undef_method :foo } }
d = -> { C.new.foo rescue $!.class }; s = -> { C.new.send(:foo) rescue $!.class }
r = ARGV[0] == "send" ? [s.(), d.()] : [d.(), s.()]
puts "R #{ARGV[0]} first: #{r} public_send #{(C.new.public_send(:foo) rescue $!.class)} method #{(C.new.method(:foo).call rescue $!.class)}"
