# Astra exact-head review, 2026-11-30

Reviewer: `astra`. Independent source builds and adversarial runs in
[this thread](https://ampcode.com/threads/T-01a22d13-d5bd-7682-93b4-e6955125ef27), starting from Lowrail
`f89348361e3861140f5247e948909d84d68d3105`. Read AGENTS.md and DECISIONS, including Pull requests,
PR descriptions, Review gates, Exactness checklist and Claims are checked. No delegation, GitHub post,
Ruby-fork push or queue-item edit. Raw scripts, outputs and build/test logs are in `astra-review-raw.tar.gz`.

## Verdicts

| Artifact | Exact identity reviewed | Verdict |
| --- | --- | --- |
| PEV1 head | `b15cec1cd3b119ba0e734d1d588fb637d2d2cb7a` | **changes**: source-encoding error precedence |
| PEV1 title/body | `PrQueue.parse(...).body` SHA-256 `ffc0711ab72c7a2207b25fa79d054a1e76f9285cb0433f06b7db9cc1d41b68c5`; title “Reject a NUL byte in the file name of eval with Prism” | **approve** as text; not permission to open the blocked head |
| PEV1 commit message | commit `b15cec1cd3b119ba0e734d1d588fb637d2d2cb7a` | **approve** |
| BT1 head | `54c940128e690373aebacf56a6db9f02a4e03aba` | **approve**; the known NUL behavior difference remains, not a new regression in this amendment |
| BT1 proposed body | SHA-256 `a61474f7f8dd460af9e93d735f224ec2a0c75f8d9c22bb167af25dc159ba1a91` | **changes**: unqualified equivalence sentence |
| BT1 commit message | commit `54c940128e690373aebacf56a6db9f02a4e03aba` | **approve** |
| Reply to nobu | SHA-256 `fe5cf968a798a6d34709febe64479d460ec70478e3a33769cb70da5f6e1479de` | **changes**: “only about speed” overstates the split |

The PEV1 title-and-body block below the front matter, with its original final newline, separately hashes to
`1a21bba905b00d6376aef611736e464c403cafb9cb93a09d203c5b927ec18d57`.
The body hash above is the actual queue parser's result, without title or trailing newline.

## Must-fix 1: PEV1 changes which error wins

Minimal input, run with the encoding extension load path available:

```ruby
eval("1".encode("UTF-16LE"), nil, "a\0b.rb")
```

| Executable/parser | Result |
| --- | --- |
| parent `8759a4d5ceb619b5c6af66ec8593d02c653fab84`, Prism | `ArgumentError: invalid source encoding` |
| parent, parse.y | `ArgumentError: invalid source encoding` |
| PEV1, Prism | `ArgumentError: string contains null byte` |
| PEV1, parse.y | `ArgumentError: invalid source encoding` |

`source-encoding-order.txt` demonstrates the same discrepancy for eval with a binding, Binding#eval,
instance_eval, class_eval and module_eval. `edge_probe.rb` also retains the individual repro.
This is not the pre-existing difference in SyntaxError wording: both parsers agreed before the change.

Cause: the new `StringValueCStr(fname)` in `pm_eval_make_iseq` executes before `pm_parse_string` checks
`rb_enc_asciicompat(rb_enc_get(source))`. parse.y rejects this source encoding before its filename check.
The new filename check therefore wins over an existing source error only under Prism.

Smallest fix: preserve source-encoding validation before the added filename validation, either checking
source encoding first or deferring the filename check until after that validation. Add one regression
asserting `invalid source encoding` for UTF-16LE source plus a NUL filename under both parsers. No change
to the intended rejection of a NUL filename with valid source is requested. Re-review the new exact head.

## Must-fixes 2 and 3: BT1 still changes the NUL error path

On the exact BT1 base and amended head, with Prism:

```ruby
eval("caller(0, 1)", nil, "a\0b.rb")
```

Base `274cfe719ad275bcd66bd8c7201ff871e217c9a2` raises `ArgumentError: string contains null byte`;
BT1 returns a String containing the whole `a\0b.rb` path. Explicitly rescuing an exception from that
eval and requesting `Exception#backtrace` has the same error-to-result change. These runs are in
`edge-bt-base-prism.txt` and `edge-bt-prism.txt`.

The implementation still removes the formatter's `StringValueCStr` check. Removing its test and prose
does not remove that behavior. PEV1 is a separate unmerged fix and is not part of this exact BT1 head.

* **Body:** “It builds the same strings as before.” is supportable only for cases where the old formatter
  successfully built a string. It is not an unqualified equivalence statement for all accepted eval inputs.
  Smallest fix: say “The strings are unchanged where formatting already succeeds.” This avoids reintroducing
  the NUL example while accurately bounding the claim. The new body must be rehashed and checked.
* **Reply:** the parenthetical “test, description and commit message” accurately names the removed material,
  but “so it's only about speed” suggests the behavior change is gone too. Smallest fix: remove that clause,
  and call the removed material the “NUL test and discussion” rather than the “NUL part”. For example:
  “The NUL test and discussion are out of this PR now.” Keep the separate-fix sentence and substitute the
  real PEV1 PR number only after it exists. This pass does not approve an uncreated PR reference.

No further C change is requested for BT1: the behavior difference is already known, belongs to invalid
filename handling, and the separate eval rejection is the chosen policy. The text must not imply that this
amendment eliminated it. All successfully returned old strings in the differential remained identical.

## Builds, regression test and suites

Built the exact PEV1 head, its parent, the exact BT1 head and its parent from the fork's Git objects.
The source checkout had no tracked modifications. Baseline and head use one toolchain/configuration;
only the Git revision changes between incremental `make -j2` builds. GCC, platform, configuration and
binary hashes are retained in `provenance.txt` and the configure/build logs. Ruby 4.0.9 is the baseruby.

```sh
git clone --depth 1 --branch thomasklemm/prism-eval-nul-file-name https://github.com/thomasklemm/ruby.git ruby
git -C ruby fetch --depth=2 origin b15cec1cd3b119ba0e734d1d588fb637d2d2cb7a 54c940128e690373aebacf56a6db9f02a4e03aba
git -C ruby fetch --depth=1 origin thomasklemm/backtrace-format-length
# In ruby:
./autogen.sh
./configure --disable-install-doc --disable-yjit --disable-zjit \
  --with-baseruby=/home/user/.local/share/mise/installs/ruby/4.0.9/bin/ruby
make -j2
# run_review.sh records subsequent checkouts/builds, probes and suites.
make test-all RUN_OPTS='--parser=prism' TESTS='ruby/test_eval.rb ruby/test_backtrace.rb'
make test-all RUN_OPTS='--parser=parse.y' TESTS='ruby/test_eval.rb ruby/test_backtrace.rb'
```

PEV1: both suite invocations pass, **72 tests / 4,407 assertions**, zero failures/errors/skips.
BT1: `test_backtrace.rb` alone passes under both parsers, **32 tests / 3,863 assertions**, zero failures/errors/skips.

Copied PEV1's exact `test_eval.rb` outside the checkout and ran its new test against saved parent/head binaries:

```sh
../ruby-master --disable-gems -I. -Ilib -I.ext/common -I.ext/x86_64-linux -Itest/lib \
  --parser=prism test/runner.rb /home/user/workspace/repo/.amp/in/orb-backup/test_eval_pev.rb \
  -n test_file_name_with_nul
```

Repeat with `ruby-pev` and each parser. Parent/Prism fails as required: **1 test, 1 failure**, ArgumentError
expected but nothing raised. Parent/parse.y and both head parsers pass: **1 test, 6 assertions** each.
The earlier `make test-all TESTS=ABSOLUTE_PATH TESTOPTS=...` attempts selected zero tests; they are retained
in the logs but explicitly do not count as validation. The direct runner results supersede them.
The added test is behavior-only; no new code comments need removal.

## Adversarial coverage and exactness

`eval_probe.rb` runs **3,505 records per build/parser**: seven eval call forms; ordinary, frozen,
String-subclass, singleton-method, public/private/GC-triggering/yielding/wrong-result/raising `to_str`, and
method_missing filename objects; empty, Unicode, invalid byte, substring, 1 MiB and NUL-at-both-ends
filenames; eleven encoding names, including wide encodings; source and line errors; omitted filename;
nested evals; four threads; and `GC.stress = true` around every eval route. Output includes bytes,
encoding, validity and frozen state; long outputs use length plus SHA-256. Conversion events and fiber
yields are recorded. `edge_probe.rb` adds extend/prepend, mutation of the filename in source/line coercion,
nested eval inside coercion, invalid bindings, non-ASCII-compatible source, warnings and edited ISeq input.

* parse.y parent/head: all 3,505 records identical.
* Prism parent/head: 1,094 records differ, all involving NUL filenames, including the mixed thread/stress
  records. No change was observed for a filename without NUL.
* PEV1 Prism/parse.y: the main matrix has only 14 existing diagnostic differences: seven syntax-error
  messages and seven unknown-source-encoding magic-comment messages. The separate non-ASCII-compatible
  source probe finds the new precedence mismatch above; the broad matrix alone would miss it.
* Wide filenames use the same `StringValueCStr` behavior and error text as parse.y: embedded zero bytes
  are not automatically a NUL character in UTF-16/32. Tests compare results rather than assuming every
  zero byte must reject.
* Edited-ISeq binding plus omitted filename evaluates on both parsers; nested eval from such an ISeq
  raises on both. This unverified binary-loader route is not evidence of a new PEV1 regression.

`bt_probe.rb` defines real methods in each tested filename, rather than accidentally formatting the harness's
own frame. Its **504 records per build/parser** cover twelve filename encodings, four actual method-name
encodings, invalid byte sequences, substring and 1 MiB paths with non-ASCII early/late, caller, location
path/label/to_s/inspect, exception backtraces, Thread#backtrace, String subclasses, conversion, four threads
and GC.stress. Base/head differences: **51 Prism records, 16 parse.y records**, all in NUL-byte filename
cases changing a formatter error into a result. The parse.y cases are malformed wide-encoding paths whose
zero bytes pass its character check but fail the old formatter after conversion. No other public-output
change or crash was observed. Output strings' bytes, encoding, validity, ascii-only and frozen state match
for every previously successful record.

Checklist: both changes keep existing coercion at the API boundary, do not dispatch new Ruby methods on
String subclasses, do not adopt caller-owned strings as accumulators, and keep frozen inputs working.
PEV1 checks the existing interned filename before parser resource allocation; it adds no persistent state.
BT1 appends to a fresh output string, retains the prior encoding-compatibility/conversion branches, and
guards the converted temporary with `RB_GC_GUARD`. No new load-order/configuration boundary is introduced.
There is no Ruby callback inside the formatter to suspend/reload; fibers and coercion mutation are exercised
at its actual public entry boundary. Flog/RuboCop Metrics do not apply to these C functions.

## Exact amendment and sentence-by-sentence claim audit

`audit.py` asserts the entire old/new BT1 tree diff names only `test/ruby/test_backtrace.rb`, and that its
contents are precisely the parser_support require and six-line test deletion. It also asserts:

* `vm_backtrace.c` has identical blob `4de49ef81254e86b71504c5b8b68d7ab9f29bb52` on old and amended heads.
* `benchmark/vm_backtrace_to_s.yml` has identical blob `1c284efa00933a848d09d23dd52643f76387e230`.
* The proposed body is byte-identical to `body-posted.md` from “This makes backtraces faster again.” onward.
* The amended message ends its first paragraph at “slower than in 4.0.” and drops the NUL clause, with
  the final encoding paragraph unchanged. No trailers or unnecessary comments were added.

PEV1 body: the listed eval forms reject under parse.y, and ISeq.compile rejects under both parsers;
the parent Prism build accepts the body example and prints 1. Running caller/backtrace explicitly on that
input raises; warning stderr contains `a:1: warning: warning probe`, demonstrating truncation. The head
rejects the example. The implementation adds the same check in the named function. All factual sentences
and the example are supported; the error-precedence edge is the head blocker, not a false body example.
The commit's C-string explanation is confirmed by `parse.y`'s `ruby_sourcefile = StringValueCStr(fname)`.

BT1 body/message: inspected `ruby__sfvextra` in `sprintf.c` and both formatter versions. The conversion,
encoding check, old `StringValueCStr`, and new explicit-length append are as described. The encoding
branches match; no dependence on an input NUL terminator is reintroduced. The equivalence sentence has
the limitation above. The regression/speed statements are supported by the retained measurements audited
below. No factual problem was found in the shortened commit message.

Reply: “It shouldn't” states the agreed policy; parse.y/Prism behavior is independently reproduced.
The exact amended diff and text demonstrate the named removals. The “only about speed” qualification is
the text blocker. `#NNNNN` remains an explicit publication-time placeholder, not an existing PR checked here.

Neither body nor the reply cites an external application, gem or project. The external-project currency,
reach and citation-order check therefore has nothing to verify; no popularity facts were invented.

## Performance evidence audit, not a new timing run

This 2-vCPU orb did not rerun or invent the xxlarge timing cohort. The behavioral runs above are new;
the unchanged performance claims were checked by executing `audit.py` and `audit_ci.rb` against committed
raw data, not by accepting a previous review's verdict.

* The twelve `callgrind-body-line.txt` entries round to 1.09M/0.85M and 1.10M/0.86M. Maximum paired drift
  is 0.024158%, below 0.03%. These are instruction counts, not time. These summaries are not newly collected
  profiles; the existing `backtrace-format/astra/raw.tar.gz` retains independent raw profiles.
* Parsed all ten `hb2` driver outputs: ratios 1.180680813–1.226719913. Parsed both ten-run A/A sets:
  combined range 1.000022591–1.055674217. These support 1.18x–1.23x and 1.00x–1.06x. The representative
  table is `hb2-6.txt`; the printed values and version lines match. Release/head ratios
  0.983136752–1.048528762 support “about the same speed”, not exact equivalence.
* Read the three-case, 50-frame fixture. Parsed all 180 raw JIT process logs and checked the 30 windows
  per case and zero-movement counters. Independently recomputed point estimates in Python; then reran the
  inspected seeded bootstrap functions from `script/upstream-bench` on the raw arrays in Ruby. All six
  estimates, exact confidence intervals and gate decisions match `results.json`.
* Change estimates span −19.337104% to −17.831902%; change interval endpoints −19.782831% to −17.365084%;
  A/A estimates −1.090636% to +0.472239%; A/A endpoints −8.717567% to +3.633162%. All body rounding is correct.
  Every A/A interval contains zero and every change interval excludes it. “Intervals” describes the six
  intervals' envelope, not a pooled interval. These measurements use thread CPU time, GC off, not app latency.

**Keep the table's `5fc1871eec` version line.** It truthfully identifies the binary measured. The amended
head differs only in tests, and its runtime and benchmark are byte-identical. Relabeling old measurements
with `54c940128e` would be less accurate. No new measurement is needed for this test/message-only amendment.

Limitations: no full Ruby test-all, hosted Ruby CI, sanitizer, new JIT executable, arm64 run or fresh performance
cohort. Bounded threads and GC.stress found no crash; that is not a proof of memory safety for every input.
The one demonstrated PEV1 precedence regression and two BT1 text issues must be resolved before a clean pass.

## Delta confirm on 6ae7310e83, 2026-11-30

Read Lowrail `1164cb45` and independently fetched and rebuilt PEV1
`6ae7310e8368c6e565688311b50221451be9f684`. Its delta from `b15cec1cd3` is exactly four C lines
checking source encoding and one test assertion. No source changes were made by this reviewer.

| Artifact | Exact identity | Verdict |
| --- | --- | --- |
| PEV1 head | `6ae7310e8368c6e565688311b50221451be9f684` | **changes**: a new omitted-filename error-order difference, below |
| PEV1 commit message | commit `6ae7310e8368c6e565688311b50221451be9f684` | **approve** |
| PEV1 body | SHA-256 `ffc0711ab72c7a2207b25fa79d054a1e76f9285cb0433f06b7db9cc1d41b68c5` | **approve**, unchanged |
| BT1 body | SHA-256 `bf12fdde43d393b7332e6f620439d483db6b85118a91d7126f902debead95d75` | **approve** |
| Reply draft | SHA-256 `50ec04e6b744413373e1857e8fd4a4f7e5fa06af1e650bb2dfb5ae5287d49a8f` | **approve** as the placeholder draft; final numbered text still needs its promised confirm |

The original three findings are addressed. The explicit NUL filename plus UTF-16LE source now produces
`ArgumentError: invalid source encoding` under both parsers. The commit's added sentence correctly
describes source-before-filename validation for this supplied-filename case; the body remains accurate.
The BT1 body and reply are byte-for-byte the previously reviewed texts with only the requested replacements.
The bounded successful-output claim matches the retained differential. The reply no longer claims that the
behavior change was removed. No external-project citations were added. BT1 code and its message are unchanged;
their earlier approvals and the measured-version-line explanation still apply.

### Remaining must-fix: do not preempt default-filename construction

This public-API example needs neither a hand-edited ISeq nor an explicit NUL character:

```ruby
eval('eval("1".encode("UTF-16LE"))', nil, 'safe.rb'.encode('UTF-16LE'))
```

| Build | Prism | parse.y |
| --- | --- | --- |
| parent `8759a4d5ce` | `ArgumentError: string contains null byte` | same |
| first PEV1 `b15cec1cd3` | `ArgumentError: string contains null byte` | same |
| revised PEV1 `6ae7310e83` | `ArgumentError: invalid source encoding` | `ArgumentError: string contains null byte` |

The outer eval's wide-encoded filename is accepted by both parsers; its zero bytes are not a NUL character.
The inner Kernel#eval omits its filename. `get_eval_default_path` formats the outer location and raises
before source parsing in the parent and parse.y. The new unconditional source check is above that call,
so it raises first only under revised Prism. This is a new delta from the first reviewed head, not a
pre-existing parser diagnostic difference.

Smallest fix: move the early source-encoding check into the supplied-filename branch, immediately before
the new `StringValueCStr(fname)`, leaving omitted-filename construction before the existing source check
in `pm_parse_string`. This preserves the direct-case fix without changing default-path precedence.
Add the nested example as a regression for the omitted-filename branch. This is a proposed source change,
not a modified or approved experimental head; the next exact head still needs confirmation.

### Executed delta checks

Commands and outputs are retained in `astra-confirm-6ae7310e-raw.tar.gz`; `confirm-run.sh` and
`confirm-audit.py` reproduce the checks using this orb's paths. Rebuilt with the same configuration via
`git checkout --detach 6ae7310e8368c6e565688311b50221451be9f684; make -j2`.

* `make test-all RUN_OPTS='--parser=prism' TESTS='ruby/test_eval.rb ruby/test_backtrace.rb'`, then parse.y:
  **72 tests / 4,409 assertions**, zero failures/errors/skips on each parser.
* Revised `test_file_name_with_nul`, copied outside the checkout and run with the direct runner:
  parent/Prism fails as expected; parent/parse.y and both revised-head parsers pass with **1 test / 8 assertions**.
* Reran the original 3,505-record adversarial matrix, including threads, coercion/fiber cases and GC.stress,
  on both revised-head parsers: byte-identical to each parser's first-PEV1 output.
* Independently executed the coordinator's 686-case matrix with revised-head Prism, revised-head parse.y
  and parent parse.y: all three outputs byte-identical. The 210 differences against parent Prism involve
  only NUL filenames. Its nested case uses an ordinary outer filename, so it does not cover the new failure.
* Reran the separate edge probe: the original explicit-filename source-encoding blocker is fixed; the
  pre-existing invalid-UTF-8 SyntaxError wording remains the sole parser difference in that probe.
* Added `confirm-default-path.rb`: **30 cases** covering five outer filename encodings, three inner source
  encodings, and empty/nonempty inner source. Six build/parser runs show **16 new differences**, only in
  revised-head Prism. Parent and first PEV1 agree under both parsers, as does revised-head parse.y. The
  failures combine UTF-16/32 outer filenames with non-ASCII-compatible inner source, exactly as above.

No new performance run, BT1 rebuild, full btest/test-all or hosted Ruby CI claim is made in this delta pass.
The coordinator's separately running full suites do not replace the demonstrated error-path comparison.

## Final delta confirm on 7179df3980, 2026-11-30

**Approve; no remaining must-fix.** Read Lowrail `1cdf750a`, fetched and independently rebuilt
`7179df39804e8618ea803b452de038c366417874` with the same configuration. The only source delta from
`6ae7310e83` moves source validation after `rb_fstring(fname)` inside the supplied-filename branch.
The test and commit message are byte-identical to the preceding head. This reviewer made no Ruby source changes.

| Artifact | Exact identity | Verdict |
| --- | --- | --- |
| PEV1 head | `7179df39804e8618ea803b452de038c366417874` | **approve** |
| PEV1 commit message | commit `7179df39804e8618ea803b452de038c366417874` | **approve** |
| PEV1 body | SHA-256 `ffc0711ab72c7a2207b25fa79d054a1e76f9285cb0433f06b7db9cc1d41b68c5` | **approve**, unchanged |

The supplied-filename path now interns/freezes the filename, validates the source encoding, and validates
the filename's NUL termination in that order, matching parse.y. The omitted-filename path still constructs
its default path before the existing source check in `pm_parse_string`. This resolves the two error-order
findings without changing filename freezing on an invalid-source error. No comments, abstraction or
extra Ruby dispatch were added. The unchanged commit message and body remain accurate; neither adds an
external-project citation. The preceding BT1 body/reply approvals remain unchanged.

**The omitted upstream nested-eval test is not a must-fix.** The retained differential exercises that
boundary without making the incidental NUL-byte diagnostic for a wide default path an upstream test
contract. The kept test already checks the intended NUL rejection and direct source-error precedence.
This supersedes my earlier request to add the nested fixture upstream; it does not waive runtime equivalence.

Executed checks, retained with scripts and build logs in `astra-confirm-7179df39-raw.tar.gz`:

* `make test-all RUN_OPTS='--parser=prism' TESTS='ruby/test_eval.rb ruby/test_backtrace.rb'`, repeated
  with parse.y: **72 tests / 4,409 assertions**, zero failures/errors/skips on each parser.
* Direct runner of `test_file_name_with_nul` on the exact head: **1 test / 8 assertions** under each parser,
  zero failures/errors/skips. The unchanged test's parent/Prism failure is retained in the preceding archive.
  An initial make-based name-filter attempt selected zero tests; the direct runs are the counted validation.
* Independently ran the revised 987-line matrix on parent/head under both parsers. Head Prism, head parse.y
  and parent parse.y are byte-identical. The **245** differences from parent Prism use only the seven NUL
  filename labels: `binary-nul`, `nul`, `nul-frozen`, `subclass-nul`, `to_str-nul`, `trailing-nul`, and
  `utf16-nulchar`. The matrix observes fresh filename objects' frozen state as well as results/errors.
* Reran the original 3,505-record adversarial matrix under both head parsers, including threads, GC.stress,
  coercion callbacks and fibers. Output is byte-identical to the first PEV1 head for each parser; the expected
  NUL differences from master and pre-existing parser diagnostic differences remain as recorded above.
* Reran the independent 30-case default-path sweep on parent/head under both parsers: all four outputs
  are byte-identical. In particular, the nested UTF-16 filename repro again raises `string contains null byte`
  everywhere, resolving the preceding delta finding.
* Independently ran the String-subclass repro on all four configurations:
  `f=Class.new(String).new("ok.rb"); eval("1".encode("UTF-16LE"),nil,f)`, rescuing and then observing
  `f.frozen?`. Every run gives `ArgumentError: invalid source encoding` and `true`.

`final-run.sh` records exact commands and `final-audit.py` asserts the output, test/message and body-hash
comparisons. No full btest/test-all, new JIT/sanitizer build, performance cohort or hosted Ruby CI result is
claimed here; the coordinator owns its separately running full suites. No queue edit or upstream action.

2026-11-30 final numbered reply: **approve** SHA-256 `028424f9ee2f05a306d1e186f11bb9a91f4d24cfff5c425c3e0a5979a3a91e4f`. Verified the only change from approved draft `50ec04e6` is `#NNNNN` → `#20302`; live GitHub API reads confirm ruby/ruby#20302 is the open PEV1 at `7179df39804e8618ea803b452de038c366417874` with body `ffc0711a`, and ruby/ruby#20261 is at `54c940128e690373aebacf56a6db9f02a4e03aba` with body `bf12fdde`, only the benchmark/C files in its diff, and the shortened commit message. All statements still hold; no runtime rerun or upstream post.
