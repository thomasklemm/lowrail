# A bare constant resolves to the top-level constant instead of an included module's

While running rubydex on a few Rails apps, I found a bare constant that resolves to the top-level constant where Ruby finds it in an included module:

```ruby
module A
  module M
    X = 25
  end
end

class C
  include A::M

  def f = X
end

X = 1000
```

Ruby returns 25 from `C.new.f`. On main (c7d71c9), `X` in `f` resolves to the top-level `X`, so `A::M::X` has no references. With `module M` at the top level and `include M`, it resolves to `M::X`.

It looks like `X` is looked up while `include A::M` is still unresolved, finds the top-level `X` through the `Object` fallback for incomplete ancestor chains, and keeps that answer. The design in #1101 moves that fallback behind a final pass (step 3 of `docs/resolution-fixed-point.md`), so this may be useful as a test case for it.
