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
  define_method(:m, PR)          # with module_function, M.m's bmethod proc is PR itself (no dup)
  def self.call = M.m
  r = 30.times.map { M.call }.uniq
  Ractor.make_shareable(PR)      # PR's captured ep now points to an env copy
  using R                        # duplicates the cref in M's body env only, not in the copy
  p [r, 30.times.map { M.call }.uniq, PR.call]
end
