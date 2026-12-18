---
id: PEV1
repo: ruby/ruby
kind: fix
area: "vm_eval.c, pm_eval_make_iseq (eval, instance_eval, class_eval, module_eval and Binding#eval with Prism)"
reviewer: "nobu (asked on ruby/ruby#20261; added the parse.y check in 6916130566)"
branch: thomasklemm/prism-eval-nul-file-name
head: "7179df39804e8618ea803b452de038c366417874"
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
cap_exception: {by: Thomas, date: 2026-11-30, reason: "Asked 'Bei ruby/ruby sind aber alle 10 Plätze belegt. Es wäre also eine Ausnahme, und die kannst nur du geben.', Thomas answered 'Prism-eval-Fix als Ausnahme öffnen': PEV1 opens as an 11th open ruby/ruby PR, besides the pace-cap exception."}
state: merged
pr: 20302
note: "2026-11-30 16:13 UTC: opened ready with script/pr-queue open (cap_exception), body read back byte-identical (ffc0711a); linked from the reply to nobu on BT1. 2026-11-30: reviewed at 7179df3980 (thermos-sol and Astra approve; btest 2149 and test-all under both parsers, only the orb's TestThread SIGINT failure). script/pr-queue open refused: ruby/ruby 10/10 open (DECISIONS, Submission queue: at most 10 of ours open). Thomas then allowed PEV1 past the open cap too (cap_exception); script/pr-queue open reads it. 2026-11-30: Thomas named this item for ruby/ruby on 2026-11-30 and allowed it as an exception to the ruby/ruby pace cap, after nobu asked on ruby/ruby#20261 why a NUL file path should be accepted (BT1). Found in the nul-question research: parse.y rejects in yycompile (StringValueCStr since nobu's 6916130566, 2018), Prism's ISeq.compile copies it (610636fd6b), pm_eval_make_iseq never got it. Fix: StringValueCStr on the fstring'd file name in pm_eval_make_iseq, the same call and message as parse.y. Test test_file_name_with_nul (eval and Binding#eval) fails on master under Prism (nothing raised) and passes on the head under both parsers. NUL probe: the head under Prism equals master under parse.y apart from the version line and the parsers' own SyntaxError text."
ownership: {date: 2026-11-30, checked: ["ruby/ruby#20261 and what references it", "open ruby/ruby PRs naming pm_eval_make_iseq or eval_make_iseq, or matching eval file name, eval filename prism, null byte eval (by hand: script/ownership does not match C functions)", "open ruby/prism PRs on eval with file, path or nul"], hits: ["tracker: ruby/ruby#20261 (open): Append backtrace location strings by length"]}
passes:
  - reviewer: astra
    orb: T-01a22d13-d5bd-7682-93b4-e6955125ef27
    head: "b15cec1cd3b119ba0e734d1d588fb637d2d2cb7a"
    date: 2026-11-30
    verdict: changes
    open: >-
      Title/body approve (outgoing body SHA-256 ffc0711ab72c7a22...), commit message approve. Must-fix: under Prism the
      head reports 'string contains null byte' for eval("1".encode("UTF-16LE"), nil, "a\0b.rb") where parse.y and the
      parent report 'invalid source encoding' (eval with/without binding, Binding#eval, instance/class/module_eval);
      check the source encoding first and add a combined-invalid-input regression. Fixed in 6ae7310e83.
      Review: evidence/prism-eval-nul/astra-review.md (Lowrail d2991d64).
  - reviewer: astra
    orb: T-01a22d13-d5bd-7682-93b4-e6955125ef27
    head: "6ae7310e8368c6e565688311b50221451be9f684"
    date: 2026-11-30
    verdict: changes
    open: >-
      Delta confirm (Lowrail 65abfe32): the first three findings are fixed; commit message and unchanged body
      ffc0711a approve. Must-fix: the unconditional early source check preempts the default-path error, e.g.
      eval('eval("1".encode("UTF-16LE"))', nil, 'safe.rb'.encode('UTF-16LE')) raises 'string contains null byte'
      on the parent and on parse.y but 'invalid source encoding' under Prism; move the check into the
      supplied-file-name branch just before StringValueCStr. Fixed in 7179df3980.
  - reviewer: thermos-sol
    orb: T-01a22d13-4dbb-759e-9481-a44b9d2557ab
    head: "6ae7310e8368c6e565688311b50221451be9f684"
    date: 2026-11-30
    verdict: changes
    open: >-
      Exactness finding (review record in progress): the source check ahead of rb_fstring left a String-subclass or
      singleton file name unfrozen under Prism (parent and parse.y freeze it), e.g.
      f=Class.new(String).new("ok.rb"); eval("1".encode("UTF-16LE"), nil, f) then f.frozen?. Fix: rb_fstring first,
      then the source check, then StringValueCStr. BT1 body bf12fdde and reply 50ec04e6 otherwise check out.
      Fixed in 7179df3980.
  - reviewer: astra
    orb: T-01a22d13-d5bd-7682-93b4-e6955125ef27
    head: "7179df39804e8618ea803b452de038c366417874"
    date: 2026-11-30
    verdict: approve
    open: >-
      None (Lowrail 8d7b73dc). Head, commit message (byte-identical to 6ae7310e83) and body ffc0711a approve. Rebuilt:
      test_eval+test_backtrace 72 tests/4,409 assertions under both parsers; the 987-line matrix is byte-identical
      for head Prism, head parse.y and parent parse.y, with the 245 differences from parent Prism only on the seven NUL
      file names; the 3,505-record adversarial matrix (threads, GC.stress, coercions, fibers) and the 30-case
      default-path sweep match; the String-subclass repro freezes on all four configurations. The nested default-path
      case is not a must-fix upstream: the retained differential covers it without pinning the incidental diagnostic.
  - reviewer: thermos-sol
    orb: T-01a22d13-4dbb-759e-9481-a44b9d2557ab
    head: "7179df39804e8618ea803b452de038c366417874"
    date: 2026-11-30
    verdict: approve
    open: >-
      No must-fix (Lowrail 65b9a6f5, thermos-sol-review.md, thermos-sol-raw.tar.gz). Both Thermos rubrics,
      exactness checklist and old/new probes: the freezing regression on 6ae7310e83 is fixed, source-error
      precedence and omitted-path ordering match parent/parse.y; 2,273-record eval probe, 456-record edge probe and
      the 987-line matrix pass. Targeted suites 3,361 tests per parser, no failures; btest 2149 under each parser;
      the added test fails on parent Prism and passes on the head under both parsers. Body ffc0711a and commit
      message (SHA-256 42f9ac96) approve.
---

# Reject a NUL byte in the file name of eval with Prism

With parse.y, `eval`, `instance_eval`, `class_eval` and `Binding#eval` raise `ArgumentError` when the file name contains a NUL byte, as `RubyVM::InstructionSequence.compile` does with either parser. With Prism the code compiles, and the NUL causes trouble later: `caller` and `Exception#backtrace` raise the same error for that code, and warnings cut the file name at the NUL.

```ruby
p eval("1", nil, "a\0b.rb")
# parse.y: string contains null byte (ArgumentError)
# Prism:   1
```

This adds the same check to `pm_eval_make_iseq`, so `eval` rejects such a file name with either parser.
