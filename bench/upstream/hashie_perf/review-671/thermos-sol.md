# thermos-sol: request changes on hashie pull request 671

2026-11-29, orb `T-01a22631-66d1-7451-818c-5ab703764ee5`. Both Thermos rubrics applied here, without other
threads or subagents. The independent audit and first reproducer preceded reading the PR discussion; the
coordinator's review record was not read during that independent audit. The later exact-text audit is separated
below. No GitHub comment, review, reaction, workflow, setting or fork push was made. This is a review and a proposed
fix, not an upstream implementation.

* Reviewed head: `c6b53fa7f15ad38beb053f3b8d6b00dc1fed5cb9`.
* Comparison base: `71943821c8169ffc8aee46a4850ce082ec6177d9`, the head of the stacked pull request 670.
* Supplied Hashie master: `063017ff3b5c49c126d0038ef8b663729385a42c`. A final API refresh still gives the same
  PR head/base; master has advanced to `e6b921abd9b3f800d5d984b707328658d4e3fa85`, which deprecates
  `prefix_method?` separately. Neither master revision is substituted for the comparison base.
* Evidence: [scripts, primary API responses, sources and raw outputs](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_perf/review-671/thermos-sol/evidence.tar.xz).

## P2: a character ending in byte 95 is mistaken for an underscore suffix

At the reviewed head, [the two helpers](https://github.com/hashie/hashie/blob/c6b53fa7f15ad38beb053f3b8d6b00dc1fed5cb9/lib/hashie/mash.rb#L592-L605)
replace an encoding-aware character test with a last-byte lookup. Valid Windows-31J, Shift_JIS, Big5, GBK and
GB18030 characters can contain `0x5f` as their final byte. They are not an underscore. The new implementation
recognizes an underscore, then `name[0..-2]` removes the entire final character, not just that byte.

Run from either checkout:

```ruby
require 'hashie' # ruby -Ilib repro.rb
n = "stem\x81_".force_encoding('Windows-31J')
m = Hashie::Mash.new('stem' => 123)
p [n.valid_encoding?, m.respond_to?(n), m.public_send(n)]
m[n] = 456
m.extend(Hashie::Extensions::Mash::DefineAccessors)
p [m[n], m.public_send(n)]
```

Base: `[true, false, nil]`, then `[456, 456]`.
Reviewed head: `[true, true, 123]`, then `[456, 123]`.

The first case changes a missing property into a read of a different property. StrictKeyAccess also returns 123
where base raises KeyError. The second case is more consequential: DefineAccessors returns the wrong value for an
existing key. Ordinary Mash's exact-key early return does not protect this extension. This affects callers using
legacy-encoded method/key names; ordinary UTF-8 names do not exhibit this defect. No security exploit is asserted.

`boundaries.rb` independently finds a valid trail-95 character in all five encodings and exercises all three Mash
variants. `repros-final.txt` retains the pasted two-case example on Ruby 3.0.7, 4.0.10 and master. The differential
matrix reproduces the behavior on every tested CRuby and JRuby 10.1.3.0. The three-line new constant comment and
the body's claim that no byte of a multibyte character is ASCII are therefore false, not merely insufficiently
explained. Remove that comment rather than qualifying an incorrect invariant.

### Initial verified correction, superseded by the measured guard below

Restore `end_with?(*ALLOWED_SUFFIXES)` in both helpers, then return the shared table value only when that test
succeeds. Keep the Symbol/name conversion and the nonsuffix branch unchanged. The archived
`correctness-first-fix.patch` implements exactly this and removes the false comment:

```ruby
if name.end_with?(*ALLOWED_SUFFIXES)
  [name[0..-2], SUFFIXES_BY_BYTE[name.getbyte(-1)]]
else
  [method_name.is_a?(Symbol) ? method_name.to_s : name, nil]
end
```

For `_method_suffix`, use `SUFFIXES_BY_BYTE[method_name.getbyte(-1)] if method_name.end_with?(*ALLOWED_SUFFIXES)`.
Add a public-API regression for a valid Windows-31J trail-95 character, including DefineAccessors with both the
prefix and exact key present. The current UTF-8-only examples cannot fail on this regression.

This is correctness-first: it reintroduces the splat call and is not claimed to preserve this head's timing or
all JIT behavior. It retains shared suffix results. Against base on Ruby 4.0.10 and JRuby, it restores every
ordinary public-matrix outcome; the remaining differences are private suffix encoding/sharing and the deliberate
constant-replacement probe described below. Targeted specs also pass on the proposed fix. No fork was edited.

## Correctness/security scope and exactness checklist

Traced every library reference to both helpers. `_method_suffix` serves `respond_to_missing?` and
`_log_collision?`; the latter is reached through `custom_writer`, which converts the key to a Symbol first.
`_method_name_and_suffix` serves Mash's method_missing, StrictKeyAccess's method_missing/respond_to_missing?, and
DefineAccessors' generated method dispatch. Their consumers test truthiness or compare the suffix to a literal;
none mutates it or hands it to user code. `prefix_method?` is unchanged on this exact head and still performs the
encoding-aware check; for the bad name it disagrees with `respond_to?`. It is public despite lacking internal
callers, so the separate deprecation is not treated as permission to change this PR's behavior.

The final `differential.rb` matrix has 131,370 rows per CRuby tree, 129,381 on JRuby, across 14 selected encodings:
UTF-8, US-ASCII, ASCII-8BIT, ISO-8859-1, Windows-31J, Shift_JIS, Big5, GBK, GB18030, EUC-JP and UTF-16/32 BE/LE.
It covers empty/plain/suffix-only names, CJK, valid multibyte trail bytes, invalid sequences; String, frozen String,
String subclass and available Symbol forms; absent/exact/frozen/default-mutation fixtures; plain Mash, subclasses,
StrictKeyAccess, DefineAccessors and both together. Operations include public sends, bound methods, assignment,
respond_to?, prefix_method?, direct callbacks and private helper values. Comparison checks returned values, key
bytes/encodings, mutations, and exception classes/messages, not just successful completion. The differing-row
total is not a count of bugs: it also includes private encodings and previously rejected encodings/errors.

1. **Overrides and singleton methods:** `boundaries.rb` observes String singleton hooks on direct private callback
   invocation; `end_with?` becomes `getbyte` there. Ordinary public sends intern the method name and do not invoke
   those original String hooks. `string-key-hooks.rb` also tries nil-returning, raising and private `getbyte` hooks
   through public assignment: none is called on base, head or proposed fix, matching the writer's Symbol conversion.
   No guard is requested for replacing private helper behavior or globally redefining core methods.
2. **Subclasses/extensions:** String subclass input, ordinary Mash subclass, subclass suffix-constant shadowing,
   and both bundled Mash extensions are covered. The lexical constant is not overridden by a subclass constant on
   either implementation. No changed Array/Hash-subclass traversal was found in this patch.
3. **Conversions:** public/private `to_s`, duck objects and conversion counts are recorded. Private `to_s` still
   fails; the fiber probe suspends in a conversion, mutates the Mash, and resumes with the same result/count.
4. **Added/skipped dispatch:** explicitly checked the replacement of `end_with?`/`[-1]` by `getbyte`/Hash lookup and
   the VM name conversion before public entry. The valid legacy-name regression survives that conversion.
5. **Ownership:** shared suffix identity and frozen state change, as intended; result encoding can change from
   US-ASCII or ASCII-8BIT to the table's UTF-8. These are observable through private helpers/overrides, not through
   the actual consumers' suffix comparisons. The sliced prefix/default-proc key remains mutable as before.
6. **Mutation/reentrancy:** conversion suspension, mutation from a default proc and generated-accessor reuse are
   covered. The final harness preserves the extension's method_missing while removing only generated accessors
   between independent cases; an earlier cleanup attempt did not, so its results are not used.
7. **Frozen/errors:** the matrix includes frozen receiver/name forms, equality of exception classes/messages and
   preserved mutable default-proc keys. It does not promise compatibility for invalid/non-ASCII-compatible method
   names whose base operation already errors; the guarded fix nevertheless restores those tested outcomes too.
8. **Load/configuration:** standalone `require 'hashie/mash'` works on Ruby 3.0.7, 4.0.10 and master. Main-loaded
   Mash works in Ractors on all three. Fresh lazy loading inside a Ractor fails identically on Ruby 3.0.7 in
   RubyGems' activation monitor, but succeeds on the two newer Rubies. The new table and its strings are frozen and
   Ractor-shareable; it is a private constant. Replacing base-class ALLOWED_SUFFIXES after load leaves the cached
   table stale and can disagree with prefix_method?. No documented customization contract or in-tree user exists;
   record this compatibility boundary, not a second public-API blocker. The proposed guard does not solve it.

Final base/head comparison: 31,625 differing rows per CRuby, 25,253 on JRuby. Base/base A/A on 4.0.10: **zero**.
Base/fix: 833 and 819 respectively, confined to private helper values/sharing and replaced ALLOWED_SUFFIXES, not
ordinary public cases. Exact comparisons and representative differing inputs are retained in `compare-*.json`.

## Allocations and JIT behavior, not timing

Measured the isolated last-commit change against 71943821, never against master or the whole stack. Two pins:

* Ruby 4.0.10, `a704b7cd95`, locally built with YJIT and ZJIT.
* Ruby master 4.1.0dev, `b557a36bdd`, 2026-11-28, with both JITs.

Linux x86-64 orb, Intel Xeon Processor @ 2.60 GHz. `versions.txt`, download checksums, host metadata, build script
and build output are kept. `allocations.rb` warms the complete measurement call site before counting 3,000
operations with GC disabled. Each cell is independent base/base/head processes on one pin. All 36 final cells
have identical A/A allocations, equal results, no compilation/invalidation delta in the measured window and
ZJIT `compile_error_out_of_memory = 0`. Full before/after JIT stats and stderr are retained. Initial non-flat
measurement-window outputs remain in `initial-nonflat-alloc/`, excluded from these claims; the corrected harness
warms the measurement call site itself before its final window.

Objects per operation; the same result holds in interpreter, YJIT and ZJIT on each pin:

| operation | 4.0.10 base → head | master base → head |
| --- | --- | --- |
| `respond_to?(:flag?)` | 1 → 0 | 1 → 0 |
| `flag?` | 4 → 3 | 4 → 3 |
| plain `value` read | 1 → 1 | 1 → 1 |
| `value = 23` | 5 → 4 | 4 → 3 |
| `flag?; child!; temp_` | 12 → 9 | 12 → 9 |

The repository's nested JSON fixture gives **no allocation saving**: over 3,000 Mash constructions, 4.0.10
interpreter is 63,038 objects and both JITs 75,038; master interpreter/ZJIT are 57,040 and YJIT 69,040, unchanged
base/base/head within every cell. Do not generalize the suffixed-name saving to all Mash construction.

ZJIT's `ccall_rb_vm_splat_array` falls from 3,000 to zero for respond_to?, and 6,000 to zero for a write, on both
pins; complex-argument fallback counters agree. This is **also an interpreter allocation improvement**, not merely
a JIT splat workaround. However, 4.0.10 introduces `exit_guard_greater_eq_failure`: zero → 3,000 for respond_to?
and zero → 6,000 for a write. Master ZJIT has no such measured exit delta. Both YJIT pins report
`getbyte_idx_negative`: zero → 3,000 for respond_to?. Its total exits stay unchanged for that operation, but grow
for the measured suffix read/write and construction paths. These counters are not elapsed time or a demonstrated
slowdown. No local timing, instruction-count or app-speed claim is made. The coordinator owns the separate Duel
comparison; the existing upstream Duel comment compares against master and includes stacked work, so it is not
independent evidence for just 671. Three rows there were marked unsettled; no speed verdict is borrowed from it.

## Maintainability, comments, specs and text

The constant name and private frozen lookup are straightforward and stay in the existing canonical helpers.
No extra wrapper, version mode or broad refactor is warranted. Cold read: convert the method name, look up its
last byte, split the name only for a recognized suffix, otherwise preserve the old nonsuffix result. The flaw is
the recognition condition, not abstraction placement. The implementation grows from 654 to 661 lines; the spec
was already above 1,000 (1,419 → 1,438), so this does not cross that threshold. No new spaghetti or orchestration
problem was found. The three-line byte-safety explanation must go; it is both false and avoidable with a test.

Flog 4.10.0 / RuboCop 1.91.0, parsing the same two files on Ruby 4.0.9:

| helper | flog | ABC | cyclomatic | perceived | method lines |
| --- | --- | --- | --- | --- | --- |
| `_method_name_and_suffix` | 10.1 → 10.4 | 9 → 9.17 | 4 → 4 | 5 → 5 | 6 → 7 |
| `_method_suffix` | 6.3 → 6.1 | 5.48 → 5.2 | 3 → 2 | 3 → 2 | 2 → 2 |

The small first-helper increase is the explicit suffix local, not a structural blocker. Metrics were deliberately
enabled with zero limits to extract values; those diagnostics are measurements, not a claim that normal lint fails.

The new specs cover ordinary UTF-8 CJK names with real suffixes and a CJK key ending in `?` via brackets. Brackets
bypass these helpers; neither example tests a multibyte character whose last byte is a suffix byte. On JRuby
10.1.3, the complete method-call example really fails at the CJK writer `名=` during Symbol conversion on both
base and head; `名?` alone succeeds. Thus the CRuby-only condition has a real reason, but a precise one-line
explanation would be: `# JRuby 10.1 cannot turn the CJK writer name into a Symbol.` The bracket example works there.
The CHANGELOG's Changed entry and title describe the implemented byte lookup accurately; they do not make it exact.

**Text correction, lower priority:** the body/commit's unconditional twice-per-write explanation is not true for
all writes. `public-paths.rb` records one `_method_suffix` call for a new plain bracket key and for an existing
plain bracket key, two for a new `new?` key, and no helper for an exact plain method read. Existing early returns
explain this. Small replacement opening: “Collision checking and dynamic method access repeatedly inspect a
Mash key's suffix. A matching suffix was copied into a new String.” The sentence about all multibyte bytes must
be removed or replaced with the actual encoding-aware recognition rule after a fix. The body's 150/264 ns author
profiling figures were not independently verified; no such figures are adopted here. The body's 1,088-example
count is not the 1,093 from the local configured run; retain an exact count only with its author-run provenance.
The checks can instead be stated without a count. The body is the author's, not ours to silently edit.

Read the reviews/inline comments only after finding and reproducing the defect. MichaelHerold's factoring/dead-code
questions and dblock's replies do not identify this encoding bug. No finding is attributed to another reviewer or
claimed as a duplicate discovered independently by someone else.

## Executed checks and reproduction limits

* Differential base/head: Ruby 3.0.7, 3.1.7, 3.2.9, 3.3.9, 3.4.6, 4.0.10, master; JRuby 10.1.3.0 on OpenJDK 21.
* Base/base control and base/fix differential: 4.0.10; base/fix also JRuby. Focused fix repro: 3.0.7/master too.
* `bundle exec rake spec` on 4.0.10: base **1,091 / 0 failures**, head **1,093 / 0 failures**. Kept load-path probes
  confirm which tree each run loaded. Normal head lint: **124** and **156 files**, both **no offenses**.
* On 4.0.9: head documentation examples **359 / 0**; targeted Mash/extension specs head and proposed fix **256 / 0**.
  An initial unbundled head suite had three release-preparation failures due to its tool/PATH setup, not hidden;
  the configured full runs above pass on both trees. Logs of the failed setup and corrected runs are kept.
* `git diff --check 71943821 c6b53fa7` passes. API check-run metadata for the exact head reports success; this is
  not a claim to have independently rerun every hosted platform/job. No hosted action was dispatched.
* Clean extraction replay from the retained sources, using 4.0.9, passes the base/base control, base/fix public
  matrix and validation of all 36 preserved allocation/JIT cells. `reproduce-clean-output.txt` keeps the output.
  This replay recomputes correctness and checks preserved measurement files; it does not claim fresh JIT measurements.

Extract the archive under `.amp/in/orb-backup/` and run `RUBY=/path/to/ruby bash reproduce.sh`. It reconstructs base,
head and fix from `source.bundle`, without the original clone or network access. `run-allocations.sh` supplies
the allocation commands; to regenerate them provide the pinned toolchains expected by `ruby.sh`. Source/binary
checksums and download/build metadata are kept, not the bulky Ruby installs or installed gems. The validation
Gemfile.lock, raw spec/lint outputs, scripts, primary PR/commit/check metadata and full final matrix outputs are kept.

Only the initial narrow `repro-old-head-{1,2}.txt` checks used `48fc669d450673fe29c0fd6f3e7d4a95ce53f4c9`; they
are labeled as such in the archive. None of the final matrices, allocation cells, full configured specs or metrics
above uses that old head. Early 4.0.9 matrix drafts had harness defects and are not presented as final results.
No exhaustive encoding enumeration, arbitrary core-method override support, multi-Ractor stress, JRuby performance,
full local suite on every older Ruby, ARM/macOS run, or timing comparison was performed.

## Proposed upstream review, not posted

Verdict: **request changes**, for the valid-encoding wrong-key read, not for a speculative performance loss.
Thomas must approve any exact text before it is posted. A focused draft:

> Heads-up in case it's useful: a valid Windows-31J character can end in byte `0x5f`, so the byte lookup now treats
> that character as `_` and reads a different key.
>
> With the reproducer above, #670 prints `[true, false, nil]` and `[456, 456]`; this head prints
> `[true, true, 123]` and `[456, 123]`. The second case uses DefineAccessors and already has the requested key.
> Shift_JIS, Big5, GBK and GB18030 have the same problem.
>
> Keeping the encoding-aware `end_with?` test in both helpers before returning the shared suffix fixes these
> cases. A trail-byte regression would cover what the UTF-8 CJK examples miss. The comment's claim about all
> multibyte encodings should go too.

Include the exact Ruby reproducer from this record with that draft; “above” must refer to it, not to this internal
record. Do not include this record, internal review details, matrix counts or allocation measurements in that
correctness report. No word of the draft has been posted or approved on Thomas's behalf.

## Exact draft audit: approve 2da568d7d51ed8669dbc011fc27d2c0fe6a30ddca6aae3be4f1d117365f9fea7

Completed after writing the independent review above, on the same day and in the same orb. **Approve the exact
text below the rule in `draft.md` at Lowrail `6d259802`, unchanged.** Its SHA-256 is the full hash in this heading;
the current origin/main copy at `44aa5d0e` hashes identically. The earlier `2697e71c…` text is not this approval.
The latest draft is preserved as `coordinator-draft-2da.md` in the archive. No upstream action is authorized by
this text approval: Thomas still sees it first. The PR verdict remains **request changes** on `c6b53fa7…`.

The coordinator's record was read only for this second task. Its measured guard supersedes both my initial
splat-guard recommendation and the proposed upstream wording above. I now recommend this condition in both
helpers, using `method_name` in `_method_suffix`:

```ruby
suffix = SUFFIXES_BY_BYTE[name.getbyte(-1)]
if suffix && (name.ascii_only? || name.end_with?(suffix))
```

Keep the existing Symbol conversion and nonsuffix branch, return the shared suffix, and remove the false
three-line constant comment. No extra helper or encoding list is needed. This is the smaller correction for the
ordinary public contract; it does not claim to restore every previous error on non-ASCII-compatible encodings.
That distinction remains in this internal record, not an unnecessary paragraph in the proposed review.

### Independent confirmation of the suggested fix

Applied the exact retained `fix-ascii_only-or-end_with.patch` to my own export of the reviewed head. The resulting
Mash source is byte-identical to the actual measured fix commit `874cba918463ec7442349880114e6ab9ca91a3f6`, fetched
read-only from the fork. My full 131,370-row matrix on 4.0.10 has **no ASCII-compatible public-result difference**
against 670. Private suffix metadata and the separately documented wide-encoding outcomes are not hidden as
equivalent public results.

Also ran my new `check-ascii-fix.rb`: it captures the real base unbound helpers, loads the real fixed Mash, and
compares returned prefix bytes/encoding, suffix bytes and exceptions. Every one- and two-byte name ending in one
of the four suffix bytes, plain/stem-prefixed names, invalid and curated longer inputs, mutable/frozen Strings
and internable Symbols are included across all 90 non-dummy ASCII-compatible encodings. Ruby 3.0.7, 3.4.6,
4.0.10 and master each give **1,066,508 comparisons, zero differences**; JRuby 10.1.3 gives **1,064,756, zero**.
This deliberately excludes suffix object identity/frozen state/encoding, already accepted above as private
metadata. I found no ASCII-compatible public input that breaks the suggested guard. It is not an exhaustive
enumeration of all possible strings or a promise to support replacement of core/private methods or constants.

### Sentence and number checks

* **Opening and example:** the pinned 670 base, current 671 head and master's unchanged suffix helpers establish
  the comparison. Executed the exact draft's first Ruby block on base/head/fix using CRuby 3.0.7, 3.4.6, 4.0.10,
  master and JRuby 10.1.3. The name is bytes `93 BE 93 5F`, is not underscore-suffixed, and the block returns nil
  on base/fix, 1 on head. `respond_to?` is false/true/false; StrictKeyAccess raises KeyError/returns 1/raises
  KeyError. The final proposed expectation is false/true/false on these same runtimes, including JRuby.
* **Characters and other suffixes:** `check-draft-claims.rb` independently enumerates two-byte trail-suffix
  candidates across all 90 encodings and checks UTF-8 round trips. Windows-31J has 52 mapped characters ending
  in `5F`, Big5 89, GBK 117, supporting “Dozens” without confusing mapped characters with Ruby-valid sequences.
  Every named example round-trips and ends in `5F`: 点 `935F`, 雲 `895F`, 神 `905F`, ダ `835F`; 北 `A55F`, 起
  `B05F`, 于 `A45F`; 開 `E95F`, 確 `B45F`, 達 `DF5F`. The actual coordinator `trail_bytes.rb` and its retained
  full 2/3/4-byte output, the all-encoding sweep summaries and my matrices support the `?`, `!`, `=` and UTF-8
  sentence. I did not independently repeat the expensive exhaustive 3/4-byte enumeration.
* **Why the guard is valid:** `ascii_only?` makes the byte lookup sufficient for an all-ASCII name; otherwise
  `end_with?(suffix)` checks the character boundary before character slicing. The actual fix, rather than a
  reimplementation, passes the checks above. No unsupported encoding claim was added to the proposed review.
* **Duel source and pins:** independently fetched primary fork PRs 44–47 and Perf runs 46278194921,
  46278207313, 46278201877 and 46279406561. Their head/base pins and three completed attempts match the retained
  evidence. The A/A adds only `# probe`, not executable code. The head probe used `48fc669`, whose only library
  delta to the reviewed head is `prefix_method?`; the benchmarked helpers are identical and the benchmark suite
  does not call that method. The exact fix's source also matches my tested fix. This is source-equivalent
  benchmark evidence, not a new exact-head hosted run.
* **Duel numbers:** reran `duel_medians.py`; its complete output equals `duel/medians.md`. My independent
  `check-duel-text.py` checks the draft hash, 36 suffix-read A/A/head/fix/fixb job cells, raw logs, Ruby pin,
  verdicts and medians. In interpreter/YJIT/ZJIT order, head is **0.839/0.801/0.864**, the suggested fix
  **0.865/0.813/0.886**, plain `end_with?` **0.920/0.875/0.929**, with A/A **0.997/1.004/0.999**. All draft
  two-decimal values are supported. Plain `end_with?` gives back roughly 50%/37%/48% of the original savings;
  “about half” is a coarse cross-mode summary, not a claim of exactly 50% in every mode, and the ratios are given.
  Fresh downloads of the three fixb attempt-1 job logs equal the retained copies after ANSI-color removal; the
  initial byte comparison failed only on ANSI escapes. These are Duel CPU-time ratios, not wall time. No local
  timing was run or substituted, and no master-Ruby Duel result is claimed.
* **False explanation and regression:** read the actual added constant comment and current PR body; both make the
  byte invariant disproved above. The proposed public `respond_to?` assertion detects that exact bug without
  asserting private implementation. Its JRuby result is executed, not inferred from CRuby.
* **Tone and placement:** checked DECISIONS, Upstream etiquette and Nothing internal upstream. The invitation is
  real: dblock's `7257049644` asks for review. Type **Comment** answers that request without an unsolicited
  “Heads-up” preamble or a blocking-review posture. The text names one concrete defect, a small tested fix, its
  measured tradeoff and one regression. It contains no Lowrail/process/reviewer details, pings or pressure to
  merge. No wording change is required.

### Retention and replay of both tasks

The same evidence archive now includes the latest draft/README snapshots, coordinator-linked probe/results
used for the text check, my new scripts and raw outputs, fresh primary run/PR/log responses, and Git sources for
the actual A/A and measured fixes. It excludes toolchain/gem installations and exported source trees, which the
Git bundle reconstructs. The old independent record and corrected measurement attempts remain distinguishable.
`reproduce.sh` additionally reconstructs and checks the measured fix, executes the draft examples and validates
the retained Duel cells. This offline replay reruns correctness, not historical timing. No upstream or fork
state was modified; only this record and its evidence are delivered in Lowrail.

Ran that extended replay from a fresh archive extraction using Ruby 4.0.9. All six gates passed: identical-base
control, original guarded-fix public matrix, measured-fix ASCII-compatible public matrix, 1,066,508 all-encoding
helper comparisons, exact draft/Duel checks, and all 36 preserved allocation/JIT cells. The output is retained as
`reproduce-final-clean-output.txt`. This adds no fresh timing, hosted-CI or broad-suite claim.
