# Every public route by which a NUL byte can reach a backtrace location's file name or label.
# One line per case: "name => value.inspect" or "name !! Class: message @ raising-frame".
# The raising frame is built from Location#path/#lineno/#label with inspect, never through Location#to_s,
# so printing it cannot itself hit location_format.
require "erb"
require "tmpdir"

def where(e)
  locs = (e.backtrace_locations || []).first(2)
  return "(no locations)" if locs.empty?
  locs.map { |l| "#{(l.label rescue "<label raised #{$!.message}>")} (#{l.path.to_s.split("/").last.inspect}:#{l.lineno})" }.join(" < ")
end

def t(name)
  r = yield
  puts "#{name} => #{r.inspect}"
rescue Exception => e
  puts "#{name} !! #{e.class}: #{e.message.inspect} @ #{where(e)}"
end

F = "a\0b.rb"
SRC_BT = "caller(0, 1)[0]"

puts "# #{RUBY_DESCRIPTION} parser=#{RubyVM::InstructionSequence.compile('').to_a[4][:parser] rescue '?'}"

# ---- 1. file name routes ----
t("eval/raise/e.backtrace[0]") { begin; eval("raise 'boom'", nil, F); rescue => e; e.backtrace[0]; end }
t("eval/raise/e.message") { begin; eval("raise 'boom'", nil, F); rescue => e; e.message; end }
t("eval/raise/e.backtrace_locations[0].path") { begin; eval("raise 'boom'", nil, F); rescue => e; e.backtrace_locations[0].path; end }
t("eval/raise/full_message") { begin; eval("raise 'boom'", nil, F); rescue => e; e.full_message(highlight: false).lines.first; end }
t("eval/caller") { eval(SRC_BT, nil, F) }
t("eval/caller_locations.to_s") { eval("caller_locations(0, 1)[0].to_s", nil, F) }
t("eval/caller_locations.inspect") { eval("caller_locations(0, 1)[0].inspect", nil, F) }
t("eval/caller_locations.path") { eval("caller_locations(0, 1)[0].path", nil, F) }
t("eval/__FILE__") { eval("__FILE__", nil, F) }
t("eval/Thread#backtrace") { eval("Thread.current.backtrace(0, 2)[1]", nil, F) }
t("eval/each_caller_location.to_s") { eval("def ecl_m = (r = nil; Thread.each_caller_location { |l| r = l.to_s; break }; r); ecl_m", nil, F) }
t("eval/proc called later, caller") { pr = eval("proc { caller(0, 1)[0] }", nil, F); pr.call }
t("eval/def in eval, raise later") { eval("def nul_file_meth = raise('x')", nil, F); begin; nul_file_meth; rescue => e; e.backtrace[0]; end }
t("eval/file via to_str") { o = Object.new; def o.to_str = "a\0b.rb"; eval(SRC_BT, nil, o) }
t("instance_eval") { Object.new.instance_eval(SRC_BT, F) }
t("class_eval") { Class.new.class_eval(SRC_BT, F) }
t("module_eval") { Module.new.module_eval(SRC_BT, F) }
t("instance_exec(n/a: no file arg)") { :na }
t("Binding#eval") { binding.eval(SRC_BT, F) }
t("TOPLEVEL_BINDING.eval") { TOPLEVEL_BINDING.eval(SRC_BT, F) }
t("ERB#filename + result") { e = ERB.new("<%= caller(0, 1)[0] %>"); e.filename = F; e.result(binding) }
t("ERB#location= + result") { e = ERB.new("<%= caller(0, 1)[0] %>"); e.location = [F, 1]; e.result(binding) }
t("ISeq.compile") { RubyVM::InstructionSequence.compile(SRC_BT, F).eval }
t("ISeq.compile_prism") { RubyVM::InstructionSequence.compile_prism(SRC_BT, F).eval }
t("ISeq.compile_parsey") { RubyVM::InstructionSequence.compile_parsey(SRC_BT, F).eval }
t("ISeq.new") { RubyVM::InstructionSequence.new(SRC_BT, F).eval }
t("ISeq.compile(path arg 3)") { RubyVM::InstructionSequence.compile(SRC_BT, "a.rb", F).eval }
t("ISeq.compile_file") { RubyVM::InstructionSequence.compile_file(F) }
t("ISeq.compile_file_prism") { RubyVM::InstructionSequence.compile_file_prism(F) }
t("ISeq.load_from_binary (patched path)") do
  bin = RubyVM::InstructionSequence.compile(SRC_BT, "aXb.rb", "/aXb.rb").to_binary
  n = bin.scan("aXb.rb").size
  RubyVM::InstructionSequence.load_from_binary(bin.gsub("aXb.rb", "a\0b.rb")).tap { |i| print "  (patched #{n}, path=#{i.path.inspect}) " }.eval
end
t("ISeq.load_from_binary (patched, raise)") do
  bin = RubyVM::InstructionSequence.compile("raise 'boom'", "aXb.rb", "/aXb.rb").to_binary
  i = RubyVM::InstructionSequence.load_from_binary(bin.gsub("aXb.rb", "a\0b.rb"))
  begin; i.eval; rescue => e; e.backtrace[0]; end
end
t("ISeq.load_from_binary (patched method label)") do
  bin = RubyVM::InstructionSequence.compile("def fooXbar = caller(0, 1)[0]; fooXbar", "lbl.rb").to_binary
  n = bin.scan("fooXbar").size
  print "  (patched #{n}) "
  RubyVM::InstructionSequence.load_from_binary(bin.gsub("fooXbar", "foo\0bar")).eval
end
t("ISeq.load_from_binary (patched label, raise)") do
  bin = RubyVM::InstructionSequence.compile("def fooYbar = raise('x'); begin; fooYbar; rescue => e; e.backtrace_locations[0].label + ' | ' + e.backtrace[0]; end", "lbl.rb").to_binary
  RubyVM::InstructionSequence.load_from_binary(bin.gsub("fooYbar", "foo\0bar")).eval
end
Dir.mktmpdir do |d|
  t("load") { load((d + "/" + F)) }
  t("load(wrap)") { load((d + "/" + F), true) }
  t("require") { require((d + "/" + F)) }
  t("require_relative") { require_relative((d + "/" + F)) }
  t("autoload") { Object.autoload(:NulAutoload, (d + "/" + F)) }
  t("$LOAD_PATH entry with NUL") { $LOAD_PATH.unshift("#{d}/x\0y"); begin; require("nul_feature_x"); ensure; $LOAD_PATH.shift; end }
  t("File.write NUL path") { File.write((d + "/" + F), "") }
end
t("Kernel#warn uplevel in eval") { eval("warn('w', uplevel: 0)", nil, F); :warned }
t("Prism.parse filepath (no iseq)") { require "prism"; Prism.parse("1", filepath: F).errors.size }

# ---- 2. method name / label routes ----
o = Object.new
def o.m = caller(0, 1)[0]
o.singleton_class.alias_method("x\0y", :m)
t("label/singleton alias_method") { o.send("x\0y") }
o.define_singleton_method(:"q\0r") { |*| caller(0, 1)[0] }
t("label/define_singleton_method") { o.send(:"q\0r") }
k = Class.new do
  define_method(:"z\0w") { raise "in nul method" }
  define_method(:"bl\0k") { [1].map { caller(0, 1)[0] }[0] }
  def plain = caller(0, 1)[0]
  alias_method :"al\0i", :plain
  def raiser = raise("r")
  alias_method :"ra\0i", :raiser
end
t("label/define_method raise e.backtrace[0]") { begin; k.new.send(:"z\0w"); rescue => e; e.backtrace[0]; end }
t("label/define_method raise backtrace_locations[0].label") { begin; k.new.send(:"z\0w"); rescue => e; e.backtrace_locations[0].label; end }
t("label/block in define_method") { k.new.send(:"bl\0k") }
t("label/alias_method of def") { k.new.send(:"al\0i") }
t("label/alias_method of def, raise") { begin; k.new.send(:"ra\0i"); rescue => e; e.backtrace[0]; end }
class NamedK; def m = caller(0, 1)[0]; alias_method :"n\0k", :m; end
t("label/constant-named class alias") { NamedK.new.send(:"n\0k") }
named = Class.new { def m = caller(0, 1)[0]; def r = raise("x"); define_method(:"d\0m") { caller(0, 1)[0] } }
t("label/set_temporary_name with NUL") { named.set_temporary_name("fake\0name"); named.name }
t("label/temp-named class method caller") { named.new.m }
t("label/temp-named class raise e.backtrace[0]") { begin; named.new.r; rescue => e; e.backtrace[0]; end }
t("label/temp-named class + NUL method") { named.new.send(:"d\0m") }
t("label/temp-named singleton") { s = named.new; def s.sm = caller(0, 1)[0]; s.sm }
mod = Module.new { def mm = caller(0, 1)[0] }
t("label/Module temp name NUL") { mod.set_temporary_name("M\0x"); Object.new.extend(mod).mm }
t("label/C method alias (Array#each)") { a = [1]; a.singleton_class.alias_method(:"e\0a", :each); a.send(:"e\0a") { break caller(0, 2)[1] } }
t("label/C method alias raise") { a = [1]; a.singleton_class.alias_method(:"e\0b", :fetch); begin; a.send(:"e\0b", 9); rescue => e; e.backtrace[0]; end }
t("label/define_method(UnboundMethod of C)") { c = Class.new(Array) { define_method(:"f\0e", Array.instance_method(:fetch)) }; begin; c.new.send(:"f\0e", 9); rescue => e; e.backtrace[0]; end }
t("label/C method on temp-named class") { c = Class.new(Array); c.set_temporary_name("Arr\0x"); begin; c.new.fetch(9); rescue => e; e.backtrace[0]; end }
t("label/method_missing NUL name") { c = Class.new { def method_missing(n, *) = caller(0, 1)[0] }; c.new.send(:"mm\0x") }
t("label/full_message, NUL method") { begin; k.new.send(:"z\0w"); rescue => e; e.full_message(highlight: false).lines.first; end }
t("label/Thread#backtrace NUL method") { k2 = Class.new { define_method(:"tb\0x") { Thread.current.backtrace(0, 2)[1] } }; k2.new.send(:"tb\0x") }
t("label/caller_locations.inspect NUL method") { k3 = Class.new { define_method(:"in\0s") { caller_locations(0, 1)[0].inspect } }; k3.new.send(:"in\0s") }
t("label/caller_locations.label NUL method") { k4 = Class.new { define_method(:"lb\0l") { caller_locations(0, 1)[0].label } }; k4.new.send(:"lb\0l") }
t("label/def with NUL in source name") { eval("def src_a\0b = caller(0, 1)[0]; src_a") }
t("label/send dynamic def name via define_method(Method of def)") { c = Class.new { def orig = caller(0, 1)[0] }; c.define_method(:"dm\0x", c.instance_method(:orig)); c.new.send(:"dm\0x") }
t("label/C method alias raise, permanent owner") { Array.alias_method(:"pa\0x", :fetch); begin; [].send(:"pa\0x", 9); rescue => e; [e.backtrace_locations[0].label, e.backtrace[0]]; end }
# uncaught: what the process prints and its exit status
rb = RbConfig.ruby
parser = (RubyVM::InstructionSequence.compile("").to_a[4][:parser] == :prism ? "prism" : "parse.y")
t("uncaught eval raise (child stderr)") { IO.popen([rb, "--parser=#{parser}", "-e", %q{eval("raise 'boom'", nil, "a\0b.rb")}], err: [:child, :out], &:read) + " exit=#{$?.exitstatus}" }
t("uncaught NUL-path raise inside method (child stderr)") { IO.popen([rb, "--parser=#{parser}", "-e", %q{eval("def x = raise('boom')", nil, "a\0b.rb"); x}], err: [:child, :out], &:read) + " exit=#{$?.exitstatus}" }
t("label/define_method with Symbol#to_proc body") { c = Class.new(String) { define_method(:"sp\0x", &:center) }; begin; c.new("s").send(:"sp\0x"); rescue => e; e.backtrace.first(2); end }
t("label/define_method(Method of C, permanent owner) raise") { String.define_method(:"sm\0x", String.instance_method(:center)); begin; "s".send(:"sm\0x"); rescue => e; e.backtrace[0]; end }
