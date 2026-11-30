Title: Look up a mixin before the mixins added after it

When a class includes two modules that it can only reach through its superclass, neither include resolves, and the constants read through them stay unresolved too:

```ruby
class Base
  module Rate; end
  module Price; end
end

class Synth < Base
  include Rate
  include Price
end
```

Ruby gives `[Synth, Base::Price, Base::Rate, Base, ...]`. While both are unresolved, the lookup of each one stops at the other's entry in the partial ancestor chain, so the resolution loop gives up on both. Prepends run into the same cycle.

Ruby looks up a mixin's constant when the `include` or `prepend` runs, before the later mixins are added. The ancestor search now skips those later mixins when it looks up that mixin itself, which also keeps a later include or a top-level constant of the same name from being picked. Other lookups search the chain as before.

Fixes #1106
