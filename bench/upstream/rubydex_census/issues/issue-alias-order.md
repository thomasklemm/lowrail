<!-- Not to be posted (2026-11-30): already reported in Shopify/rubydex#811; retain the filename-dependent reproducer
for a fix PR (thermos-sol and Astra). If a separate post is ever wanted, also take thermos-sol's wording: "Classes that
inherit from `Object` also keep partial ancestor chains." -->
# A guarded alias in an earlier file turns a module into an alias

Related to #811, a guarded alias and a module definition with the same name resolve differently depending on their filenames:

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

On main (c7d71c9), `Foo` is a `ConstantAlias`, `Foo::Bar` is never declared, and `include Foo::Bar` remains unresolved. Renaming `lib/alias.rb` to `lib/z_alias.rb` makes `Foo` a module and resolves the include. With `foo.rb` loaded first, Ruby skips the guarded assignment; loading `alias.rb` first raises `NameError` for `LegacyFoo`.

This leaves `Object`'s ancestor chain, and chains that inherit from it, partial. In one app, removing only the guarded alias eliminated most unresolved constant references and reduced resolution time.
