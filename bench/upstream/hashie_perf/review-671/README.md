# Review of hashie pull request 671 for Thomas (2026-11-29)

dblock asked on his pull request 671, "Find a Mash method's suffix from the last byte of its name": "Maybe @sferik
and @thomasklemm want to help review?" ([comment](https://github.com/hashie/hashie/pull/671#issuecomment-7257049644)).
The coordinator asked for a review for Thomas.

**Superseded, never posted (2026-11-30).** dblock merged 671 at `c6b53fa` on 2026-11-29 21:08 UTC, before the
review went out; on master it is `32fdb4f25f`, and both helpers read the suffix from the last byte with no boundary
check. No hashie release has it: the latest gem is 6.0.0 of 2026-11-11, and master is the unreleased 6.1.0. The
coordinator's call: don't post the draft, and turn the finding into a small fix pull request under "a clear PR before
a ticket". That is queue item HM6, recorded in [../suffix-boundary/](../suffix-boundary/). [draft.md](draft.md) stays
as the text both reviewers approved (`2da568d7…`); Thomas never approved it for posting.

What follows is the review as it stood on 2026-11-29.

**Nothing is posted.** It is someone else's pull request: Thomas approves the exact text below first.

**Result: one finding that should be fixed, with a two-line fix that keeps the gain.** In Shift_JIS, Big5 and GBK
names, the last byte of a character can be the byte of `_`, and the pull request then reads a suffix that is not
there. Astra found the same independently. The gain holds under YJIT and ZJIT.

## What was reviewed

* The head moved during the review. First `48fc669d450673fe29c0fd6f3e7d4a95ce53f4c9`; since 15:25 UTC
  `c6b53fa7f15ad38beb053f3b8d6b00dc1fed5cb9`, after michaelherold's review comments. The only difference is that
  `prefix_method?` is back to master's line and its spec expectation is gone
  ([probes/head-48fc669-to-c6b53fa.patch](probes/head-48fc669-to-c6b53fa.patch)). dblock also took the Duel table
  out of the body and opened 673 to deprecate `prefix_method?`.
* It is stacked on his 670 (`71943821c8`, changes only `IndifferentAccess`) and 669 (`4bb01d7e32`, benchmarks), on
  master `063017ff3b`. The change itself is 670 to 671: [probes/head-c6b53fa.patch](probes/head-c6b53fa.patch).
* `_method_suffix` and `_method_name_and_suffix` did `end_with?(*ALLOWED_SUFFIXES)` and copied `name[-1]`. They now
  look up `name.getbyte(-1)` in a private frozen Hash, `SUFFIXES_BY_BYTE`, and return the shared frozen String from
  `ALLOWED_SUFFIXES`. Their callers: `method_missing`, `respond_to_missing?`, `_log_collision?` (every write),
  StrictKeyAccess and DefineAccessors.

Trees in the file names below: `670` is the base, `671` is `48fc669`, `671b` is `c6b53fa`, and three fixes on
`c6b53fa`'s library: `671a` (`end_with?`), `671c` (`ascii_only?` or `end_with?`) and `671d` (`end_with?` for `_`
only). `671` and `671b` have the same two helpers; they differ in `prefix_method?` only, which nothing calls.

## Finding: the byte of `_` ends characters in Shift_JIS, Big5 and GBK

The code comment and the body say "no byte of a character longer than one byte is ASCII". That holds for UTF-8 and
EUC, not for every encoding Ruby has. In 13 of Ruby's 90 ASCII-compatible encodings a two-byte character can end in
`0x5F`, the byte of `_`: 60 two-byte sequences in Shift_JIS and Windows-31J (点, 雲, 神, ダ), 94 in Big5 (北, 起, 于)
and 126 in GBK and GB18030 (開, 確, 達). Those count what Ruby accepts as one character; with a Unicode mapping it is
37 in Shift_JIS, 52 in Windows-31J, 89 in Big5, 117 in GBK and 126 in GB18030 (Astra's note). `end_with?` checks the
character boundary; `getbyte(-1)` does not.

```ruby
name = '得点'.encode('Windows-31J') # "score"; 点 is the bytes 93 5F
mash = Hashie::Mash.new('得'.encode('Windows-31J') => 1)
name.end_with?('_')    # => false
mash.respond_to?(name) # => false on master and 670, true on 671
mash.public_send(name) # => nil on master and 670, 1 on 671 (the `_` reader for 得)
```

* With StrictKeyAccess the call returns an empty Mash where the base raises `KeyError`. DefineAccessors defines the
  wrong reader. Astra adds: a class with a real method of that name loses the collision warning on assignment.
* Writes with `[]=` and reads with `[]` give the same results; only the method-call paths, `respond_to?` and the
  two extensions change.
* `?`, `!` and `=` are not affected. [probes/trail_bytes.rb](probes/trail_bytes.rb) checked every 2-, 3- and 4-byte
  sequence ending in one of the four suffix bytes in each ASCII-compatible encoding of Ruby 4.0.10
  ([out/trail-bytes.txt](out/trail-bytes.txt)): only `0x5F` ends a longer character, in those 13 encodings; none in
  the other 77 (UTF-8, EUC-JP, EUC-KR, CP949, GB2312 and every single-byte encoding among them).
* [out/repro.txt](out/repro.txt): the repro on Ruby 3.0.7, 3.4.7, 4.0.10, master `0d399335b7` and JRuby 10.1.3.0,
  for the base, the head and the three fixes.

How much it matters: only to applications that keep Shift_JIS, Big5 or GBK Strings and use them as method names
or ask `respond_to?`, which is rare next to UTF-8. But it is a silent wrong answer in a library with 500 million
downloads, the stated reason for the change is false for these encodings, and the fix is cheap.

## Differential probe

[probes/sweep.rb](probes/sweep.rb) calls both helpers and the public paths (`prefix_method?`, `respond_to?`, calls
without and with an argument, `[]=` with the collision log, StrictKeyAccess, DefineAccessors, KeepOriginalKeys) on
names in each of Ruby's 94 non-dummy encodings: every 1- and 2-byte sequence ending in a suffix byte, 4-byte ones
for UTF-32, a stem plus each, invalid sequences and a curated list (empty, only a suffix, two suffixes, CJK, NUL,
names of built-in methods), as String and as Symbol where Ruby can intern it. It prints one row per call: 5.77
million rows on CRuby, 5.63 million on JRuby. [probes/classify.py](probes/classify.py) compares two trees.

| Compared with 670 | Rows that differ in behaviour | Where |
|---|---:|---|
| `671b` (the head), Ruby 4.0.10 and master | 442,170 | 43,282 in the 13 encodings above, 120 to 252 names each; the rest in UTF-16 and UTF-32 |
| `671b`, Ruby 3.0.7 and 3.4.7 | 442,183 and 442,188 | the same; Big5-UAO has a few more rows |
| `671a`, `671c` (fixes), Ruby 4.0.10; `671c` also 3.0.7, 3.4.7, master | 101,280 | UTF-16 and UTF-32 only |
| `671d` (fix), Ruby 4.0.10 | 324,748 | UTF-16 and UTF-32 only |
| `671b`, JRuby 10.1.3.0 | 229,844 | 4,640 in the 13 encodings (the helpers' results), the rest in UTF-16 and UTF-32 |
| `671a`, `671c`, JRuby 10.1.3.0 | 73,280 | UTF-16 and UTF-32 only |

In UTF-8, US-ASCII, binary and the other 74 ASCII-compatible encodings, no row differs, on any of these Rubies:
empty names, names that are only a suffix, invalid byte sequences, Symbols, Strings and other objects with `to_s`
included. Summaries and the differing rows outside UTF-16/32 are in [out/sweep/](out/sweep/); the full row files
are 375 MB each and not committed ([out/sweep/sha256.txt](out/sweep/sha256.txt) has their hashes and row counts).

On JRuby the public paths already answer differently for some of these names on the base, because JRuby interns a
String made with `force_encoding` as a binary Symbol; the helpers' own results differ as on CRuby, and the repro
(made with `encode`) differs on the public paths too.

Other differences, none of which I would raise as a problem:

* **UTF-16 and UTF-32.** On master and 670 every call that reaches the helpers with such a name raises
  `Encoding::CompatibilityError`, even `mash['a'.encode('UTF-16LE')] = 1`. On 671 most no longer raise, and a
  big-endian name whose last byte is a suffix byte is read as suffixed. With `671a` or `671c` those raise as before
  and the others do not raise. Only keeping `end_with?(*ALLOWED_SUFFIXES)` keeps every old error (Astra's fix).
* **The suffix is one shared frozen UTF-8 String** where it was a new mutable String in the name's encoding
  ([out/constants-4.0.10-c6b53fa.txt](out/constants-4.0.10-c6b53fa.txt), the "meta" rows of the sweep). hashie's
  callers only compare it. GitHub code search finds no caller of `_method_name_and_suffix` or `_method_suffix`
  outside copies of hashie.
* **`ALLOWED_SUFFIXES` replaced after load** (`remove_const` and `const_set`): master follows the new Array, 671
  keeps the table built at load. A subclass's own `ALLOWED_SUFFIXES` is ignored on both. Code search finds nobody
  doing either.
* **Ractors:** `SUFFIXES_BY_BYTE` is shareable and the suffix methods work in a Ractor, as on the base.
* Suite on Ruby 4.0.10: 1,093 examples, 0 failures on `48fc669` and on the `end_with?` fix; rubocop clean on the
  two changed files. The pull request's own CI passed on 3.0 to 4.0 and JRuby.

## Fixes

| Fix | Change in both helpers | Exact in the 90 ASCII-compatible encodings |
|---|---|---|
| `671c`, [probes/fix-ascii_only-or-end_with.patch](probes/fix-ascii_only-or-end_with.patch) | `suffix && (name.ascii_only? \|\| name.end_with?(suffix))` | yes (CRuby 3.0.7, 3.4.7, 4.0.10, master, JRuby 10.1.3.0) |
| `671a`, [probes/fix-end_with.patch](probes/fix-end_with.patch) | `suffix && name.end_with?(suffix)` | yes (CRuby 4.0.10, JRuby 10.1.3.0) |
| `671d`, [probes/fix-end_with-for-underscore.patch](probes/fix-end_with-for-underscore.patch) | `suffix && (suffix != '_' \|\| name.end_with?(suffix))` | yes (CRuby 4.0.10) |
| Astra's | keep `end_with?(*ALLOWED_SUFFIXES)`, then take the suffix from the table | yes, UTF-16/32 errors too; keeps the object saving only |

`671c` is the one to suggest: an ASCII name needs no boundary check, any other name gets `end_with?`, and it does
not rest on a list of encodings. It costs almost nothing (next section). `671a` is the shortest but gives back about
half the gain on suffixed names. `671d` rests on the enumeration above and is no faster than `671c`.

## Does the gain hold under YJIT and ZJIT? Yes.

**Duel on GitHub's runners, Ruby 4.0.10, fork pull requests against 670** (so 670's own gain is not in the
numbers), three attempts per probe and an A/A probe. CPU ratio to 670, median and range:
[duel/medians.md](duel/medians.md), every benchmark and attempt in [duel/table.md](duel/table.md), summaries per
job under `duel/`, logs in `duel/logs.tar.gz`, probes in [duel/fork-state.txt](duel/fork-state.txt).

| Benchmark | JIT | A/A | 671 | `671c` | `671a` |
|---|---|---:|---:|---:|---:|
| Mash: read keys with suffixes (13 → 10 objects) | interpreter | 0.997 | 0.839 | 0.865 | 0.920 |
| | YJIT | 1.004 | 0.801 | 0.813 | 0.875 |
| | ZJIT | 0.999 | 0.864 | 0.886 | 0.929 |
| Mash: write new keys as methods (4 → 3) | interpreter | 0.999 | 0.793 | 0.810 | 0.868 |
| | YJIT | 0.997 | 0.789 | 0.813 | 0.858 |
| | ZJIT | 1.001 | 0.816 | 0.833 | 0.835 |
| Mash: respond_to? a key, a suffix and a missing name (1 → 0) | interpreter | 1.000 | 0.831 | 0.836 | 0.857 |
| | YJIT | 0.995 | 0.824 | 0.860 | 0.936 |
| | ZJIT | 1.003 | 0.790 | 0.821 | 0.873 |
| Mash.new: a nested JSON response (same objects) | interpreter | 0.998 | 0.898 | 0.894 | 0.901 |
| | YJIT | 0.996 | 0.914 | 0.914 | 0.932 |
| | ZJIT | 0.998 | 0.884 | 0.890 | 0.876 |

* No run regressed. The 9 A/A jobs had no unsettled verdict; the YJIT jobs had 5 unsettled verdicts in 2 of 12
  probe jobs (`Mash#to_hash`, `to_json`, `[]` and dig), which the change does not touch and which move between
  probes, and ZJIT one.
* YJIT's attempts spread more than the others' (for `Mash.new`, 0.841 to 0.914 on the same commit), so read its
  medians to about ±0.04.
* The probe for 671 was `48fc669`; `c6b53fa` has the same helpers and `prefix_method?` is on no benchmarked path.
* The pull request's own Duel comments compare with master, so they include 670. 670 touches only
  `IndifferentAccess`, which Mash does not use, and their Mash rows agree with the table (suffix reads 0.861, 0.783
  and 0.860 for interpreter, YJIT and ZJIT on `48fc669`).

So the round-2 worry does not apply: this is not only a workaround for how a JIT compiles a splat call. The
interpreter gains as much, and each suffix read allocates one String less on every Ruby.

**ZJIT counters** ([probes/zjit_stats.rb](probes/zjit_stats.rb), 200,000 rounds,
[out/zjit-stats-summary.txt](out/zjit-stats-summary.txt)):

* On master `0d399335b7`, 671 removes the splat fallback: dynamic sends fall from 18 to 8 a round, with no side
  exits before or after (95 and 85 in total).
* On 4.0.10, 671 removes the 6 `caller_splat` fallbacks a round but adds 6 side exits a round,
  `guard_greater_eq_failure`: ZJIT 4.0 leaves compiled code on every `getbyte(-1)`
  ([probes/zjit_getbyte.rb](probes/zjit_getbyte.rb), [out/zjit-getbyte.txt](out/zjit-getbyte.txt): 999,971 exits
  in a million calls; `getbyte(bytesize - 1)` has none; master has none for either). Duel's ZJIT job runs 4.0 and
  still measures the gain, and master is fixed, so there is nothing to suggest or report.

**Local readings** (this orb, 8 shared CPUs, no A/A, so not claims):
[out/local-bench.md](out/local-bench.md) has objects and CPU time for 670, `48fc669` and `671a` under the
interpreter, YJIT and ZJIT on 4.0.10 and master. Objects: suffix reads 13 → 10, a new key as a method 5 → 4, an
overwrite 5 → 4 (4 → 3 on master), `respond_to?` 1 → 0, a suffixed read with StrictKeyAccess 8 → 6, the same under
every JIT and with the fix. On ZJIT master the head's time is 0.72 to 0.85 of the base's on those bodies.

## A maintainer's read

* **Shape:** small and in the file's style. `SUFFIXES_BY_BYTE` says what it is, is private and frozen with frozen
  values. Two helpers doing the same one-line lookup is fine; michaelherold asked for one method and dblock answered
  with a measured cost of the extra call.
* **Comment:** its third line is false as written (above). With the fix it would say that the last byte is enough
  for an ASCII name.
* **Specs:** the two new examples use UTF-8 CJK names and pass on master too, as the body says. They do not cover
  an encoding where the byte rule fails. `expect(described_class.new.respond_to?("\u5F97\u70B9".encode('Windows-31J'))).to be(false)`
  fails on the head and passes on the base and with each fix, run as a spec on Ruby 4.0.10
  ([probes/win31j_spec.rb](probes/win31j_spec.rb)); on JRuby 10.1.3.0 the repro shows the same answers, the spec
  itself did not run there.
* **CHANGELOG:** one line in the right place, matching the title.
* **Body:** Astra notes that a write reads the suffix once, not twice, unless the key itself has a suffix. Not worth
  a review comment.

## Reviewers

* **Astra** (`T-01a22631-74dc-7570-9aeb-54fb782fa174`), independent pass without this record: **request changes** on
  `c6b53fa`, the same finding with its own repro (`"x\x83\x5f"` in Windows-31J reads the key `x`), on CRuby 3.0.7 to
  master and JRuby 10.1.0.0 and 10.1.3.0. Record: [astra.md](astra.md).
* **thermos-sol** (`T-01a22631-66d1-7451-818c-5ab703764ee5`), independent pass: **request changes** on `c6b53fa`,
  the same finding with its own repro (`"stem\x81_"` in Windows-31J reads the key `stem`), on CRuby 3.0 to master and
  JRuby 10.1.3. Its own check of the suggested fix: no difference from the base in 1,066,508 comparisons per Ruby
  over the 90 ASCII-compatible encodings (3.0.7, 3.4.6, 4.0.10, master; 1,064,756 on JRuby). Record:
  [thermos-sol.md](thermos-sol.md).
* **Both approved the draft's exact text**, SHA-256 `2da568d7d51ed8669dbc011fc27d2c0fe6a30ddca6aae3be4f1d117365f9fea7`,
  unchanged, as a review of type "Comment" on `c6b53fa`: Astra in astra.md (Draft text), thermos-sol in
  thermos-sol.md (Exact draft audit). Astra first approved `2697e71c…` and noted that its character counts were of
  byte sequences Ruby accepts, not of mapped characters; the text then lost the counts and both approved that
  version. Both approve the text, not the pull request's head. Thomas has not approved it yet; nothing is posted.

## Draft review text (not posted)

See [draft.md](draft.md). Thomas approves the exact text; both reviewers check it against this record first.

The coordinator decided on 2026-11-29: the draft suggests the `ascii_only?` or `end_with?(suffix)` fix because it is
measured, has no paragraph on UTF-16 and UTF-32, and goes as a review of type "Comment".

## Not done

* No Duel run on Ruby master (Duel's jobs run 4.0); master has counters and local readings only.
* The fixes' sweeps did not run on every Ruby (table above); `671c` ran on all five.
* No Callgrind run: the Duel interpreter job and the object counts answer the question.
* JRuby: sweep and repro on 10.1.3.0 only; hashie's suite on JRuby is the pull request's CI.
