# Astra HM6 review — changes on all three heads

2026-11-30, thread `T-01a22631-74dc-7570-9aeb-54fb782fa174`. Reviewed the title/body from Lowrail `af747aab`, saved as `reviewed-title-body.md` (SHA-256 `1fa791cce3b8610ca0869d3d001d1d8af6c1addded3417a09cb11e99946fc0b4`, bytes after the closing front-matter rule). No upstream writes, settings changes, other threads or subagents.

| Head | CHANGELOG number | Verdict |
|---|---:|---|
| `83aa1ae250fe022160782753197f053b39a7139f` | 674 | **changes** |
| `5717557285aa409d9eb13ac754cfbf3815a3fb37` | 675 | **changes** |
| `ddfe16df1a3d569c35ec2073de37195f182472e3` | 676 | **changes** |

Fetched all three fork branches directly. Each has sole parent `32fdb4f25f98ec1645ff33bec5058093bba2008b`, the same commit message, and identical files except the CHANGELOG entry/link number. All require the same two corrections below. Any later approval remains conditional on the selected number being next free at opening. The live upstream read found no open PRs and latest public number 673, so 674 was next expected; this cannot reserve it.

## Must fix: replace the three-line code comment

“The last byte of an ASCII name is its suffix” is false for an ordinary unsuffixed name: `Hashie::Mash.new.send(:_method_suffix, 'plain')` returns nil. The first sentence also restates the table, and three lines violate DECISIONS' one-short-why-line rule. Keep the character-boundary explanation, not the restatement:

```diff
-    # Each allowed suffix by its byte. The last byte of an ASCII name is
-    # its suffix. Other names need `end_with?`, as a character of two bytes
-    # can end in the byte of `_` in Shift_JIS, Big5 and GBK.
+    # A multibyte character can end in the byte of `_` without being a suffix.
```

The one line explains why a byte-table hit alone is insufficient. No algorithm change is requested.

## Must fix: include Duel's retry measurements in the cost ranges

The kept summaries contain the relevant readings, but their lines are reordered. `probes/duel_summary.py` takes the first matching line with `setdefault`, not the first chronological measurement or all measurements. In particular:

* YJIT attempt 2 starts at **1.058**, then 1.056, 1.052, 1.050, 1.052 and 1.053. Its summary starts with 1.050 and the generated table takes that. The interpreter/YJIT range across recorded measurements is **1.030–1.058**, rounding to **3–6%**, not 3–5%.
* ZJIT attempt 1 reads **1.062, 1.075, 1.071, 1.068**. Attempt 2 reads 1.062, 1.072, 1.073, 1.065; attempt 3 reads 1.044. The full range is **1.044–1.075**, rounding to **4–8%**, not 4–7%.
* All 27 readings for the three other highlighted suffix-call benchmarks are **1.012–1.040**. All six ZJIT A/A `respond_to?` readings are **1.008–1.042**. Those body ranges are supported.

Downloaded the primary YJIT-attempt-2 and ZJIT-attempt-1 job logs with `gh api`; their complete measurement-line lists match the retained raw logs exactly. The primary job APIs confirm ZJIT **failure, failure, success**, with interpreter and YJIT success in all three attempts. This is not evidence to dismiss the regression as noise: the repeated failed measurements have intervals wholly above the configured 1.05 limit. The A/A spread is useful context, not a subtraction from the candidate's cost.

Replace the entire final body paragraph with:

> The check has a small cost. In Duel on Ruby 4.0 against master, `respond_to?` measured 3 to 6% more CPU under the interpreter and YJIT, and the three other suffix-call benchmarks 1 to 4%. These benchmarks were faster than before #671 in the earlier comparison. Under ZJIT `respond_to?` measured 4 to 8% more, versus 1 to 4% on identical code. The ZJIT job failed in two of three attempts.

In `impact`, replace `1.050 to 1.053` with `1.050 to 1.058`, and `1.044 to 1.071` with `1.044 to 1.075`. Correct the corresponding ranges in the record. In particular, “first CPU ratio” does not describe the current summary table. I have not edited the body, impact or coordinator's record.

## Runtime: no new in-scope behavioral failure found

The source review and independent checks support the guard for ordinary ASCII-compatible method names. The code converts the name once, checks a candidate byte, and asks Ruby about its character boundary only when necessary. It retains the post-671 table and shared suffix Strings. I accept the expressly limited scope: preserving pre-671 UTF-16/32 error behavior is not required for this fix. Those differences remain real, rather than being represented as full equivalence.

Checks executed against the exact candidate, immediate master, pre-671 `91e260185af189a8983229095bef4644a4087624`, and tag `v6.0.0`:

* Ruby **4.0.9**, independent encoding probe: **185,400 names in all 90 ASCII-compatible encodings**, every possible leading byte followed by each suffix byte, with and without a stem; empty, suffix-only, repeated suffix, NUL and invalid sequences; frozen inputs. Both private helpers' byte-level results/errors compared. Master differs in **2,164** cases across the 13 affected encoding variants; candidate and 6.0.0 each differ in **zero**. This intentionally does not equate suffix encoding, identity or frozen metadata.
* Existing independent public matrix rerun against the new exact trees: **1,839 records** each on Ruby **3.0.7**, **4.0.9** and **4.1.0dev b557a36bdd**; **1,739** on **JRuby 10.1.3.0 / Java 21.0.13.1**. Candidate has **zero public-field differences outside UTF-16/32** on all four; 240 differing records within UTF-16/32 on each. On Ruby 4.0.9, unfixed master has 140 differing public records outside UTF-16/32, while 6.0.0 matches the pre-671 base. Compared results, exceptions/messages, dispatch effects and stored-key reads across Mash, StrictKeyAccess, DefineAccessors, KeepOriginalKeys, a subclass with its own suffix constant, frozen/mutable receivers and String/Symbol arguments.
* Fresh boundary probes on Ruby 4.0.9 and JRuby: the exact body example, frozen/shared input preservation, collision warning for a real method, inherited private-helper overrides, subclass-local `ALLOWED_SUFFIXES`, String subclasses through `public_send`/`respond_to?`, public/private duck `to_s`, and a fiber suspended during conversion. The normal public outcomes match base. Warmed-library Ractor call also works on CRuby; JRuby has no Ractor coverage.
* Recorded boundaries, not new blockers: directly invoking the private helper on an instrumented String changes calls from `end_with?` to `ascii_only?`; replacing Mash's constant after load remains incompatible with the table introduced by 671. Subclass-local constants do not change lexical lookup. Private suffix Strings remain shared/frozen with changed encoding, as in 671. These are not claims of equivalence for arbitrary private overrides or unsupported constant replacement.
* Candidate's actual Mash and Mash-extension specs on Ruby 4.0.9: **258 examples, 0 failures** with candidate and with the pre-671 library; **258 examples, 1 failure** with master, precisely the new Windows-31J assertion (`expected false, got true`). The library was preloaded and its source path asserted, because `.rspec` adds `lib` and otherwise makes a baseline run accidentally load the candidate. The fixture-byte assertion proves the input exercises the boundary; it does not assert a production implementation detail.

## Other text, release and evidence checks

* The title, example, commit message and CHANGELOG accurately describe the demonstrated regression and restoration. The example's bytes are 93 5F for 点; master returns true/"key", base, release and candidate false/nil. The commit message is identical across the three heads; Thomas is author/committer. The number/link is the only spare-head difference.
* GitHub's merged PR response identifies 671's merge as `32fdb4f25f98ec1645ff33bec5058093bba2008b` on 2026-11-29. RubyGems reports latest 6.0.0, and master declares 6.1.0. “This would be good to have before 6.1.0” is a neutral release rationale, not a demand or criticism of dblock. No replacement needed.
* `.spellcheck.txt` is configured as a dictionary by `.rubocop.yml`; `gbk` is a real encoding name now used in the CHANGELOG/comment and is inserted in alphabetical order. No unrelated word or behavior change.
* The numerical exception for this correctness PR is justified by the known red Perf jobs and explicitly authorized decision. Opening despite those failures is a tradeoff to disclose, not a correctness-review blocker. Seven measured variants do not establish that no cheaper exact implementation can exist; none of the seven passed all three modes in every recorded attempt. No new optimization or fork benchmark was attempted here.
* The earlier `671c` readings support the limited historical faster-than-before statement. Its baseline's Mash code differs from `91e2601` only in `prefix_method?` deprecation/logging, which these four benchmarks do not call. Do not present the historical comparison as a fresh paired measurement against 91e2601. The body cites no outside project requiring an additional relevance check.
* Primary CI run 46371762826 reports success on exact candidate 83aa1ae250. This pass independently ran the targeted specs, not the entire suite, docs or lint matrix. `git diff --check` passes. I did not rerun the coordinator's multi-million-row sweep, perform reload/thread stress, measure new performance, or run the complete RSpec suite on JRuby.

## Reproduction and kept files

`probes.tar.gz` contains the independent scripts and raw outputs. Trees were obtained with `git fetch` and `git archive` from the exact fork heads, upstream master/parent and release tag, without fork writes. `encoding_probe.rb`, `probe.rb` and `boundaries.rb` run with `ruby -I TREE/lib SCRIPT`. `compare.py OUT` and `public_compare.py` compare the retained results; `check_measurements.py` reads the existing `duel/logs.tar.gz` extracted under `duel-logs` and includes every retry. Public-matrix probe.rb is the independently written probe from the previous review, rerun rather than trusting the previous verdict. Ruby binaries and trees are not duplicated in the archive.

`head.patch`, spare-head deltas, commit objects, live GitHub responses and the two primary logs are kept here. The existing shared Duel archive retains all other raw measurement logs, including A/A and rejected variants. Preliminary attempts using a missing mise Ruby 3.0.7 executable and the wrong RSpec load path are not counted as verification; the completed outputs identify the actual pins and exact library paths.

## Confirmation of corrected heads — approve (2026-11-30)

**Approve** `23d9a8e7cfc025bbaa2c70e5bacb4000770bf144` (674), **approve** `9901e3b9a9d103a227283757626804308de66a53` (675), and **approve** `27c267292cf36e1ae409e872b264ac4ab1de0d0f` (676), each conditional on its own number being next free at opening. No remaining findings. This approves the exact title/body at Lowrail `f71f5e6a`: SHA-256 **`eccdd9b263d4ffb5f799dc04776f67e623cc7c4ee944a63f85d029224b4d9a70`** over the bytes after the closing front-matter rule, saved as `confirmed-title-body.md`.

`confirm.py` verifies each fetched branch's exact SHA, unchanged parent `32fdb4f25f98ec1645ff33bec5058093bba2008b`, author/date and commit message. Each old-to-new diff is exclusively the three-line comment becoming ``# A character longer than one byte can end in the byte of `_` without being a suffix.`` This is an accurate one-line reason for the check; I do not insist on “multibyte” or a dictionary addition. Runtime code, specs, CHANGELOG and dictionary are unchanged from the previous pass; the three number options still differ only in the CHANGELOG number/link.

The title/body changed only by the exact replacement final paragraph from my first pass. Both impact ranges are corrected. Re-running `python3 -I probes/duel_summary.py duel` reproduces `duel/summary.md` byte for byte: it now reads chronological logs and includes retry ranges/counts, including YJIT 1.050–1.058 over six measurements and ZJIT 1.062–1.075 over four in attempt 1. Both must-fixes are closed.

Fresh targeted specs on 23d9a8e7cf, Ruby 4.0.9: **258 examples, 0 failures** (`confirmation-specs.txt`). All three exact-head CI runs completed successfully: **46380977366**, **46380977192**, **46380977215**, each with **12 successful jobs**, including CRuby, JRuby, lint and documentation. Primary responses are `confirmation-run-*.json` and `confirmation-jobs-*.json`. This does not claim new green Perf runs: the previously measured ZJIT failures remain disclosed and accepted. No new differential sweep or benchmark was needed for the comment-only source delta; previous coverage and limitations remain in force.

The fresh upstream ref read still has master at 32fdb4f25f and the latest public issue/PR number at 673, making 674 next expected at this read, not reserved. Verification output/diffs are `confirmation.txt` and `confirmation-674.patch` through `confirmation-676.patch`. No body/state/head edits or upstream writes were made in this confirmation.
