# Rubydex against CRuby, and a crash scan (2026-12-29)

Ruby 4.0.9, debug build of main b5f102a2 with all our open PRs and RDX13 merged.

* **`oracle.rb`** loads libraries, looks every constant read of their files up at runtime with its lexical nesting, and
  compares the object with rubydex's target. Four runs over Rails 8.1.4, RuboCop, GraphQL, Mail, Faker, Mustermann and
  others: 26,962 matches (Rails files count in more than one run). `mismatches.tsv` holds the 216 distinct
  differences: 7 wrong targets, 111 unresolved, 36 not indexed, 62 whose target name does not exist at runtime
  (not examined one by one).
* **`panic-scan.rb`** indexes each gem, reopens `Object` and `Kernel` and resolves again. All 1,012 gems pass. On main
  the scan was stopped after 92 crashes, every one the duplicate-reference assertion that RDX9 fixes.

## Gaps found

1. **RBS class aliases are ignored**: `class Mutex = Thread::Mutex` in RBS core gives no `Mutex` declaration, so 45
   reads of `Mutex` and `ConditionVariable` stay unresolved here. Also `Queue` and `SizedQueue`.
2. **Superclass expressions are not visited**: in `class X < DelegateClass(Type::Value)`, `Type::Value` gets no
   reference; the same for `Struct.new(...) { ... }` blocks and `Class.new(DelegateClass(T))` (`gaps14.rb`). 24 constant
   reads in Active Record, Action Pack, Active Support and Active Model 8.1.4, none in 8 census apps including Discourse
   (`superscan.rb`). Same class of bug as RDX7 for mixins.
3. **Arguments of `attr_accessor(*NAMES)` are not visited**: 7 reads in those apps and gems.
4. **An included module's constant loses to a top-level one** (`Symbol` in Action Dispatch's Journey parser): gap 5 in
   the [plan](../../../../docs/upstream/rubydex-plan.md), waits for #1101 and #1102.

Constants made with `const_set` (Arel nodes, Mustermann, concurrent-ruby) are out of reach for a static index.
GitHub searches found no upstream issue or PR for 1 to 3.
