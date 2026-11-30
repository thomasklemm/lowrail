bin = RubyVM::InstructionSequence.compile("def fooXbar = caller(0, 1)[0]; fooXbar", "lbl.rb").to_binary
i = RubyVM::InstructionSequence.load_from_binary(bin.gsub("fooXbar", "foo\0bar"))
$stderr.puts "loaded"
p i.eval
