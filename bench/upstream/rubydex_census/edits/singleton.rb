arg = ARGV.dup; load File.join(__dir__, "edits.rb")
{
 "parent gains extend, child has macro" => [{ "p.rb" => ["class App; end"], "u.rb" => ["class User < App; has_many :x; end"], "m.rb" => ["module M; def x; end; end"] }, [["p.rb", ["class App; extend M; end"]]]],
 "parent gains superclass, child has macro" => [{ "p.rb" => ["class App; end"], "u.rb" => ["class User < App; has_many :x; end"], "b.rb" => ["class Base; def self.x; end; end"] }, [["p.rb", ["class App < Base; end"]]]],
 "own file, macro, extend added" => [{ "u.rb" => ["class User; has_many :x; end"], "m.rb" => ["module M; end"] }, [["u.rb", ["class User; extend M; has_many :x; end"]]]],
 "own file, macro, superclass added" => [{ "u.rb" => ["class User; has_many :x; end"], "p.rb" => ["class App; end"] }, [["u.rb", ["class User < App; has_many :x; end"]]]],
 "own file, superclass added, reopened with macro" => [{ "u.rb" => ["class User; end"], "d.rb" => ["class User; has_many :x; end"], "p.rb" => ["class App; end"] }, [["u.rb", ["class User < App; end"]]]],
 "new reopening file extends" => [{ "u.rb" => ["class User; has_many :x; end"], "m.rb" => ["module M; end"] }, [["d.rb", ["class User; extend M; end"]]]],
 "new reopening file, superclass" => [{ "u.rb" => ["class User; has_many :x; end"], "p.rb" => ["class App; end"] }, [["d.rb", ["class User < App; end"]]]],
 "same, but class called from outside" => [{ "u.rb" => ["class User; end"], "c.rb" => ["User.find"], "m.rb" => ["module M; end"] }, [["d.rb", ["class User; extend M; end"]]]],
 "called from outside, own file edited" => [{ "u.rb" => ["class User; end"], "c.rb" => ["User.find"], "m.rb" => ["module M; end"] }, [["u.rb", ["class User; extend M; end"]]]],
 "called outside, superclass added in own file" => [{ "u.rb" => ["class User; end"], "c.rb" => ["User.find"], "p.rb" => ["class App; end"] }, [["u.rb", ["class User < App; end"]]]],
 "superclass file appears later" => [{ "u.rb" => ["class User < App; has_many :x; end"], "b.rb" => ["class Base; def self.y; end; end"] }, [["p.rb", ["class App < Base; def self.x; end; end"]]]],
 "extended module appears later" => [{ "u.rb" => ["class User; extend M; has_many :x; end"] }, [["m.rb", ["module M; def y; end; end"]]]],
 "extend removed from reopening" => [{ "u.rb" => ["class User; has_many :x; end"], "m.rb" => ["module M; end"], "d.rb" => ["class User; extend M; end"] }, [["d.rb", nil]]],
}.each { |k, (i, s)| r = guarded(i, s, last_only: true); puts "#{k.ljust(48)} #{r ? "DIFF #{r[1].map { |n, a, b| [n, (a - b rescue a), (b - a rescue b)] }.first(2).inspect[0, 260]}" : "same"}" }
