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
  PR = proc { [1].map(&:zz) }
  PR2 = proc { [1].map(&:zz) }
  define_method(:m, PR)
  def self.call = M.m
  r = 30.times.map { M.call }.uniq
  Ractor.make_shareable(PR) if ARGV[0] == "share"
  using R
  p [r, 30.times.map { M.call }.uniq, PR.call, PR2.call]
end
