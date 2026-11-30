# Counts OrderedOptions#_get calls per request by call site, after warm-up (Rails main, 4.0.10, interpreter).
#   OO1_CORPUS=census-oo1 OO1_APP=writebook OO1_ONLY="GET books" UPSTREAM_BENCH_TREE=~/w/rails-oo1-base ruby count_get.rb
module UpstreamBench
  CASES = {}
  def self.report(name, &block) = CASES[name] = block
end
load File.expand_path("oo1_requests.rb", __dir__)
UpstreamBench::CASES.each do |name, call|
  20.times { call.call }
  counts = Hash.new(0)
  tp = TracePoint.new(:c_call) { |t| counts["#{t.path.sub(%r{.*/(gems|rails)[^/]*/}, "")}:#{t.lineno}"] += 1 if t.callee_id == :_get }
  n = 50
  tp.enable { n.times { call.call } }
  total = counts.values.sum
  puts "#{name}\t#{(total / n.to_f).round(2)} _get calls per request\t" + counts.sort_by { -_2 }.map { |k, v| "#{k} #{(v / n.to_f).round(2)}" }.join(", ")
end
