require "active_support/all"; require "active_support/syntax_error_proxy"
require "tmpdir"; dir = Dir.mktmpdir
{
  "latin1 string, no magic comment" => "class A\n  NAME = \"M\xFCnchen\"\nend\n".b,
  "latin1 comment, valid code" => "# M\xFCnchen\nclass B\nend\n".b,
  "latin1 comment, syntax error nearby" => "class C\n  # M\xFCnchen\n  def x(\nend\n".b,
  "declared latin1, syntax error nearby" => "# encoding: iso-8859-1\nclass D\n  X = \"M\xFCnchen\"\n  def x(\nend\n".b,
  "utf8, syntax error nearby" => "class E\n  # München\n  def x(\nend\n".b,
  "utf8 long line, syntax error" => ("class F\n  X = \"" + "ü" * 300 + "\" ) + \"" + "ü" * 300 + "\"\nend\n").b,
  "utf8 long line 2" => ("class G\n  X = \"a" + "ü" * 300 + "\" ) + \"" + "ü" * 300 + "\"\nend\n").b,
  "latin1 identifier" => "class H\n  def M\xFCnchen\n  end\nend\n".b,
  "latin1 on the broken line" => "class I\n  x = (1 + # M\xFCnchen\nend\n".b,
  "latin1 regexp" => "class J\n  X = /M\xFCnchen/\nend\n".b,
  "latin1 symbol" => "class K\n  X = :M\xFCnchen\nend\n".b,
  "latin1 heredoc, unclosed" => "class L\n  X = <<~A\n  M\xFCnchen\n".b,
  "latin1 constant assigned twice line" => "class M\n  1 = \"M\xFCnchen\"\nend\n".b,
  "cut utf8 at the end" => "class N\n  x = \"M\xC3".b,
  "invalid magic comment" => "# encoding: M\xFCnchen\nclass O\nend\n".b,
}.each_with_index do |(name, code), i|
  file = File.join(dir, "f#{i}.rb"); File.binwrite(file, code)
  begin
    load file
    puts "%-40s loads" % name
  rescue SyntaxError, ArgumentError => e
    r = begin; p = ActiveSupport::SyntaxErrorProxy.new(e); p.backtrace_locations; p.backtrace; "ok"; rescue => x; "#{x.class}: #{x.message[0, 60]} #{x.backtrace.first[/[^\/]+$/]}"; end
    puts "%-40s message %s valid=%s -> %s" % [name, e.message.encoding, e.message.valid_encoding?, r]
  end
end

puts RUBY_DESCRIPTION
