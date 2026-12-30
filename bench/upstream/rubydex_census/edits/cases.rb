arg = ARGV.dup; load File.join(__dir__, "edits.rb")
CASES = {
 "1a placeholder: delete compact class" => [{ "a.rb" => ["class Foo::Bar; end"], "b.rb" => ["p Foo"] }, [["a.rb", nil]]],
 "1b placeholder: then alias defines it" => [{ "a.rb" => ["class Foo::Bar; end"], "c.rb" => ["class Real; end"] }, [["a.rb", nil], ["b.rb", ["Foo = Real"]]]],
 "1c placeholder: then class defines it" => [{ "a.rb" => ["class Foo::Bar; end"] }, [["a.rb", nil], ["b.rb", ["class Foo; end"]]]],
 "1d child of placeholder" => [{ "a.rb" => ["class Foo::Bar; end"], "b.rb" => ["class Kid < Foo; end"] }, [["a.rb", nil]]],
 "2a add extend, body has self call" => [{ "a.rb" => ["class K; attr_x :a; end"], "m.rb" => ["module M; def x; end; end"] }, [["b.rb", ["class K; extend M; end"]]]],
 "2b add extend, def self.s" => [{ "a.rb" => ["class K; def self.s; end; end"], "m.rb" => ["module M; def x; end; end"] }, [["b.rb", ["class K; extend M; end"]]]],
 "2c same file: extend added" => [{ "a.rb" => ["class K; def self.s; end; end"], "m.rb" => ["module M; def x; end; end"] }, [["a.rb", ["class K; extend M; def self.s; end; end"]]]],
 "2d same file: superclass added" => [{ "a.rb" => ["class K; def self.s; end; end"], "p.rb" => ["class P; def self.x; end; end"] }, [["a.rb", ["class K < P; def self.s; end; end"]]]],
 "2e same file extend, reopened elsewhere" => [{ "a.rb" => ["class K; def self.s; end; end"], "r.rb" => ["class K; def self.t; end; end"], "m.rb" => ["module M; def x; end; end"] }, [["a.rb", ["class K; extend M; def self.s; end; end"]]]],
 "2f superclass added, reopened elsewhere" => [{ "a.rb" => ["class K; def self.s; end; end"], "r.rb" => ["class K; def self.t; end; end"], "p.rb" => ["class P; def self.x; end; end"] }, [["a.rb", ["class K < P; def self.s; end; end"]]]],
 "2g reopen with extend+unresolved include" => [{ "a.rb" => ["class K; include Gone; foo; end"], "m.rb" => ["module M; end"] }, [["b.rb", ["class K; extend M; end"]]]],
 "3a missing mixin appears, no V elsewhere" => [{ "a.rb" => ["class K; include M; p V; end"] }, [["m.rb", ["module M; V = 1; end"]]]],
 "3b missing mixin appears, top V" => [{ "a.rb" => ["V = 1", "class K; include M; p V; end"] }, [["m.rb", ["module M; V = 1; end"]]]],
 "3c missing superclass appears, top V" => [{ "a.rb" => ["V = 1", "class K < P; p V; end"] }, [["m.rb", ["class P; V = 1; end"]]]],
 "3d existing mixin gains V, top V" => [{ "a.rb" => ["V = 1", "class K; include M; p V; end"], "m.rb" => ["module M; end"] }, [["m.rb", ["module M; V = 1; end"]]]],
 "4a constant removed after a ref file" => [{ "a.rb" => ["module M; V = 1; end"], "b.rb" => ["module M; p V; end"], "c.rb" => ["module M; p V; end"] }, [["b.rb", nil], ["a.rb", ["module M; end"]]]],
 "4b constant removed" => [{ "a.rb" => ["module M; V = 1; end"], "c.rb" => ["module M; p V; end"] }, [["a.rb", ["module M; end"]]]],
 "4c moved to other namespace" => [{ "a.rb" => ["module M; V = 1; end"], "b.rb" => ["module M; p V; end"], "c.rb" => ["module M; p V; end"] }, [["b.rb", nil], ["a.rb", ["V = 1"]]]],
 "5a private_constant before const file" => [{ "a.rb" => ["module M; private_constant :V; end"] }, [["b.rb", ["module M; V = 1; end"]]]],
 "5b const deleted, visibility stays" => [{ "a.rb" => ["module M; private_constant :V; end"], "b.rb" => ["module M; V = 1; end"] }, [["b.rb", nil]]],
 "5c const file edited" => [{ "a.rb" => ["module M; private_constant :V; end"], "b.rb" => ["module M; V = 1; end"] }, [["b.rb", ["module M; V = 1; X = 1; end"]]]],
 "5d def file edited, private elsewhere" => [{ "a.rb" => ["class K; private :x; end"], "b.rb" => ["class K; def x; end; end"] }, [["b.rb", ["class K; def x; end; def y; end; end"]]]],
 "6a include removed, superclass via it" => [{ "a.rb" => ["module M; include N; end"], "b.rb" => ["module M; class Sub < P; end; end"], "n.rb" => ["module N; class P; end; end"] }, [["a.rb", ["module M; end"]]]],
 "6b include removed, reference via it" => [{ "a.rb" => ["module M; include N; end"], "b.rb" => ["module M; p P; end"], "n.rb" => ["module N; class P; end; end"] }, [["a.rb", ["module M; end"]]]],
 "7 fresh: V in M1 with M2::V and ::V" => [{ "b.rb" => ["module M1; p K2; p V; end", "module M1; include M2; end"], "d.rb" => ["module M2; V = 1; end"] }, [["c.rb", ["V = 1"]]]],
}
CASES.each do |k, (i, s)|
  r = guarded(i, s, last_only: true)
  puts "#{k.ljust(44)} #{r ? "DIFF" : "same"}"
  (r[1].first(3)).each { |n, a, b| puts "      #{n}: edited=#{a.inspect[0, 130]} fresh=#{b.inspect[0, 130]}" } if r && ENV["V"]
end
