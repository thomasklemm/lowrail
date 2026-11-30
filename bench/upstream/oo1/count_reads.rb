# Reads per request by key (the first _get of each read through the default procs); env as in count_get.rb.
module UpstreamBench
  CASES = {}
  def self.report(name, &block) = CASES[name] = block
end
load File.expand_path("oo1_requests.rb", __dir__)
$k = Hash.new(0); $depth = 0
ActiveSupport::OrderedOptions.prepend(Module.new { define_method(:_get) { |k| $k[k] += 1 if $on && $depth == 0; $depth += 1; begin; super(k); ensure; $depth -= 1; end } })
UpstreamBench::CASES.each do |name, call|
  20.times { call.call }
  $k.clear; $on = true; body = nil; 10.times { call.call }; $on = false
  puts "#{name} reads per request: " + $k.sort_by { -_2 }.map { |k, v| "#{k} #{v / 10.0}" }.join(", ")
end
