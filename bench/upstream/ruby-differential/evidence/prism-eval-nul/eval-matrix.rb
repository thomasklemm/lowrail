# eval entry points x source encodings x file names x source kinds; one line per case:
# "case => ok VALUE" or "case !! Class: message". SyntaxError messages differ between parsers by design, so only
# their class is printed.
o = Object.new
class << o; def to_str = "a\0b.rb"; end
ok_str = Object.new
class << ok_str; def to_str = "dyn.rb"; end

FILES = {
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
ENTRIES.each do |en, fn|
  SOURCES.each do |sn, s|
    FILES.each do |fnm, f|
      r = begin
        v = fn.(s, f)
        "ok #{v.inspect} #{v.encoding rescue nil}"
      rescue SyntaxError => e
        "!! SyntaxError"
      rescue Exception => e
        "!! #{e.class}: #{e.message}"
      end
      puts "#{en} | #{sn} | #{fnm} => #{r}"
    end
  end
end
