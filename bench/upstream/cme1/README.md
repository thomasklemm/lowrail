# CME1: method entry read again after argument setup

Queue item [CME1](../pr-queue/items/CME1.md). Branch `keep-cme-across-arg-setup` on thomasklemm/ruby, built on
ruby/ruby master `cb3a5a3d12`: the fix `2a42d169a4` and `5294ac893c`, which inlines a helper into the attr reader
fast path. The two are squashed into one commit before anything opens.

## Repros

Each script removes the method being called from Ruby code that runs during the call's argument setup, then
collects and refills the heap. All run with `--disable-gems`.

| Script | What it calls | Trigger |
| --- | --- | --- |
| [mini.rb](mini.rb) | C method (`Kernel#object_id` via `define_method`) | `to_hash` for `**` |
| [probe.rb](probe.rb) `KIND TRIGGER [sub]` | iseq (required, optional, keyword), tailcall, attr writer, symbol-proc `define_method` | `warn` (`Warning.warn` under `strict_unused_block`) or `hash` (`to_hash`) |
| [cfunc2.rb](cfunc2.rb) `[sub]` | C method, class with or without a subclass | `to_hash` |
| [attr.rb](attr.rb) `KIND` | attr reader (also with a `c_call` TracePoint), Struct reader and writer | `to_hash` |
| [trace_attr.rb](trace_attr.rb) | attr writer and reader, Struct reader and writer, with `c_call`/`c_return` hooks | `to_hash` |
| [regress.rb](regress.rb) | the body of the new `test_method_removed_during_argument_setup` | `to_hash` |

[matrix.sh](matrix.sh) `RUBY [REPS]` runs all of them under the interpreter, YJIT and ZJIT (call threshold 1).

## Results

Builds: ruby/ruby master `cb3a5a3d12` and the branch, each as a release build (`--enable-yjit --enable-zjit`, gcc
14.2, default `-O3`) and a `RUBY_DEBUG` build (`cppflags=-DRUBY_DEBUG=1 optflags=-O0`), plus the 4.1.0 source build
from `script/install-ruby`. Raw cells per build in [runs/](runs/): `CRASH` is a segfault or `[BUG]`, `ASSERT@f` an
assertion failure in `f`, `exitN:E` an uncaught `E`.

* **The branch passes every repro** in release and debug builds under the interpreter, YJIT and ZJIT, with the
  result the method would return had it not been removed ([branch-release](runs/branch-release.txt), 3 runs per
  cell; [branch-debug](runs/branch-debug.txt), final head `5294ac893c`).
* **Master's debug build aborts in `vm_cc_cme()` on every repro** under the interpreter and ZJIT: in
  `vm_callee_setup_arg`, `vm_call_iseq_setup_2`, `vm_call_iseq_setup_tailcall`, `vm_call_cacheable`,
  `vm_call_cfunc_with_frame_`, `vm_call_bmethod_body`, `vm_call_attrset_direct`, `vm_call_ivar`,
  `vm_call_opt_struct_aref0`/`aset0` and `vm_call_method_each_type` (event hooks)
  ([master-debug](runs/master-debug.txt)). Under YJIT the cells it compiles itself pass or diverge (below).
* **Master's release build crashes** for C methods, the symbol-proc bmethod, the test body and (2 of 3) the Struct
  writer, in all three modes, and under YJIT also for the Struct reader and the TracePoint case. `mini.rb` and the
  test body also raise `ArgumentError` with a garbage arity read from the freed entry
  ([master-release](runs/master-release.txt)). iseq calls survive in release builds by luck of the stack layout.
* **Released 4.1.0 crashes the same way** for C methods, the symbol-proc bmethod and Struct writers
  ([ruby-4.1.0](runs/ruby-4.1.0.txt)).
* **The new test** `test_method_removed_during_argument_setup` fails 3 of 3 on master's release build (two
  segfaults, one error) and passes on the branch's release and debug builds.
* **Suites on the branch** (`2a42d169a4`): `make btest` passes 2165 of 2165. `make test-all TESTOPTS=-j3` on the
  release build: 44,117 tests, 1 failure, `TestThread#test_handle_interrupt_masks_sigint`, which passes 6 of 6 alone
  on both master and the branch (a timing flake under load). On the debug build, 18 call-related files
  (`test_method`, `test_keyword`, `test_call`, `test_struct`, `test_settracefunc`, `test_proc`, `test_super`,
  `test_refinement`, `test_module`, `test_warning`, `test_yjit`, `test_zjit_cli` and others): 1,805 tests, 0
  failures. On the final head the method cache, Struct and TracePoint files pass in both builds.

YJIT also diverges from the interpreter and ZJIT in two ways that CME1 does not touch: it emits no
`strict_unused_block` warning, and attr and Struct writers called with `**obj` store `obj` without calling
`to_hash` ([yjit_side.rb](yjit_side.rb), [YJIT leads](../../../docs/upstream/yjit-leads.md)).

## Ordinary calls do not get slower

Callgrind instructions per call through every changed handler, [cme1_calls.rb](cme1_calls.rb), from
`script/upstream-bench` with master measured twice as the A/A (0.00% in every cell but one at 0.11%). Raw
Callgrind output is in lowrail-data (`data.tsv`).

| Call | Interpreter, master | Interpreter, branch |
| --- | ---: | ---: |
| iseq, required / optional / keyword | 1,130 / 1,214 / 1,415 | same |
| C method, attr writer, Struct reader, block bmethod | 966 / 1,119 / 999 / 1,306 | same |
| attr reader | 1,042 | 1,042 |
| iseq `*args` / `**kw` | 1,432 / 1,798 | 1,435 / 1,801 |
| C method `*args` / `**kw` | 2,690 / 1,634 | 2,696 / 1,637 |
| symbol-proc bmethod | 1,676 | 1,677 |
| Struct writer | 1,067 | 1,069 |
| attr reader `*[]` / Struct writer `send(*args)` | 1,473 / 1,640 | 1,456 / 1,632 |

Final head `5294ac893c`, interpreter: [ir-5294ac893c/table.md](ir-5294ac893c/table.md). The fast paths are
unchanged. Splat and `**` calls, which run the changed handler on every call, take 1 to 6 more instructions
(at most 0.2%): the entry now stays in a callee-saved register across the argument setup, which is what keeps it
alive. The Struct writer fast path takes 2 more, from register allocation around the frozen check. YJIT and ZJIT
(run on `2a42d169a4`, JIT-flat in every window, [ir/table.md](ir/table.md)): every fast path unchanged, splat and `**`
shapes up to 6 more, the Struct writer through `send` 8 fewer. `2a42d169a4` had the attr reader at 1,048 in the
interpreter because `vm_call_ivar` called the new helper out of line; `5294ac893c` inlines it. Instruction counts
are not time; no wall-time run, since the largest change is 6 instructions on a path that allocates.
