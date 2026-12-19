An active refinement that undefines a method of an included module makes `send` abort after a direct call:

```ruby
module M; def foo = :m; end
class C; include M; end
using Module.new { refine(M) { undef_method :foo } }
p((C.new.foo rescue $!.class)) # NoMethodError
p C.new.send(:foo)             # [BUG] vm_call_method: unsupported method type (7)
```

In the other order, both calls return `:m`. This happens on 3.4, 4.0 and master, with and without YJIT and ZJIT.

`resolve_refined_method` passed the caller's `defined_class` pointer to the search in the refinement. When that search stopped at the undef, the refinement's iclass was still written there, and the module's method was then looked up in it, returning whatever an earlier call had cached. This writes `defined_class` only when the refinement's method is returned, so `send` raises NoMethodError in either order, like the direct call.

`public_send` and `method` now find the module's method in either order; after a direct call, they used to find the undef entry.
