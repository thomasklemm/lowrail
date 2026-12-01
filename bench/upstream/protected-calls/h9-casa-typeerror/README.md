# h9 ZJIT CASA TypeError: minimized and bisected

Under h9 `--zjit` (k0kubun/ruby `zjit-headline9` `e87bbd8780`), CASA raises a `TypeError` at `casa_case.rb:206`
([../request/](../request/README.md)). Master ZJIT (`fb69fe293b`) doesn't raise, and neither does the h9 interpreter.
This is unrelated to protected calls.

## Script

[zsuper_forward.rb](zsuper_forward.rb):

```ruby
class Q; def m(...) = n(...); def n(a, k: nil) = [a, k]; end
class P < Q; def m(a, k: nil) = super; end
o = P.new
5.times { |i| r = o.m(:a, k: :k); raise "#{i} #{r.inspect}" unless r == [:a, :k] }
puts "ok"
```

| Ruby | interpreter | `--zjit --zjit-call-threshold=1` | `=2` | `=3` |
| --- | --- | --- | --- | --- |
| master `fb69fe293b` | ok | ok | ok | ok |
| h9 `e87bbd8780` | ok | ok | `'Q#m': no implicit conversion of Symbol into Hash (TypeError)` | TypeError |
| master + port of `c95320d3fa` (`2f9f4c3a01`) | ok | ok | TypeError | TypeError |
| the port + [forwardable-check.patch](forwardable-check.patch) | | ok | ok | ok |

What the failure needs (variants in the orb only): a zsuper from a method with keyword parameters into a `(...)`
method. Explicit `super(a, k: k)`, positional-only arguments and no zsuper caller all pass. A `(...)` target that
forwards to `n(*a, **kw)` fails too. At threshold 1, `P#m` is compiled before the profile of its `super` exists, so
the call is not specialized.

In CASA the chain is Rails' PostgreSQL insert: `PgStatements#insert(arel, name = nil, ..., returning: nil)` calls a
zsuper `super` into the `dirties_query_cache` wrapper `def insert(...) = super` (`query_cache.rb:33`).
[repro.rb](repro.rb) has that shape: on h9 it fails at thresholds 2, 3 and 5 and passes at 1 and 30.
[casa_trace.rb](casa_trace.rb) with [casa_trace.rb.sh](casa_trace.rb.sh) prints the backtrace in CASA's census copy:
`N=3 ./casa_trace.rb.sh h9 --zjit --zjit-call-threshold=1` for example; over 10 iterations h9 ZJIT raised 160 TypeErrors and master ZJIT none.

## Bisect

`git bisect run` with [bisect_test.sh](bisect_test.sh) (release build, threshold 2) over the 99 commits
`fb69fe293b..e87bbd8780`. [bisect.log](bisect.log) and [bisect-run.log](bisect-run.log) have the log and output.
Good: a37c2dbf1b, 6b87d9bfe3, 2aa67290a9, 8e1070400c, bdfb8cd67f, 716332397d, a18f7a8258 (the parent).

**First bad commit:** `c95320d3facbcd732cec3643acabf2025c0d1f58`, Takashi Kokubun <takashikkbn@gmail.com>,
2026-11-21, "ZJIT: Specialize zsuper from methods with keyword parameters".

The guard commits `4cd6ebded9` ("Guard protected sends with the runtime caller self") and `6b111be2d6` ("Guard
protected sends in inlined frames with the frame's self") are ancestors of `c95320d3fa`. Neither is the first bad
commit, and neither is needed: both are absent from master and from the port, and the port fails.

## The commit on master

`git cherry-pick c95320d3fa` onto `fb69fe293b` conflicts in `hir.rs`, `codegen_tests.rs` and `opt_tests.rs`. Master
already has `CallerArguments` and the super → `SendDirect` path. It lacks the h9 prerequisites
`716332397d` (super with keyword arguments to ISEQ methods) and the `**kwrest` hash support (`KwrestHash`).
[port-c95320d3fa-onto-fb69fe293b.patch](port-c95320d3fa-onto-fb69fe293b.patch) (commit `2f9f4c3a01` in the orb, not
pushed anywhere) keeps the commit's `static_keyword_splat` and the zsuper use of it. Where the commit relies on those
prerequisites, the port keeps master's behavior: explicit `KWARG` supers still fall back, kwrest support is left out,
and a C-function super target with a static keyword splat falls back. The commit's tests aren't ported. With the
port, master reproduces the TypeError.

## Mechanism

A zsuper from `P#m(a, k: nil)` passes its keywords as a new Hash with `KW_SPLAT|KW_SPLAT_MUT`. The commit rewrites
that Hash literal into explicit keyword values for a `SendDirect`, and clears `KW_SPLAT` in the synthetic
`CallerArguments`. That also clears the `FORWARDABLE_CALLEE_BLOCKERS` check in `can_direct_send`, so a `(...)`
target passes. A forwardable callee takes the call site's arguments and callinfo as they are, and the callinfo still
says kw-splat. So `Q#m(...)` gets the bare value `:k` where the kw-splat Hash should be. The same file guards this case
for ordinary sends ("A forwardable callee takes the callinfo as is, so it can't skip the `**kw`"), but the zsuper path
has no such guard.

HIR of `P#m` at threshold 2, from `--zjit-dump-hir` on the `(...)` → `n(*a, **kw)` variant.
[hir-h9.txt](hir-h9.txt) is h9; [hir-master.txt](hir-master.txt) is master:

```
h9:     v60:HashExact = NewHash v57: v22
        v88:BasicObject = SendDirect v41, 0x0, :m (Q#m), v20, v22          # v22 is :k, not the Hash v60
master: v60:HashExact = NewHash v57: v22
        v64:BasicObject = InvokeSuper v41, 0x0, v20, v60 # SendFallbackReason: super: complex argument passing
```

The port shows the same: `v132:HashExact = NewHash v129: v22`, then `SendDirect v112, 0x0, :m, v20, v22`.

[forwardable-check.patch](forwardable-check.patch), applied to the port, falls back when the super target is
forwardable. It makes the minimal script, its variants and `repro.rb` pass. It only confirms the mechanism, and it is
not a proposed fix: no ZJIT test suite was run with it, and whether non-forwardable zsuper targets stay specialized
wasn't checked.

## Posted

2026-12-01, Thomas approved: [comment-draft.md](comment-draft.md) as a commit comment on k0kubun/ruby c95320d3fa, https://github.com/k0kubun/ruby/commit/c95320d3facbcd732cec3643acabf2025c0d1f58#commitcomment-212637036 (review: thermos-sol T-01a230f9-8e84-73ee-a624-29b1c54d0664, ready with fixes, all applied).
