# frozen_string_literal: true

# Arel::Collectors::Composite#<< as on Rails main 439aad5ac9 (private attr_reader :left, :right), against the same
# class reading @left/@right directly. Collectors are built as DatabaseStatements#to_sql_and_binds builds them
# (retryable= then preparable=), and each query does 12 appends. ARGV: variant (reader|ivar), N queries; with
# CG=1 the N queries are bracketed for Callgrind, otherwise objects and ZJIT counters are printed.
class PlainString; def initialize = (@str = +""); def value = @str; def <<(s) = (@str << s; self); end
class SQLString < PlainString
  attr_accessor :preparable, :retryable
  def initialize(*) = (super; @bind_index = 1)
end
class Bind; attr_accessor :retryable; def initialize = (@binds = []); def <<(_) = self; end
class CompositeReader
  attr_accessor :preparable
  attr_reader :retryable
  def initialize(left, right) = (@left = left; @right = right)
  def retryable=(r)
    left.retryable = r
    right.retryable = r
    @retryable = r
  end
  def <<(str)
    left << str
    right << str
    self
  end
  private attr_reader :left, :right
end
class CompositeIvar < CompositeReader
  def <<(str)
    @left << str
    @right << str
    self
  end
end
# Both ivars defined in initialize, so cacheable_query's and to_sql_and_binds's collectors share one shape.
class CompositeInit < CompositeReader
  def initialize(left, right) = (@left = left; @right = right; @retryable = nil; @preparable = nil)
end
K = { "reader" => CompositeReader, "ivar" => CompositeIvar, "init" => CompositeInit }.fetch(ARGV[0])
# MIX=1: every fourth query builds its collector as cacheable_query does (retryable= only, no preparable=).
MIX = ENV["MIX"] == "1"
PARTS = %w[SELECT "posts".* FROM "posts" WHERE "posts"."id" = $1 AND "posts"."state" = $2 LIMIT 1].freeze
$q = 0
def query
  c = K.new(SQLString.new, Bind.new)
  c.retryable = true
  c.preparable = true unless MIX && ($q += 1) % 4 == 0
  i = 0
  while i < 12
    c << PARTS[i]
    i += 1
  end
  c
end
20_000.times { query }
n = Integer(ARGV[1])
if (cg = ENV["CG"])
  require "lowrail_callgrind"
  3.times { GC.start }
  GC.disable
  LowrailCallgrindBench.start(false)
  n.times { query }
  LowrailCallgrindBench.finish
else
  z = defined?(RubyVM::ZJIT) && RubyVM::ZJIT.enabled? && RubyVM::ZJIT.stats_enabled?
  RubyVM::ZJIT.reset_stats! if z
  b = GC.stat(:total_allocated_objects)
  n.times { query }
  printf "%s objects/query %.2f\n", ARGV[0], (GC.stat(:total_allocated_objects) - b).fdiv(n)
  if z
    s = RubyVM::ZJIT.stats
    s.select { |k, v| v.is_a?(Integer) && v > 0 && k.to_s.match?(/getivar_fallback|dynamic_getivar|send_fallback|side_exit_count\z/) }.each { printf "  %-45s %.2f/query\n", _1, _2.fdiv(n) }
  end
end
