# Ir per call of .new on String and Hash subclasses (the shapes of SafeBuffer.new, SqlLiteral.new(s, retryable:),
# HashWithIndifferentAccess.new) and a plain class as control. ARGV: case, N.
require "lowrail_callgrind"
class SB < String; def initialize(str = ""); @html_safe = true; super; end; end
class Lit < String; def initialize(string, retryable: false); super(string); @retryable = retryable; end; end
class HW < Hash; def initialize(constructor = nil); super(); end; end
class Plain; def initialize(s = ""); @s = s; end; end
S = "abc".freeze
C = { "safebuffer" => -> { SB.new(S) }, "sqlliteral_kw" => -> { Lit.new(S, retryable: true) },
      "hash_sub" => -> { HW.new }, "plain" => -> { Plain.new(S) } }.fetch(ARGV[0])
5000.times { C.call }
n = Integer(ARGV[1])
3.times { GC.start }
GC.disable
LowrailCallgrindBench.start(false)
i = 0; while i < n; C.call; i += 1; end
LowrailCallgrindBench.finish
