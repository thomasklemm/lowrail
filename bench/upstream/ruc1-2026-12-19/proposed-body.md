When a refinement undefines a method of an included module, `send` aborts after a direct call:

```ruby
module M; def foo = :m; end
class C; include M; end
using Module.new { refine(M) { undef_method :foo } }
p((C.new.foo rescue $!.class)) # NoMethodError
p C.new.send(:foo)             # [BUG] vm_call_method: unsupported method type (7)
```

If `send` runs first, both calls return `:m`. I reproduced both cases on Ruby 3.4.13, 4.0.10 and master.

When the search stops at `undef`, `resolve_refined_method` discards the entry but keeps the refinement’s iclass in `defined_class`. The module’s method and the `undef` entry then share a cache slot.

This change copies the refinement’s `defined_class` only when the search returns its method. Both calls now raise `NoMethodError` in either order. After a direct call, `public_send` and `method` now find the module’s method.
