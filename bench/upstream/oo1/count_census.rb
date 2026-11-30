# InheritableOptions parent reads per request on a census app, every workload (Rails main, 4.0.10, interpreter):
# reads (the first _get of a read that misses its own level), protected _get calls, and the keys read most.
#   OO1_CORPUS=census-oo1 OO1_APP=blog OO1_ONLY='*' UPSTREAM_BENCH_TREE=RAILS_TREE ruby count_census.rb
module UpstreamBench
  CASES = {}
  def self.report(name, &block) = CASES[name] = block
end
load File.expand_path("oo1_requests.rb", __dir__)
$reads = Hash.new(0); $calls = 0; $depth = 0; $on = false
ActiveSupport::OrderedOptions.prepend(Module.new do
  define_method(:_get) do |k|
    if $on
      $reads[k] += 1 if $depth == 0
      $calls += 1
    end
    $depth += 1
    begin
      super(k)
    ensure
      $depth -= 1
    end
  end
end)
n = 10
UpstreamBench::CASES.each do |name, call|
  begin
    5.times { call.call }
    $reads.clear; $calls = 0
    $on = true
    n.times { call.call }
    $on = false
    top = $reads.sort_by { -_2 }.first(4).map { |k, v| "#{k} #{(v / n.to_f).round(1)}" }.join(", ")
    puts [name, ($reads.values.sum / n.to_f).round(1), ($calls / n.to_f).round(1), top].join("\t")
  rescue => e
    $on = false
    puts [name, "error", e.class, e.message[0, 80]].join("\t")
  end
end
