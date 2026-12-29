---
id: BP2
repo: ruby/ruby
kind: fix
area: "vm_method.c, mark_cc_entry_i (backport to ruby_4_1)"
reviewer: astra
branch: backport-41-callcache-leak
head: "e71f728ab0ab719a88d30f619cd79c5b91e5726a"
base: ruby_4_1
built_on: "74609cc7c05ebe3f71d20adbb5cdf7d375857864"
introduced_by:
depends_on: []
stacked_on:
alternative_of:
thread: T-01a19978-214a-7547-8319-0117b72a0dc7
evidence: [bench/upstream/bp2]
impact: "Ruby 4.1.0 with a single Ractor keeps removed methods alive when the same name is never looked up again."
rank:
risky: true
state: held
pr:
note: "2026-12-29: cherry-pick of master 6ac3056ec2 (Peter Zhu, author kept) onto ruby_4_1 74609cc7c0. Astra and Opus approved; Neon found that it exposes an older bug, reproduced by the coordinator, so it is not opened. vm_call_iseq_setup reads the method entry again after vm_callee_setup_arg, which can run Ruby code (Warning.warn with strict_unused_block, or to_hash for **). If that code removes the method and a GC runs, 4.1.0 is safe because the call cache table still marks the entry; with this commit the table drops it. RUBY_DEBUG builds, class with a subclass: base passes, head aborts in vm_cc_cme (vm_callinfo.h:464). A leaf class aborts on both. Released 4.0.7, which pruned the same way, segfaults in vm_call_iseq_setup_normal in the warn mode (remove_during_call.rb, nearly every variant) and passes the to_hash mode. Release builds of head at O1, O2 and O3 (gcc 12, no JIT) do not crash: gdb finds the entry only in leftover machine stack slots (holder.gdb), so it survives by luck of the stack layout. Master has the same code since 6ac3056ec2. Likely fix, not built: keep the entry in a local with RB_GC_GUARD across vm_callee_setup_arg, on master first. Neon's second point, a race under MMTk's parallel marking, is source reading only."
passes:
  - {reviewer: opus, orb: TU-035N5Z6d0tDAxqz28Ogmk3, head: "e71f728ab0ab719a88d30f619cd79c5b91e5726a", date: 2026-12-29, verdict: approve, open: "did not test method removal during argument setup"}
  - {reviewer: astra, orb: TU-035N65RXzQf3gey1nH89z9, head: "e71f728ab0ab719a88d30f619cd79c5b91e5726a", date: 2026-12-29, verdict: approve, open: "did not test method removal during argument setup; Neon (TU-035N5YRkjChvlC8Zkm4AB2) asked for changes, confirmed by the coordinator"}
---

# [backport 4.1] Memory leak of callcache in single Ractor mode

Held, see the note.
