# eval entry points x source encodings x file names x source kinds; one line per case:
# "case => ok VALUE" or "case !! Class: message". SyntaxError messages differ between parsers by design, so only
# their class is printed. File names are built fresh per case, and each line ends with whether the file name object
# is frozen afterwards (eval freezes some through rb_fstring). The last section evals without a file name inside an
# eval whose file name is wide or odd, so the default "(eval at ...)" path is built from it.
o = Object.new
class << o; def to_str = "a\0b.rb"; end
ok_str = Object.new
class << ok_str; def to_str = "dyn.rb"; end

SC = Class.new(String)
FILES = {
  "subclass" => -> { SC.new("ok.rb") }, "subclass-nul" => -> { SC.new("a\0b.rb") },
  "singleton" => -> { x = +"ok.rb"; def x.to_s = "x"; x }, "plain-dup" => -> { +"f.rb" },
  "none" => :none, "nil" => nil, "plain" => "f.rb", "frozen" => "f.rb".freeze, "nul" => "a\0b.rb", "nul-frozen" => "a\0b.rb".freeze,
  "trailing-nul" => "f.rb\0", "utf16-plain" => "f.rb".encode("UTF-16LE"), "utf16-nulchar" => "a\0b".encode("UTF-16LE"),
  "binary-nul" => "a\0\xFF".b, "eucjp" => "\u3042.rb".encode("EUC-JP"), "to_str-nul" => o, "to_str-ok" => ok_str,
  "invalid-utf8" => "\xFF.rb".dup.force_encoding("UTF-8"),
}
SOURCES = {
  "utf8" => "__FILE__", "utf16" => "__FILE__".encode("UTF-16LE"), "utf32" => "__FILE__".encode("UTF-32BE"),
  "binary" => "__FILE__".b, "eucjp" => "__FILE__".encode("EUC-JP"), "syntax-error" => "def (", "nul-in-source" => "__FILE__\0junk",
}
ENTRIES = {
  "eval" => ->(s, f) { f == :none ? eval(s) : eval(s, nil, f) },
  "eval+binding" => ->(s, f) { f == :none ? eval(s, binding) : eval(s, binding, f) },
  "Binding#eval" => ->(s, f) { f == :none ? binding.eval(s) : binding.eval(s, f) },
  "instance_eval" => ->(s, f) { f == :none ? Object.new.instance_eval(s) : Object.new.instance_eval(s, f) },
  "class_eval" => ->(s, f) { f == :none ? Class.new.class_eval(s) : Class.new.class_eval(s, f) },
  "module_eval" => ->(s, f) { f == :none ? Module.new.module_eval(s) : Module.new.module_eval(s, f) },
  "nested eval" => ->(s, f) { b = binding; f == :none ? eval("eval(s)", b, "outer.rb") : eval("eval(s, nil, f)", b, "outer.rb") },
}
def run
  v = yield
  "ok #{v.inspect} #{v.encoding rescue nil}"
rescue SyntaxError
  "!! SyntaxError"
rescue Exception => e
  "!! #{e.class}: #{e.message}"
end

ENTRIES.each do |en, fn|
  SOURCES.each do |sn, s|
    FILES.each do |fnm, mk|
      f = mk.is_a?(Proc) ? mk.() : (mk.is_a?(String) && !mk.frozen? ? mk.dup : mk)
      r = run { fn.(s, f) }
      puts "#{en} | #{sn} | #{fnm} => #{r} | frozen=#{f.frozen? if f.is_a?(String)}"
    end
  end
end

OUTER = { "utf8" => "outer.rb", "utf16" => "outer.rb".encode("UTF-16LE"), "utf32" => "outer.rb".encode("UTF-32BE"),
          "eucjp" => "あ.rb".encode("EUC-JP"), "binary" => "o\xFF.rb".b }
OUTER.each do |on, of|
  SOURCES.each do |sn, s|
    ENTRIES.each_key.first(1).each do
      r = run { eval("eval(s)", binding, of) }
      puts "default-path outer=#{on} | inner #{sn} => #{r}"
      r = run { eval("binding.eval(s)", binding, of) }
      puts "default-path Binding#eval outer=#{on} | inner #{sn} => #{r}"
      r = run { eval("Object.new.instance_eval(s)", binding, of) }
      puts "default-path instance_eval outer=#{on} | inner #{sn} => #{r}"
    end
  end
end
