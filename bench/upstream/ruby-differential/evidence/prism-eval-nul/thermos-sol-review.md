# PEV1, BT1 and reply review

All seven final artifacts approve. No must-fix remains on PEV1 `7179df3980` or BT1 `54c940128e`. The source-encoding and filename-freezing regressions found on earlier PEV1 heads are fixed. The reply approval covers the placeholder draft, not the later numbered text or permission to post.

Reviewer: `thermos-sol`, 2026-11-30, [review thread](https://ampcode.com/threads/T-01a22d13-4dbb-759e-9481-a44b9d2557ab). Applied both Thermos correctness/security and maintainability rubrics personally, plus the exactness checklist and independent old/new runs. No other reviewers or threads were started. Read AGENTS.md and DECISIONS, including Pull requests, PR descriptions, Review gates, Exactness checklist and Claims are checked. Started at Lowrail `f89348361e`; final artifacts were read after `1cdf750a`.

## Exact verdicts

| Artifact | Exact identity reviewed | Verdict |
| --- | --- | --- |
| PEV1 head | `7179df39804e8618ea803b452de038c366417874`, parent `8759a4d5ceb619b5c6af66ec8593d02c653fab84` | **approve** |
| PEV1 title/body | Title “Reject a NUL byte in the file name of eval with Prism”; parsed outgoing body SHA-256 `ffc0711ab72c7a2207b25fa79d054a1e76f9285cb0433f06b7db9cc1d41b68c5` | **approve** |
| PEV1 commit message | Commit `7179df39804e8618ea803b452de038c366417874`; message bytes SHA-256 `42f9ac9667fa7fc01780fe33d76382870a1a1eaa94d9f134304d36d2bb2df81e` | **approve** |
| BT1 head | `54c940128e690373aebacf56a6db9f02a4e03aba`, parent `274cfe719ad275bcd66bd8c7201ff871e217c9a2` | **approve** |
| BT1 body | `body-proposed-2026-11-30.md`, SHA-256 `bf12fdde43d393b7332e6f620439d483db6b85118a91d7126f902debead95d75` | **approve** |
| BT1 commit message | Commit `54c940128e690373aebacf56a6db9f02a4e03aba`; message bytes SHA-256 `b87a0e8904e57df9140df29ca64bfdf12f6635cd575ed6ca73dfe37ee4aa77ba` | **approve** |
| Reply to nobu | `reply-nobu-draft.md`, SHA-256 `50ec04e6b744413373e1857e8fd4a4f7e5fa06af1e650bb2dfb5ae5287d49a8f` | **approve**, as a placeholder draft |

Body hashes use `PrQueue.parse(...).body` without a final newline for PEV1 and the exact file bytes for BT1/reply. Commit-message hashes cover the bytes after the commit object's first blank line, not `git show --format=%B`'s additional display newline. The PEV1 title alone hashes to `be5b7d2e0ec9b88c07f9a77a1b812239a781906c94017fea2026ffa9aa096132`.

## Earlier findings are resolved on the final head

Astra's first finding was confirmed by reading the old/new source and the final combined-input probe: source encoding must win over filename validation for `eval("1".encode("UTF-16LE"), nil, "a\0b.rb")`. The final regression test asserts the original `ArgumentError: invalid source encoding` as well as the two intended filename rejections.

I independently found a second ordering regression on `6ae7310e83`, reported it to the coordinator, and verified its smallest fix on `7179df3980`:

```ruby
f = Class.new(String).new("ok.rb")
begin
  eval("1".encode("UTF-16LE"), nil, f)
rescue => e
  p [e.class, e.message, f.frozen?]
end
```

Parent, both parsers: `[ArgumentError, "invalid source encoding", true]`. The intermediate head under Prism left `f.frozen?` false; parse.y still returned true. The same difference occurred for singleton-method filename Strings and all six public eval forms. The 456-record supplemental probe observed 120 cross-parser differences on that intermediate head, all the lost freezing side effect.

Final head: all four parent/head × parser configurations return the original error and `true`. Moving the source check after `rb_fstring(fname)` but before `StringValueCStr(fname)`, inside the supplied-filename branch, restores the side effect without restoring Astra's precedence bug. It also leaves the default-path branch's ordering unchanged. Independently ran Astra's nested example:

```ruby
eval('eval("1".encode("UTF-16LE"))', nil, 'safe.rb'.encode('UTF-16LE'))
```

All four configurations give `ArgumentError: string contains null byte`. No upstream test pinning that incidental default-path error is needed. `final-repros.txt` retains these runs. No finding remains deferred.

## Builds, tests and differential runs

Built the two exact candidate heads and their parents from the fork's Git objects, with incremental rebuilds as the candidates changed. Full Git history was available. Used GCC 14.2.0, x86_64 Linux, `optflags=-O2`, JITs disabled, and mise Ruby 4.0.9 as baseruby. Each installed binary's version and SHA-256 are retained in `provenance.txt`. Final Ruby source checkout is clean at `7179df3980`. Builds and probes used no modified candidate sources.

Representative commands, with `S=.amp/in/orb-backup/thermos-sol` and absolute paths where needed:

```sh
git clone --filter=blob:none --no-checkout https://github.com/thomasklemm/ruby "$S/ruby"
git -C "$S/ruby" fetch origin thomasklemm/prism-eval-nul-file-name thomasklemm/backtrace-format-length-review
# In the Ruby source: ./autogen.sh; mkdir build
# In build, before the first make:
../configure --disable-install-doc --disable-yjit --disable-zjit \
  --with-baseruby=/home/user/.local/share/mise/installs/ruby/4.0.9/bin/ruby \
  --prefix=/home/user/workspace/repo/.amp/in/orb-backup/thermos-sol/install-master optflags=-O2
make -j2
make install-nodoc
# Save each installed tree before changing revision and rebuilding.
make test-all RUN_OPTS='--disable-gems --parser=prism' \
  TESTS='ruby/test_eval.rb ruby/test_backtrace.rb ruby/test_iseq.rb ruby/test_exception.rb ruby/test_method.rb ruby/test_syntax.rb ruby/test_ast.rb'
# Repeat with --parser=parse.y.
make btest RUN_OPTS='--disable-gems --parser=prism'
# Repeat with --parser=parse.y.
```

Final PEV1 related suites: **3,361 tests**, **0 failures, 0 errors** with each parser; Prism has 13 existing AST skips, parse.y none. Assertions: 3,042,452 Prism and 3,042,494 parse.y. Both final btests report **PASS all 2149 tests**, with the existing `Fiber count: 10000 (skipping)` message.

Ran the final head's exact `test_file_name_with_nul` through the direct Ruby test runner against saved parent/head binaries, with both parsers:

```sh
"$RUBY" --parser=prism -I "$S/ruby/tool/lib" "$S/ruby/test/runner.rb" \
  "$S/test_eval_new.rb" -n test_file_name_with_nul
```

Parent/Prism: **1 test, 1 failure**, ArgumentError expected but nothing raised. Parent/parse.y and final head under both parsers: **1 test, 8 assertions, no failure/error/skip**. Earlier attempts through `make test-all TESTS=ABSOLUTE_PATH` selected zero tests and do not count as verification; direct-runner logs supersede them. An attempted `make install-nodoc prefix=...` did not relocate installation; subsequent binaries were preserved by copying the complete installed tree, and their versions/hashes were checked.

BT1 and its exact parent each pass `test_backtrace.rb` plus `test_exception.rb` under both parsers: **131 tests, 4,630 assertions, 0 failures/errors/skips** per run. The amended head contains no NUL backtrace test.

### PEV1 public behavior and exactness

`eval-probe.rb` produces **2,273 records per build/parser**, including eval with nil/real bindings, Binding#eval, TOPLEVEL_BINDING, instance_eval, class_eval and module_eval. It covers omitted filenames, nested evals, String subclasses and singleton methods, public/private/method_missing/prepended conversions, source/file/line conversion events, mutation during line conversion, suspended fibers with GC/compaction, frozen filename Strings, malformed arguments and source, ten encodings, shared middle substrings, and 1 MiB filenames with NUL absent/early/late. Records retain return bytes/encoding/validity/class, exception class/message, conversion events and body-execution effects.

* Final head under parse.y equals the parent under parse.y in all 2,273 records.
* Final Prism differs from parent Prism in 814 records. Every changed result is the intended early NUL rejection; no NUL-free filename change was observed in this probe.
* Final Prism differs from parent parse.y only in 21 pre-existing invalid-source diagnostics: seven each for invalid break, unknown encoding magic comment and invalid UTF-8 source. Both class and message are retained; these same differences exist in parent Prism, rather than being dismissed without a control.

`eval-edges.rb` adds **456 records per configuration**, crossing source encodings with NUL/non-NUL filenames, subclasses, singleton-method Strings, extended/private filename conversions, frozen conversion results and frozen receivers. Final Prism equals parent parse.y in every record, including filename frozen state. Parent/head parse.y are identical; the 36 Prism changes are intended NUL cases.

Ran the final coordinator `eval-matrix.rb` myself with saved parent/final binaries: **987 lines per configuration**, including default paths. Final Prism and final parse.y both equal parent parse.y byte-for-byte. Parent/final Prism differ in 245 lines, the filename cases whose parent parsers already disagree. The fixture intentionally normalizes SyntaxError diagnostics; the separate probe above preserves them.

Encoding boundary: `StringValueCStr` is encoding-aware, not a ban on every zero byte in a wide character. For example, `"a\0b.rb".force_encoding("UTF-16LE")` is a valid wide String without a NUL character and is accepted by both parsers before and after PEV1. Actual wide-encoded NUL characters reject with the same `null char` wording as parse.y. PEV1 should match that existing policy, not broaden it into rejection of valid wide filenames.

Checklist: singleton/extended/prepended/private conversion behavior and String subclasses were exercised; Hash/Array subclass APIs do not enter this changed contract. Existing conversion order and once-only calls remain. No new Ruby method is dispatched on the filename by either C check. Filename interning/freezing and conversion-result ownership are preserved. Mutating/yielding conversions and frozen inputs/receivers/results were checked. No load-order, standalone-require or configuration API is added; default-filename construction remains in its old branch.

### BT1 public behavior and exactness

Reran the real-frame oracle from the earlier retained Astra archive, omitting only its private coderange extension and retaining public bytes, encoding, validity and ascii-only observations. It defines real methods in the varied filename, rather than inspecting only the harness's own frame. Covers caller, locations/path/label/to_s/inspect, exception backtrace/full_message, C-function frames, nested eval, twelve file encodings, multiple actual method-name encodings, malformed encodings, subclass/singleton/duck filenames and GC stress.

Each parser gets **3,335 records**. Prism: 2,933 identical, 402 old NUL formatting errors become output. parse.y: 3,135 identical, 200 such errors become output. Wide filenames can contain raw zero bytes that pass eval's character check but reach the old formatter's byte check after encoding conversion. All changed returned values contain a zero byte; **every previously successful output is identical**, including encoding/validity/ascii-only observations. The selected **47-record GC.stress** repeat has only two NUL error/result differences and no crash.

This supports the revised sentence “The strings are unchanged where formatting already succeeds.” It does not support the earlier unqualified equivalence or “only about speed” wording. Those two text findings are resolved in the final hashes above. BT1's known formatter error-to-result change still exists; it was not removed by deleting the test.

## Exact amendment, code quality and claim audit

An executable assertion reconstructed BT1's entire old/new test diff: delete only `require_relative '../lib/parser_support'` and the six-line `test_backtrace_with_nul_in_path` block. `git diff --name-only 5fc1871eec 54c940128e` names only `test/ruby/test_backtrace.rb`. C blob `4de49ef81254e86b71504c5b8b68d7ab9f29bb52` and benchmark blob `1c284efa00933a848d09d23dd52643f76387e230` are identical on both heads. The shortened message's first paragraph ends at “slower than in 4.0.”; its NUL explanation is gone, and the encoding paragraph remains. No trailers were added.

Cold read of PEV1: intern a supplied filename as before, reject invalid source encoding before validating that filename, then reject an embedded NUL with parse.y's helper; keep omitted-filename handling unchanged. This is the common eval ownership boundary, before Prism parser-resource allocation. Both guards protect concrete public inputs. The three behavior assertions cover the primary bug, Binding delegation and error precedence without implementation assertions or added comments.

Cold read of BT1: choose the original output encoding, append file/name by length with the same compatibility/conversion branches, and preserve separators/line numbers/unknown-name handling. `location_cat_str` is local and used twice, removes expensive formatting work without scattering special cases, and retains `RB_GC_GUARD` for converted temporaries. The fresh output never adopts a caller-owned String as an accumulator. Keeping `%PRIsVALUE` would retain the unwanted scan; sharing this small encoding append locally is justified. No obvious simpler structure preserves the intended work reduction.

The only new abstraction is the twice-used local append helper; no new state, feature gate, persistent cache or build dependency is added. No file crosses 1,000 lines: vm_eval.c already exceeds it (3,002 to 3,008); test_eval.rb stays small (654 to 660). The BT1 C/helper/benchmark are unchanged by this amendment. Flog/RuboCop are not installed and Ruby Metrics do not measure these C functions; no metric result is claimed. No security/correctness or maintainability blocker remains.

Sentence audit:

* **PEV1 title/body and example:** ran the literal `eval("1", nil, "a\0b.rb")` example and all listed eval routes on parent/head with both parsers. Parent Prism returns 1, parse.y raises; final head raises under both. ISeq.compile variants reject under both. Explicit caller/backtrace probes raise on parent Prism, and captured warning stderr truncates `x\0y.rb` to `x:1: warning: w`. The named C function now performs the same check. Read `parse.y`'s `yycompile` and nobu's `6916130566` C-string change. The short correctness body contains no measurements, process details or unnecessary comments.
* **PEV1 message:** the parse.y C-string reason is in source/history, the Prism acceptance and downstream failures were run, and the final source-encoding sentence matches the confirmed ordering. It describes the pre-fix behavior, not an assertion that wide characters cannot contain zero bytes.
* **BT1 body/message, first paragraphs:** inspected b9ad19da12, `location_format`, `ruby__sfvextra`, `rb_obj_as_string`, and StringValueCStr's implementation. The old conversion/encoding/check calls, new bounded appends and matching encoding branches are as described. The new equivalence qualification matches the oracle. No NUL terminator is assumed by `rb_str_cat`'s explicit-length read.
* **BT1 body, performance tail:** executed the raw-data audit described below. The final file is byte-identical to `body-posted.md` from “This makes backtraces faster again.” onward; only the first two paragraphs/example changed. The performance-regression exception in DECISIONS expressly allows its numbers. No new timings were manufactured on this 2-vCPU orb.
* **Reply:** “It shouldn't” states the chosen policy; the concrete parse.y/Prism distinction was reproduced. The amended test, body and message establish removal of the NUL test/discussion. The misleading “only about speed” clause is gone. `#NNNNN` is a deliberate placeholder and must be substituted and confirmed after PEV1 exists. The short reply answers the question without a ping, filler thanks, internal details or a promise about timing.

After the independent audit, read the current upstream PR, conversation, reviews and inline comments with `gh api`. Its head was still `5fc1871eec45270a068d2ecba6654eef979c5f6e`; the only comment was nobu's “Why should a such path be accepted?” (7281542702), with no submitted/inline reviews. Nothing was posted. No external app/gem citation or popularity claim occurs in these texts, so currency/reach checks add no work.

## Measured claims independently checked

`check-text-and-numbers.rb` parses committed driver output, verifies the representative table verbatim, compares raw JIT logs with their stored arrays, and independently recomputes the point estimates and seeded whole-round bootstrap intervals. Its decisive output is **“All text, raw arithmetic and JIT-flat checks passed.”**

* Retained Callgrind pairs round correctly to caller 1.09M/0.85M and backtrace 1.10M/0.86M. Largest retained paired spread is 0.024158%, below 0.03%.
* All ten `hb2` ratios are 1.180680813–1.226719913; the two A/A sets together span 1.000022591–1.055674217. These round to 1.18x–1.23x and 1.00x–1.06x. `hb2-6.txt` is exactly the shown representative run, not a claim about the median.
* Retained release/head ratios 0.983136752–1.048528762 support “about the same speed”, not exact statistical equivalence.
* All 180 JIT process logs match their stored raw arrays. Recomputed all six 30-round effects and CIs exactly: effects −19.337104% to −17.831902%; CI envelope −19.782831% to −17.365084%; A/A −1.090636% to +0.472239%, CI envelope −8.717567% to +3.633162%. Rounding matches the body. Every A/A interval contains zero, every effect interval excludes it, and all retained measured JIT counters are flat.

**Keep the benchmark's 5fc1871eec version line.** It names the build actually measured. The runtime and benchmark are byte-identical on the amended head; relabeling an old run as 54c940128e would be inaccurate. No timing rerun is required for the test/message-only amendment.

Also collected a fresh fixed-heap Callgrind A/A on the exact BT1 base/head and installed Ruby 4.0.9, using the kept `bt.rb`, depth 150, GC disabled, N=100 and 300, two repetitions. Each instruction estimate is `(Ir300 - Ir100) / 200`:

| Build | caller Ir/call, two repeats | backtrace Ir/call, two repeats |
| --- | --- | --- |
| base 274cfe719a | 1,119,802.910 / 1,119,748.240 | 1,132,769.060 / 1,132,839.060 |
| head 54c940128e | 877,338.495 / 877,369.075 | 888,827.540 / 888,820.385 |
| installed 4.0.9 | 883,148.485 / 883,043.405 | 894,728.395 / 894,686.605 |

Command shape: fixed `RUBY_GC_HEAP_{0,1,2,3,4}_INIT_SLOTS=1000000,250000,100000,20000,10000`, `K=caller` or `bt`, `D=150`, `N=100` or `300`, then `valgrind --tool=callgrind --callgrind-out-file=... --log-file=... RUBY --disable-gems ABSOLUTE_BT_RB`. Machine: Intel Xeon @ 2.60GHz, two vCPUs. These are instruction counts, not elapsed time. They independently confirm the mechanism/direction and return toward release cost; different optimization/build/path details mean they are not a reproduction of the body's absolute counts. Fresh repeat spread is below 0.012% in every pair. The retained xxlarge timing cohorts remain the source of the body's timing numbers.

## Retained evidence and limits

Raw scripts, build/test/probe logs, installed-binary provenance, exact reviewed text snapshots, Callgrind profiles/logs and executable audits are in [thermos-sol-raw.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/ruby-differential/evidence/prism-eval-nul/thermos-sol-raw.tar.gz), SHA-256 `7ce7704b443f2de188bcdbff6977b340928c1bfb9d242687d9d3b2b207f9d985`. `summarize.py` ends **“All final differential assertions passed.”** The archive also keeps superseded/zero-test attempts, labeled above rather than counted as passes. Historical candidate binaries are not committed; their source revisions and hashes are recorded.

Not run here: full Ruby test-all, sanitizers, arm64, hosted Ruby CI, newly built YJIT/ZJIT executables or a fresh wall-time cohort. The final targeted suites, btests, differential controls and GC stress are not a proof of all possible VM inputs. No Ruby fork push, upstream post or queue-item edit was made. Only this review and its raw evidence are delivered to Lowrail main.

Final numbered-reply confirmation (thermos-sol, 2026-11-30): **approve** `reply-nobu-final.md`, SHA-256 `028424f9ee2f05a306d1e186f11bb9a91f4d24cfff5c425c3e0a5979a3a91e4f`; its only byte change from the approved draft is `#NNNNN` → `#20302`. Read both live PRs with `gh api repos/ruby/ruby/pulls/20302` and `gh api repos/ruby/ruby/pulls/20261`: [#20302](https://github.com/ruby/ruby/pull/20302) is the intended Prism eval fix at `7179df3980` with body `ffc0711a`; [#20261](https://github.com/ruby/ruby/pull/20261) retains head `54c940128e` and body `bf12fdde`, so the statements remain accurate. No new runtime runs or upstream post.
