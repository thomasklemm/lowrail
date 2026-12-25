def two = yield(1, 2)
def run = two { |a| a + 1 }
r = nil
50.times { r = run }
p r
