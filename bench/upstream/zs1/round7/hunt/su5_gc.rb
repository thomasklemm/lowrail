# Does ZJIT keep the pre-make_shareable env alive? Its address is baked into code as specval.
module M
  module_function
  PR = (x = "keep".freeze; proc { [x, binding.local_variable_get(:x)] })
  define_method(:m, PR)
end
def run = 30.times.map { M.m }.uniq
r = run
Ractor.make_shareable(M::PR)
5.times { GC.start(full_mark: true, immediate_sweep: true); 100_000.times.map { [Object.new, "x" * 40] } }
p [r, run]
