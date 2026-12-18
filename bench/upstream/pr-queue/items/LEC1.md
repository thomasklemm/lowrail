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
cap_exception: {by: Thomas, date: 2026-12-14, reason: "Thomas approved LEC1 except for the ruby/ruby cap (11th open PR) and then wrote 'Ich erteile die Freigabe für alles. Bitte mit Astra 6.3 jeweils alles reviewen lassen und dann die Aktionen ausführen.': LEC1 opens as an 11th open ruby/ruby PR."}
state: merged
pr: 20782
note: "2026-12-18 (orb T-01a23ac0-3d97-7336-96c9-c89800510ab7): merged by luke-gru 2026-12-17 18:53 UTC as 0750d3c257 at 79d6703902, no comments or reviews (W2). The prepared ZS1 revert ce486895e1 is obsolete: the fix already left #19912 as a147908861 on 2026-12-16. 2026-12-11 (orb T-01a23ac0-3d97-7336-96c9-c89800510ab7): split out of ZS1 at XrXr's request (ZS1 commit 71092414c1), Thomas wants it as its own PR. Pushed to the fork, not opened. Built on 8eadcf64a5, the last master commit before workflow changes the token cannot push (master ba7784b3d6 refused: no workflow scope); 8eadcf64a5 contains the #20102 change and the super_method alias fix, and merging the head into master ba7784b3d6 gives tree 7b3382d9a0, identical to the tested commit 2b13c81a16 on ba7784b3d6. Test test_realias_same_definition_after_cache_clear: without the fix 1 failure (<[:a, :p]> expected but was <[:a, :a, :p]>) in interpreter, --yjit, --zjit, --zjit-call-threshold=1; with the fix 21/21 in all four. alias/method/module/refinement/class/box 684 tests 0 failures interp, yjit, zjit t1; btest 2157 interp and zjit t1, 2154 yjit. Ruby 4.0.7 keeps the alias private, so no clear and no bug. ZS1 without the fix reintroduces a second trigger (bench/upstream/lec1/zs1-without-fix), so ZS1 should merge after this. Review: thermos-sol thread T-01a26498-d62f-7308-93b9-f5d44695f7da never started (orb stuck in the project setup script since 2026-12-11), archived 2026-12-14; restarted as T-01a27453-41e8-762a-b194-f65f4df7f230 (gpt-6.2-sol, high, without project setup), verdict changes on the body only, fixes adopted verbatim 2026-12-14; head unchanged. Astra last pass approves the same head 2026-12-14. Thomas approved opening 2026-12-14 with the cap exception; Astra confirmed head, title and body unchanged. Still merges clean into master 37f5ad805f; that merged tree builds and passes test_alias and the repro in interp/yjit/zjit/zjit t1 (bench/upstream/lec1/merge-37f5ad805f.txt). The fix stays in ZS1, revert ce486895e1 local until LEC1 merges. Head still merges clean into master 047fd5e8fb. Data bench/upstream/lec1."
ownership: {date: 2026-12-11, checked: ["open PRs cross-referencing #20102"], hits: []}
passes:
  - {reviewer: thermos-sol, head: "79d6703902b3aa034d2f3708f16b92196278c405", orb: T-01a27453-41e8-762a-b194-f65f4df7f230, date: 2026-12-14, verdict: changes, open: "body only, both rubrics, no code, test or comment blocker. Must-fix: paragraph 1 (say it is master since #20102, when the cache is populated) and paragraph 3 (release boundary, cross-link ruby/ruby#19912), replacement text adopted verbatim, so no second round needed. Code: the clear only replaces a pointer match with a clone, no deletion or ancestor lookup on the reread (origin, refinement wrappers, module/ICLASS tables, Box classexts); rb_add_alias is the only caller that mutates the returned entry. Test fits test_alias.rb; the vm_method.c comment earns its place. Receipts checked without rerun; merge with current master 047fd5e8fb clean but not built. Nit not taken (would change the pushed head): commit message once the method had been called -> if the method was already cached before the visibility change."}
  - {reviewer: astra, head: "79d6703902b3aa034d2f3708f16b92196278c405", orb: T-01a27459-b534-70ed-9732-8a08c505fc75, date: 2026-12-14, verdict: approve, open: "GPT-6.3 Astra, last pass before opening (DECISIONS c0a5b040), no must-fix. Under the VM lock the clear only replaces a matching method-table pointer with its clone, so the same-slot lookup returns the original or its clone; only rb_add_alias writes through the result. Receipts checked ([:a, :a, :p] before, [:a, :p] after in all four modes), no rebuild. Title, revised body, test and comment read well. Nit (same as thermos-sol, not taken, keeps the pushed head): commit message wording. 2026-12-14 confirm before opening: live fork head 79d6703902b3aa034d2f3708f16b92196278c405, title and body sha256 fc51d154757388ee55040d0bef1b55e579e373932003df790021d9718cff3416 unchanged, approval stands."}
  - {reviewer: thomas, head: "79d6703902b3aa034d2f3708f16b92196278c405", date: 2026-12-14, verdict: approve, open: "via the coordinator: approved opening LEC1 as Astra approved it, title and body unchanged, and the cap exception ('Ich erteile die Freigabe für alles. Bitte mit Astra 6.3 jeweils alles reviewen lassen und dann die Aktionen ausführen.'). The fix stays in ZS1 and its revert stays local until LEC1 merges."}
---

# Return the live entry after clearing the method cache

On Ruby master since #20102, aliasing a public method over a private method with the same definition changes its visibility and clears the method cache. If an instance of a subclass has already called the private method, the clear can replace its entry with a clone. `alias_method` then updates the old entry, so `super` starts from the wrong class:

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

Look the entry up again in the same table after clearing the cache. The slot still holds the entry or its clone. Ruby 4.0.7 keeps `n` private in this example. This PR extracts the method-cache fix from ruby/ruby#19912.
