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
  def self.run = 30.times.map { M.m }.uniq
  r = run
  Ractor.make_shareable(PR) if ARGV[0] == "share"  # PR's captured ep now points to an env copy
  using R                        # refines the cref of M's body env, not the copy's
  p [r, run, PR.call]
end
