# BT1: nobu's question on NUL file paths (2026-11-30)

nobu on ruby/ruby#20261 (comment 7281542702) quoted "a backtrace whose file path contains a NUL byte can no longer
be built" and asked "Why should a such path be accepted?". Everything below comes from runs in this directory.

Rubies (`rubies.txt`, built with `build.sh`, `-O2`): 4.0.10 tarball (a704b7cd95), master 32f2ed2187 (2026-11-30),
PR base 274cfe719a, PR head 5fc1871eec, and `pmfix` = master 32f2ed2187 + `prism-eval-reject-prototype.patch`.
Each was run with `--parser=prism` and `--parser=parse.y`.

* `probe.rb` → `probe-NAME-PARSER.txt`: 72 cases, each with its output or the error and the raising Ruby frame.
* `probe-extra.rb` → `probe-extra.txt`: nested temporary names, substring file names, `Location#path`.
* `gdb-sites.sh` → `gdb-NAME-PARSER.txt`: the C stack at the first `rb_raise("... contains null ...")` per case.
* `binlabel.rb` → `gdb-binlabel.txt`: C stack for a binary-patched NUL method name.
* `tests-*.log`: test_eval, test_backtrace, test_iseq, test_exception, test_method, test_syntax and test_ast on master and pmfix.

Base and master give byte-identical probe output under both parsers.

## 1. File name: routes × versions × parsers

T = truncated at the NUL (`a:1:in ...`). F = full path (`a\u0000b.rb:1:in ...`). raise = ArgumentError "string contains
null byte". "fmt raise" = raised later by the API that formats the location (Kernel#caller, Exception#backtrace,
Exception#full_message, Thread#backtrace, Location#to_s, Location#inspect). Stack: `str_to_cstr` ←
`rb_string_value_cstr` ← `ruby__sfvextra` (sprintf.c:1183) ← `location_format` (vm_backtrace.c:706) ← `location_to_str`.

| Route | 4.0.10 Prism | 4.0.10 parse.y | master and base Prism | master and base parse.y | head Prism | head parse.y |
|---|---|---|---|---|---|---|
| `eval(src, nil, "a\0b.rb")` + caller, e.backtrace, full_message, Location#to_s/inspect, Thread#backtrace, each_caller_location, procs and methods defined there | T | raise in eval (`yycompile`, parse.y:7513) | fmt raise | raise in eval (`yycompile`) | F | raise in eval |
| instance_eval, class_eval, module_eval, Binding#eval, TOPLEVEL_BINDING.eval, ERB#result with `filename=` or `location=`, file via `to_str` | T | raise in that method (`yycompile`) | fmt raise | raise in that method | F | raise in that method |
| `__FILE__` in such an eval | `"a"` | raise in eval | `"a\u0000b.rb"` | raise in eval | `"a\u0000b.rb"` | raise in eval |
| `Location#path` | full | raise in eval | full | raise in eval | full | raise in eval |
| Uncaught exception, printed by the VM | `a:1:in '<main>': boom` + from lines | eval's ArgumentError | `-e: boom (RuntimeError)`, backtrace lost | eval's ArgumentError | `a\u0000b.rb:1:in '<main>': boom` + from lines | eval's ArgumentError |
| `warn("w", uplevel: 0)` in such an eval | prints `a:1: warning: w` (C string) | raise in eval | prints `a:1: warning: w` | raise in eval | prints `a:1: warning: w` | raise in eval |
| ISeq.compile, compile_prism, compile_parsey, ISeq.new | raise (iseq.c `StringValueCStr(file)`) | raise | raise | raise | raise | raise |
| ISeq.compile_file, compile_file_prism | "path name contains null byte" | same | same | same | same | same |
| ISeq.load_from_binary of a binary edited to hold a NUL path (no verifier) | T | T | fmt raise | fmt raise | F | F |
| load, load(path, true) | raise in `rb_find_file` | same | same | same | same | same |
| require, require_relative, autoload, NUL `$LOAD_PATH` entry | "path name contains null byte" (`rb_get_path_check`) | same | same | same | same | same |
| ISeq.compile 3rd argument (absolute path) with NUL | accepted; location_format does not use it | same | same | same | same | same |
| Prism.parse(filepath:) | accepted; builds no iseq | n/a | same | n/a | same | n/a |

`pmfix` (Prism eval with the same `StringValueCStr` as parse.y): every eval-family row raises in eval at
`pm_eval_make_iseq`, and `probe-pmfix-prism.txt` equals `probe-master-parse.y.txt` except for the version line and
the parsers' different SyntaxError wording.

Ways in under parse.y: none through a verified public API. The only other route is a hand-edited `load_from_binary`
binary, which works under both parsers; its documentation says the loader has no verifier.

## 2. Method name or label

No method name with a NUL reaches a label, under any build or parser (`probe-*`, `label/*` rows):

* `alias_method`, `define_method`, `define_singleton_method`, `send` of a NUL Symbol, `method_missing`: the label is
  the `def`'s own name (`'m'`, `'plain'`, `'NamedK#m'`) or `block in ...`, never the alias or Symbol.
* Aliases of C methods and `define_method(name, UnboundMethod)` print the original C name (`'Array#fetch'`; 4.0.10
  prints `'fetch'`).
* `Module#set_temporary_name("fake\0name")` is accepted and `Module#name` returns it, but labels only use permanent
  names (`rb_gen_method_name`). Classes nested under it stay temporary, and making the module permanent replaces the name.
* `def a\0b` in source is a SyntaxError under both parsers: NUL ends the source.
* Only a hand-edited `load_from_binary` binary gives a NUL method name. Then `Location#label`, `caller` and
  `Exception#backtrace` raise on every build, 4.0.10 and the PR head included, from `rb_gen_method_name`'s
  `"%"PRIsVALUE"#%"PRIsVALUE` (vm_backtrace.c:218/224, `gdb-binlabel.txt`). The PR doesn't touch that code.

So the method-name part gives the PR no reason beyond the file-name case.

## 3. 4.0, master, head

* 4.0.10: `location_format` used `%s` with `RSTRING_PTR`, so the line stops at the NUL (`a:1:in ...`). Under Prism,
  `__FILE__` was `"a"` too: `pm_parse_string` passed the path as a C string. e2834b2f68 (Kevin Newton, 2026-11-24,
  "[PRISM] Use APIs that require an explicit length") passes the length, so `__FILE__` is now the full path.
  `Location#path` was always the full path.
* master and base: the error comes from the API that formats the location (stack above). Uncaught, the VM prints
  only `-e: boom (RuntimeError)`.
* head: the full path in every formatting API, and the uncaught output shows it.

## 4. Is the parse.y/Prism difference known?

* No issue or PR in ruby/ruby, ruby/prism or bugs.ruby-lang.org covers NUL in eval file names (searched null byte, null
  char, NUL, "contains null", eval/filename/path variants; the Redmine title hits #13131, #7463 and #491 are about other
  APIs). No test asserts that `eval` rejects a NUL file name.
* nobu added the parse.y check in 6916130566 (2018-03-19, "parse.y: NUL-terminate ruby_sourcefile"):
  `RSTRING_PTR(fname)` became `StringValueCStr(fname)` because "in some cases (warning, error, dtrace,...),
  ruby_sourcefile is expected to be NUL-terminated, so ensure it." yui-knk's 528c4501f4 (2024-04) kept it as an
  explicit `cstr_null_check` with the same message; mame's revert a15e4d405b (2024-05-31) restored `StringValueCStr`.
  Kevin Newton's 610636fd6b (2024-01-31, "[PRISM] Mirror iseq APIs") copied `StringValueCStr(file)` into
  `pm_iseq_compile_with_option`, but `pm_eval_make_iseq` never got it.
* nobu's stance in the code: f16f0441d6 (2017, reject NUL in `$0`, Bug #13829), the 2017–2018 "check NUL bytes" series
  (dir.c, unixsocket.c, signal.c, io.c, process.c, ext), ded98a40dc (2026-05, Pathname checks "path encoding and NUL
  terminators"), and #16030 (2026-02, File.basename suffix: "must not contain null byte, as well as the path argument").
  Kevin Newton's 5a353de2f6 (2026-11-23) rejects NUL in Prism's `command_line` option.

## 5. What b9ad19da12 / #17882 intended

#17882 "Fix for String without terminators" (nobu, merged 2026-07-15, empty body, 13 commits) replaces code that read
`RSTRING_PTR` as a C string with reads bounded by the length, so strings without a terminator (shared middle substrings,
fcd210086c and #17660) are read within bounds. b9ad19da12 has no message body and swaps `%s` + `RSTRING_PTR` for
`PRIsVALUE`. The sibling c67dc0dce7 states the aim: "so the full path is retained without relying on a NUL terminator".
The NUL ArgumentError comes from `ruby__sfvextra`'s `StringValueCStr`, which predates #17882, and nothing in #17882
names it as a goal. The fix appends with `rb_str_cat(RSTRING_PTR, RSTRING_LEN)`, so it never relies on a terminator.
It meets that intent with or without the NUL test (substring file names format the same, `probe-extra.txt`).

## 6. Recommendation

The proposal holds, with one correction: "which is the only way it gets that far" is not exact, because a hand-edited
`load_from_binary` binary gets there under both parsers.

* Test: remove `test_backtrace_with_nul_in_path` and the `parser_support` require. It asserts that the path nobu says
  shouldn't be accepted is printed, and with Prism eval fixed (pmfix) its `eval` would raise instead.
* Body: replace the first two paragraphs and the example with the text below; the Callgrind line, table and JIT
  sentence stay. "The output is unchanged for other paths and names" becomes "It builds the same strings as before":
  for a NUL path, master builds nothing, so the old wording no longer fits once that case leaves the body.
* Commit message: drop the NUL clause (text below).
* Reply after the amended head is pushed (text below).
* Separate fix: warranted, in ruby/ruby `vm_eval.c` `pm_eval_make_iseq`, not ruby/prism. Prism receives a pointer and
  a length and handles it correctly; the Ruby-side eval wrapper skips the check that parse.y and both ISeq.compile
  variants make. With the prototype, the probe matches parse.y and the seven related test files give 3,360 tests,
  0 failures and 13 skips, the same as master. A PR would add a test that eval rejects a NUL file name under both
  parsers, which no test checks today. Needs Thomas (DECISIONS, ruby/ruby PRs).

Body, first paragraphs:

> Since `location_format` switched to `"%"PRIsVALUE`, every backtrace line goes through `ruby__sfvextra`, which
> converts, encoding-checks and `StringValueCStr`s the file and method name. That made `Kernel#caller` and
> `Exception#backtrace` slower than in 4.0.
>
> This appends both strings by their length instead, choosing the encoding the same way `ruby__sfvextra` does, so it
> still doesn't depend on NUL termination. It builds the same strings as before.

Commit message:

```
Append backtrace location strings by length

Formatting a backtrace location through "%"PRIsVALUE runs each file
and method name through rb_obj_as_string, an encoding check and
StringValueCStr in ruby__sfvextra. That made Exception#backtrace and
Kernel#caller slower than in 4.0.

Append both strings by their length instead, choosing the encoding
the same way ruby__sfvextra does.
```

Reply:

> It shouldn't. parse.y already rejects it in `eval`; `eval` with Prism doesn't, which is how such a path got this
> far. The NUL part is out of this PR now (test, description and commit message), so it's only about speed. Making
> Prism's `eval` reject such a file name like parse.y does would be a separate fix.

The code still prints such a path instead of raising, because it no longer calls `StringValueCStr`. The reply leaves
this out because eval is the place to reject the path. Add it only if nobu asks.
