---
id: PEV1
repo: ruby/ruby
kind: fix
area: "vm_eval.c, pm_eval_make_iseq (eval, instance_eval, class_eval, module_eval and Binding#eval with Prism)"
reviewer: "nobu (asked on ruby/ruby#20261; added the parse.y check in 6916130566)"
branch: thomasklemm/prism-eval-nul-file-name
head: "b15cec1cd3b119ba0e734d1d588fb637d2d2cb7a"
base: master
built_on: "8759a4d5ceb619b5c6af66ec8593d02c653fab84"
tracker: [ruby/ruby#20261]
depends_on: []
stacked_on:
alternative_of:
impact: "eval-family calls with Prism, the default parser, accept a file name containing NUL, which parse.y and ISeq.compile (both parsers) reject with ArgumentError 'string contains null byte'; the code then breaks later (caller and Exception#backtrace raise on master, warnings cut the name at the NUL). The fix makes Prism eval reject it the same way."
evidence:
  - bench/upstream/ruby-differential/evidence/backtrace-format/nul-question
  - bench/upstream/ruby-differential/evidence/prism-eval-nul
rank: 1
risky: true
state: in-review
pr:
note: "2026-11-30: Thomas named this item for ruby/ruby on 2026-11-30 and allowed it as an exception to the ruby/ruby pace cap, after nobu asked on ruby/ruby#20261 why a NUL file path should be accepted (BT1). Found in the nul-question research: parse.y rejects in yycompile (StringValueCStr since nobu's 6916130566, 2018), Prism's ISeq.compile copies it (610636fd6b), pm_eval_make_iseq never got it. Fix: StringValueCStr on the fstring'd file name in pm_eval_make_iseq, the same call and message as parse.y. Test test_file_name_with_nul (eval and Binding#eval) fails on master under Prism (nothing raised) and passes on the head under both parsers. NUL probe: the head under Prism equals master under parse.y apart from the version line and the parsers' own SyntaxError text."
ownership: {date: 2026-11-30, checked: ["ruby/ruby#20261 and what references it", "open ruby/ruby PRs naming pm_eval_make_iseq or eval_make_iseq, or matching eval file name, eval filename prism, null byte eval (by hand: script/ownership does not match C functions)", "open ruby/prism PRs on eval with file, path or nul"], hits: ["tracker: ruby/ruby#20261 (open): Append backtrace location strings by length"]}
passes: []
---

# Reject a NUL byte in the file name of eval with Prism

With parse.y, `eval`, `instance_eval`, `class_eval` and `Binding#eval` raise `ArgumentError` when the file name contains a NUL byte, as `RubyVM::InstructionSequence.compile` does with either parser. With Prism the code compiles, and the NUL causes trouble later: `caller` and `Exception#backtrace` raise the same error for that code, and warnings cut the file name at the NUL.

```ruby
p eval("1", nil, "a\0b.rb")
# parse.y: string contains null byte (ArgumentError)
# Prism:   1
```

This adds the same check to `pm_eval_make_iseq`, so `eval` rejects such a file name with either parser.
