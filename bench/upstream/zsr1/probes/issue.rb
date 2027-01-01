def rest(s, *a) = a
def rest_kw(s, *a, default: 1) = a
def exact(*a) = a
def call_rest(x) = rest(*x, 4)
def call_rest_kw(x) = rest_kw(*x, 4)
def call_exact(x) = exact(*x, 4)
def allocations
  before = GC.stat(:total_allocated_objects)
  yield
  GC.stat(:total_allocated_objects) - before
end
x = [1, 2, 3]
30.times do
  allocations { call_rest(x) }; allocations { call_rest_kw(x) }; allocations { call_exact(x) }
end
p [allocations { call_rest(x) }, allocations { call_rest_kw(x) }, allocations { call_exact(x) }]
