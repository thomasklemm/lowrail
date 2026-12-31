---
id: BP1
repo: ruby/ruby
kind: fix
area: "ZJIT, type_specialize_attrset (backport to ruby_4_1)"
reviewer: astra
branch: backport-41-zjit-attrset-singleton
head: "cae35a9bd81ceaf6b55de2974b7d7205f283ef03"
base: ruby_4_1
built_on: "74609cc7c05ebe3f71d20adbb5cdf7d375857864"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: []
impact: "Ruby 4.1.0 with ZJIT ignores a singleton attribute writer defined after the receiver's class was inferred: the assignment returns the wrong value without an error."
rank:
risky: false
state: merged
pr: 21292
note: "2026-12-29: cherry-pick of master b567909c0e (Eray Bozoglu, author kept; Thomas committer) onto ruby_4_1 74609cc7c0, diff identical to the original. No later zjit/ commits on master, no other backport PR. Regression test fails on the base and passes on the head. Thomas asked us to open it ourselves after an Astra and Neon review, an exception to 'only Thomas writes on ruby/ruby' for the two 4.1 backports."
ownership: {date: 2026-12-29, checked: ["open PRs naming test_attr_accessor_setivar, test_attr_writer_overridden_on_singleton_class, initialize, test that change zjit/src/codegen_tests.rs, zjit/src/hir.rs, zjit/src/hir/opt_tests.rs"], hits: ["names initialize, changes its file (35 open PRs name it): ruby/ruby#19583 (PR, open, tekknolagi): ZJIT: Support .send(:symbol)","names initialize, changes its file (35 open PRs name it): ruby/ruby#20641 (PR, open, tekknolagi): ZJIT: Make Hash.new and Hash.new(capacity: n) faster","names initialize, changes its file (35 open PRs name it): ruby/ruby#20072 (PR, open, fuzzyrichie): [memory ⬇️] Add lazy: true to InstructionSequence.load_from_binary","names test, changes its file (371 open PRs name it): ruby/ruby#20877 (PR, open, k0kubun): ZJIT: Dispatch polymorphic sends by method entry","names test, changes its file (371 open PRs name it): ruby/ruby#21234 (PR, open, yoshi-taka): ZJIT: Handle checktype and inline Array#deconstruct","names test, changes its file (371 open PRs name it): ruby/ruby#19912 (PR, open, thomasklemm): ZJIT: Send Symbol block arguments directly","names test, changes its file (371 open PRs name it): ruby/ruby#19949 (PR, open, nithya4005): ZJIT: Specialize Hash#fetch(key, default)","names test, changes its file (371 open PRs name it): ruby/ruby#19659 (PR, open, thomasklemm): ZJIT: Drop surplus args when yielding to simple ISEQ blocks","names test, changes its file (371 open PRs name it): ruby/ruby#19434 (PR, open, tenderlove): ZJIT: Inline Array#fetch","names test, changes its file (371 open PRs name it): ruby/ruby#13956 (PR, open, sferik): Fix KW_SPECIFIED_BITS_MAX to use Fixnum width","names test, changes its file (371 open PRs name it): ruby/ruby#20922 (PR, open, HoneyryderChuck): YJIT: Inline Integer#zero? for Fixnum receivers","names test, changes its file (371 open PRs name it): ruby/ruby#21258 (PR, open, khasinski): ZJIT: Inline String#setbyte for embedded strings and unknown coderanges","names test, changes its file (371 open PRs name it): ruby/ruby#21055 (PR, open, rafaelfranca): ZJIT: Don't retain profiled operand classes","names test, changes its file (371 open PRs name it): ruby/ruby#21207 (PR, open, khasinski): ZJIT: Add unboxed F64 HIR ops, loop param unboxing, fused branches, and Float/Math inliners"]}
passes:
  - {reviewer: opus, orb: TU-035N5Z6d0tDAxqz28Ogmk3, head: "cae35a9bd81ceaf6b55de2974b7d7205f283ef03", date: 2026-12-29, verdict: nits, open: "optional: the commit subject dropped the PR number"}
  - {reviewer: astra, orb: TU-035N65RXzQf3gey1nH89z9, head: "cae35a9bd81ceaf6b55de2974b7d7205f283ef03", date: 2026-12-29, verdict: approve, open: "none; five ZJIT tests run one by one, HIR snapshots match on 4.1. Neon (TU-035N5YRkjChvlC8Zkm4AB2) also approved: 17-case matrix equals the interpreter on the head, 10 cases differ on the base"}
  - {reviewer: thomas, head: "cae35a9bd81ceaf6b55de2974b7d7205f283ef03", date: 2026-12-29, verdict: approve, open: "approval to open, not a code review: 'Dann selbst öffnen bei Ruby, wichtig ist dass wir passend reviewen lassen, kannst Astra und Neon nehmen dafür'"}
---

# [backport 4.1] ZJIT: Guard specialized attr_writer against singleton-class creation

Backport of b567909c0e3 (#21197).

With ZJIT, 4.1.0 skips a singleton `foo=` that is defined after the receiver's class is known, as after `C.new`:

```ruby
class C
  attr_accessor :foo
end

def test(hook)
  c = C.new
  hook.call(c)
  c.foo = 5
  c
end

31.times { test(proc { }) }

p test(proc { |c| def c.foo=(v); @foo = v * 100; end }).foo # => 5 with --zjit, 500 without
```
