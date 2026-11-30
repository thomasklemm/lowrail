# A guarded alias in an earlier file turns a module into an alias

While running rubydex on a few Rails apps, I found that a constant becomes a module or an alias depending on file names when one file aliases it under a `defined?` guard and another file defines the module:

```ruby
# lib/alias.rb
Foo = LegacyFoo unless defined?(Foo)

# lib/foo.rb
module Foo
  module Bar; end
end
LegacyFoo = Foo

# lib/object.rb
class Object
  include Foo::Bar
end
```

On main (c7d71c9), `Foo` is a `ConstantAlias`, `Foo::Bar` is never declared, and `include Foo::Bar` doesn't resolve, so `Object`'s ancestors stay partial. Renaming `lib/alias.rb` to `lib/z_alias.rb` makes `Foo` a module and everything resolves. In Ruby, `alias.rb` can only run after `foo.rb` here, since `LegacyFoo` is undefined before it, and then `defined?(Foo)` skips the alias, so `Foo` is always the module.

Because `Object`'s chain stays partial, every class's ancestors stay partial too. In the app where this came up, it accounted for most of the unresolved constant references and made resolution noticeably slower.

I'm not sure which fix fits best: let module definitions win over an alias with the same name, or treat an assignment under `unless defined?(X)` as one that doesn't create `X` when `X` is defined elsewhere.
