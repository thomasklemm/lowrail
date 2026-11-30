# Guarded alias vs module, by filename (2026-11-30)

Feasibility check for an RDX11 fix PR; outcome: no small exact fix, no branch, no queue item.

`scratch_tests.rs` was appended to `rust/rubydex/src/resolution_tests.rs` and run with
`cargo test -p rubydex --lib rdx11 -- --nocapture` (both indexer backends; output deduplicated) on:

* `main.txt`: Shopify/rubydex main 0e26767
* `1091.txt`: #1091's head 76c4679 (adds a CONDITIONAL flag for `||=` writes)

Each form is indexed as `lib/alias.rb` (sorts before `lib/foo.rb`) and `lib/z_alias.rb` (sorts after), with
`module Foo; module Bar; end; end; LegacyFoo = Foo` in `lib/foo.rb`. CRuby 4.0.9, loading foo.rb first, gives
`Foo` the module with `Foo::Bar` for all four guarded forms and for the unconditional alias (alias first raises
NameError, LegacyFoo is undefined).

Findings, identical on both heads:

* All four guarded forms (`unless defined?` modifier and block, `if !defined?`, `||=`) give a ConstantAlias without
  `Foo::Bar` as alias.rb and a Module with `Foo::Bar` as z_alias.rb. #1091 doesn't change `||=` here: its rule skips
  a conditional write whose existing constant has the same owner.
* The unconditional `Foo = LegacyFoo` flips the same way, so the filename dependence is in how alias and namespace
  definitions merge (`Graph#add_declaration` only promotes Constant and Todo), not specific to guards.
* Incremental: resolving z_alias.rb + foo.rb, then deleting foo.rb and resolving again leaves `Foo` a Module with no
  namespace definition, while a fresh resolve of z_alias.rb alone gives a ConstantAlias. A fix that promotes the
  alias would inherit this stale state in the other filename order too.
