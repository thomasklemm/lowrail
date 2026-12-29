# CME1: method entry freed when argument setup removes the method

Queue item [CME1](../pr-queue/items/CME1.md). Branch `keep-cme-entry-alive` on thomasklemm/ruby, one commit
`9a61b0d9e5` on ruby/ruby master `941f90bf95`: vm_args.c +15/−4, vm_insnhelper.c +18/−7 (44 changed C lines) and a
50-line test in `test/ruby/test_method_cache.rb`. Branch `keep-cme-super-cc` keeps the reviewed `c83139a617`, which
lost an attr write through `send` while a `c_call` hook was on (below).

## The bug and the fix

Argument setup can run Ruby code at three kinds of point: `to_hash` for a `**` argument
(`vm_caller_setup_keyword_hash`, `ignore_keyword_hash_p`), a `Warning.warn` override called by `warn_unused_block`
under `Warning[:strict_unused_block]`, and a `c_call` hook in `VM_CALL_METHOD_ATTR` before an attr or Struct
method. If that code removes the method being called, its call cache is invalidated, stops marking the method
entry, and a GC frees it. The handlers then read the entry from that cache.

The fix: `vm_calling_keep_cme(calling)`, called just before each of those points, replaces `calling->cc` with
`vm_cc_new(cc->klass, cme, call, cc_type_super)` when the cache is markable. A super cache is not chained from the
class's cc table, so removal doesn't invalidate it, and imemo.c marks its entry. Handlers that kept `cc` in a local
re-read `calling->cc` after `CALLER_SETUP_ARG`. `VM_CALL_METHOD_ATTR` swaps only when `cc` is still `calling->cc`: the
attr writer path through `send` runs on a local copy of send's on-stack cache, which holds the attr index, and
`c83139a617` replaced that copy with send's cache, so the write hit a stale index and was lost
([sendattr.rb](sendattr.rb): master 1, `c83139a617` nil, `9a61b0d9e5` 1 in every mode and build). The replacement never reaches a call site: `vm_sendish` and the JIT
fallbacks write back only the cache the method search returned.

Unmarkable caches built on the C stack (`send`, `__send__`, `Method#call`, `method_missing`, `vm_call0`) are left
alone: their `cme_` field sits on the machine stack, and the conservative stack scan marks it. A probe build whose
`vm_cc_cme` calls `rb_bug` when it reads a slot that is no longer an `imemo_ment` showed this: it fires on master
for `mini.rb` 3 of 3, stays silent for every on-stack case on master and on the branch, and stays silent for all
147 cells below on the branch.

## Repros

All in this directory, run with `--disable-gems`. Each removes the called method from Ruby code during its
argument setup, then collects and refills the heap.

| Script | What it calls | Trigger |
| --- | --- | --- |
| [mini.rb](mini.rb) | C method (`Kernel#object_id` via `define_method`) | `to_hash` |
| [probe.rb](probe.rb) `KIND TRIGGER [sub]` | iseq (required, optional, keyword), tailcall, attr writer, symbol-proc bmethod | `warn` or `hash` |
| [cfunc2.rb](cfunc2.rb) `[sub]` | C method, class with or without a subclass | `to_hash` |
| [attr.rb](attr.rb) `KIND` | attr reader (also traced), Struct reader and writer | `to_hash` |
| [trace_attr.rb](trace_attr.rb) | attr and Struct methods with `c_call`/`c_return` hooks | `to_hash` |
| [regress.rb](regress.rb) | the first design's test body | `to_hash` |
| [rest_warn.rb](rest_warn.rb) `rest\|post\|kwrest\|blk` | methods that need the complex setup | `Warning.warn` |
| [hook_remove.rb](hook_remove.rb) `KIND c\|ruby` | attr and Struct readers and writers, via `public_send` or directly | `c_call` hook |
| [more.rb](more.rb) `CASE` | send, protected, super, alias, `*a, **kw`, `...`, bmethod, arity error, warning and `to_hash` together | `to_hash` |
| [onstack.rb](onstack.rb) `VIA TARGET` | C method, Struct writer, rest method via `send`, `__send__`, `Method#call` | `to_hash` |
| [newparts.rb](newparts.rb) `warn\|trace` | the two new parts of the test | `Warning.warn`, `c_call` hook |
| [sendattr.rb](sendattr.rb) | attr writer through `send` with an empty `c_call` hook | none (regression check) |

[matrix.sh](matrix.sh) runs the first seven, [extra.sh](extra.sh) the review's 21 cases and the on-stack probe,
each under the interpreter, YJIT and ZJIT (call threshold 1). `CRASH` is a segfault or `[BUG]`, `ASSERT@f` an
assertion failure in `f`, `exitN:E` an uncaught `E`.

## Results

Builds: release (`--enable-yjit --enable-zjit`, gcc 14.2, `-O3`) and `RUBY_DEBUG` (`-O0`) of master `941f90bf95`
and of the branch. Raw cells in [runs-super/](runs-super/).

* **The branch passes every cell** of both scripts in release (3 runs per cell on `c83139a617`, and the 90 extra
  cells again on `9a61b0d9e5`, [extra](runs-super/branch-release-extra-9a61b0d9e5.txt)) and debug builds (`9a61b0d9e5`),
  in all three modes: 57 matrix and 90 extra cells each ([branch-release](runs-super/branch-release.txt),
  [extra](runs-super/branch-release-extra.txt), [branch-debug](runs-super/branch-debug.txt),
  [extra](runs-super/branch-debug-extra.txt)). Under YJIT three `rest_warn.rb` cells never trigger, since YJIT
  emits no `strict_unused_block` warning ([YJIT leads](../../../docs/upstream/yjit-leads.md)).
* **Master's release build crashes or raises** in 17 of 57 matrix cells and crashes in 7 of 90 extra cells, among them
  `more.rb super` 3 of 3 in every mode; others return garbage, such as `1.49e+58` from a Struct reader
  ([master-release](runs-super/master-release.txt), [extra](runs-super/master-release-extra.txt)).
* **Master's debug build** (`cb3a5a3d12`, same code) aborts in `vm_cc_cme` on every matrix cell under the
  interpreter and ZJIT ([master-debug](runs/master-debug.txt)) and on 51 of 90 extra cells,
  18 each under the interpreter and ZJIT and 15 under YJIT ([extra](runs-super/master-cb3a5a3d12-debug-extra.txt)).
* **The new test** fails on every run on master's release build (segfaults and garbage-arity `ArgumentError`s, 8 of
  8 across both heads' versions) and on `c83139a617` ("<1> expected but was nil", the dropped write), and passes on
  `9a61b0d9e5` in release (0.19 s) and debug (1.96 s at `-O0`). Its two new parts each abort on master's debug build and on the first design's, and pass
  on the branch. It is a few times faster at `-O0` than the first design's 6–7 s.
* **Suites on the branch** (`9a61b0d9e5`): `make btest` 2165 of 2165. `make test-all TESTOPTS=-j3` (release): 44,089
  tests, 1 failure (44,123 tests and the same failure on `c83139a617`), `TestThread#test_handle_interrupt_masks_sigint`, which also fails 4 of 4 on unmodified master in this orb
  (`ruby/test_thread.rb` run alone).
* **BP2:** the fix cherry-picks cleanly onto the held backport (ruby_4_1 `74609cc7c0` + `e71f728ab0`). In a
  `RUBY_DEBUG` build of that combination, `../bp2/remove_during_call.rb` passes all 20 cells (leaf and subclass,
  warn and `to_hash`, five refill kinds) and `holder.rb` all four, where the backport alone aborted in
  `vm_cc_cme`. All 147 matrix and extra cells pass too: [runs-super/bp2-debug.txt](runs-super/bp2-debug.txt) and
  [extra](runs-super/bp2-debug-extra.txt).

## Ordinary calls do not get slower

Callgrind instructions per call against master `941f90bf95`, with master measured twice as the A/A (0.00% in
every cell but `iseq kw splat`, 0.11%), from `script/upstream-bench` on
[cme1_super_calls.rb](cme1_super_calls.rb): [ir-c83139a617/table.md](ir-c83139a617/table.md), raw Callgrind output in
lowrail-data (`data.tsv`). `9a61b0d9e5` differs from the measured `c83139a617` only inside the
`ruby_vm_c_events_enabled > 0` branch of `VM_CALL_METHOD_ATTR`, so these paths are unchanged by it.

| Call (interpreter) | master | branch |
| --- | ---: | ---: |
| iseq required / optional / keyword | 1,130 / 1,214 / 1,415 | same |
| iseq `*args` / `**hash` | 1,432 / 1,798 | 1,432 / 1,798 |
| C method / `*args` / `**hash` | 966 / 2,690 / 1,634 | 966 / 2,690 / 1,633 |
| attr reader / attr writer | 1,042 / 1,119 | same |
| Struct reader / writer | 999 / 1,067 | same |
| block bmethod / symbol-proc bmethod | 1,306 / 1,676 | 1,306 / 1,678 |
| `**obj` where `obj` defines `to_hash` | 2,822, 1 object | 2,987, 2 objects |

Plain, splat, `**` Hash, attr and Struct calls stay within 2 instructions of master in all three modes, JIT-flat
in every window. The cost is on the path that runs Ruby code anyway: a `**` argument that isn't a Hash allocates
the replacement cache, about 165 instructions and one object per call (+5.8% interpreter, +6.1% YJIT, +6.4% ZJIT
of a call that already calls `to_hash` and allocates a Hash). The ignored-block warning allocates only once per
call site, and attr or Struct calls allocate one cache per call while a `c_call`/`c_return` hook is enabled (not
measured). Instruction counts are not time.

## Not verified

ASAN or memcheck, arm64, MMTk, several Ractors, a clang-built Ruby, and wall time.

## The first design, dropped

Branch `keep-cme-across-arg-setup` (`2a42d169a4` and `5294ac893c` on `cb3a5a3d12`) read the entry once before
argument setup and passed it to every handler: 186 changed C lines, 162 of them in vm_insnhelper.c (84 added, 78
removed), not about 90 as this record first said. The Opus 5.6 review found two reads it missed, both of which
abort a `RUBY_DEBUG` build: `setup_parameters_complex` (vm_args.c:620) reads the entry from the cache after the
ignored-block warning ran, and `VM_CALL_METHOD_ATTR` in vm_eval.c evaluates `vm_cc_cme(cc)` again after the `c_call`
hook. Its "passes every repro" held only for the scripts listed then. Its test took 6–7 s at `-O0` against
`assert_separately`'s 10 s limit. The record also said `test_handle_interrupt_masks_sigint` "passes 6 of 6 alone";
those runs used a `-n` filter through `make` that selected no tests. The same review proposed the super-cache design,
a quarter of the size, which covers both missed reads without touching handler signatures. Its old results stay in
[runs/](runs/), [ir/](ir/) and [ir-5294ac893c/](ir-5294ac893c/).

YJIT also diverges from the interpreter and ZJIT in two ways CME1 does not touch: no `strict_unused_block`
warning, and attr and Struct writers called with `**obj` store `obj` without calling `to_hash`
([yjit_side.rb](yjit_side.rb)).
