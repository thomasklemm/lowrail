# CCallWithFrame (fixed-arity cfunc) with a Symbol block arg
def frame_sym(a) = a.each_slice(2, &:size)
def frame_sym2(a) = a.min_by(&:-@)
r = nil
30.times { r = [frame_sym([1, 2, 3]), frame_sym2([1, 2, 3])] }
p r
