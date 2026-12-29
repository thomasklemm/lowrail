# CME1: method entry read again after argument setup

Queue item [CME1](../pr-queue/items/CME1.md). Branch `keep-cme-across-arg-setup` on thomasklemm/ruby, head
`2a42d169a4`, built on ruby/ruby master `cb3a5a3d12`.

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
