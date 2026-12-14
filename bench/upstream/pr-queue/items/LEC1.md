---
id: LEC1
repo: ruby/ruby
kind: fix
area: "vm_method.c, rb_method_entry_make (same-definition reuse with a visibility change)"
reviewer: "XrXr (asked for it as its own PR on ZS1's PR); luke-gruber (author of the change that introduced it)"
branch: thomasklemm/live-entry-after-cache-clear
head: "79d6703902b3aa034d2f3708f16b92196278c405"
base: master
built_on: "8eadcf64a5"
introduced_by: 20102
tracker: []
depends_on: []
stacked_on:
alternative_of:
impact: "on master since the #20102 change, alias_method onto a private same-definition entry in a class with subclasses updates an obsolete entry after the cache clear clones it; super in the alias starts from the wrong class ([:a, :a, :p] instead of [:a, :p]); Ruby 4.0.7 not affected"
evidence:
  - bench/upstream/lec1
rank: 1
risky: false
state: built
pr:
note: "2026-12-11 (orb T-01a23ac0-3d97-7336-96c9-c89800510ab7): split out of ZS1 at XrXr's request (ZS1 commit 71092414c1), Thomas wants it as its own PR. Pushed to the fork, not opened. Built on 8eadcf64a5, the last master commit before workflow changes the token cannot push (master ba7784b3d6 refused: no workflow scope); 8eadcf64a5 contains the #20102 change and the super_method alias fix, and merging the head into master ba7784b3d6 gives tree 7b3382d9a0, identical to the tested commit 2b13c81a16 on ba7784b3d6. Test test_realias_same_definition_after_cache_clear: without the fix 1 failure (<[:a, :p]> expected but was <[:a, :a, :p]>) in interpreter, --yjit, --zjit, --zjit-call-threshold=1; with the fix 21/21 in all four. alias/method/module/refinement/class/box 684 tests 0 failures interp, yjit, zjit t1; btest 2157 interp and zjit t1, 2154 yjit. Ruby 4.0.7 keeps the alias private, so no clear and no bug. ZS1 without the fix reintroduces a second trigger (bench/upstream/lec1/zs1-without-fix), so ZS1 should merge after this. Review: thermos-sol thread T-01a26498-d62f-7308-93b9-f5d44695f7da never started (orb stuck in the project setup script since 2026-12-11), archived 2026-12-14; restarted as T-01a27453-41e8-762a-b194-f65f4df7f230 (gpt-6.2-sol, high, without project setup), thermos-opus fallback if no verdict by 12:40 UTC. Head still merges clean into master 047fd5e8fb. Data bench/upstream/lec1."
ownership: {date: 2026-12-11, checked: ["open PRs cross-referencing #20102"], hits: []}
passes: []
---

# Return the live entry after clearing the method cache

Since #20102, `alias_method` onto a private method with the same definition makes it public again, which reuses the method entry and clears the method cache. In a class with subclasses that clear can replace the entry with a clone, and `alias_method` then updates the old one. Once the method has been called, `super` in the alias starts from the wrong class:

```ruby
class P; def m = [:p]; end
class A < P; def m = [:a, *super]; end
class B < A; end
class C < B; end
B.define_method(:n, A.instance_method(:m))
B.send(:private, :n)
C.new.send(:n)
B.alias_method :n, :m
p B.new.n # => [:a, :a, :p], expected [:a, :p]
```

This looks the entry up again after clearing the cache. The clear only puts a clone of the same entry in that slot, so the result is that entry or its clone.
