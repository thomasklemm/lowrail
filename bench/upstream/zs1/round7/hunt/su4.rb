class Integer
  def zz = :plain
end
module R
  refine Integer do
    def zz = :refined
  end
end
module M
  module_function
  PR = case ARGV[0]
       when "plain_send" then proc { 1.zz }
       when "lvar" then (x = 1; proc { [x, binding.local_variable_get(:x)] })
       else proc { [1].map(&:zz) }
       end
  define_method(:m, PR)
  def self.run = 30.times.map { M.m }.uniq
  r = run
  Ractor.make_shareable(PR)
  using R
  p [r, run, PR.call]
end
