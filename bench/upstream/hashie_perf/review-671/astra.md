# Astra review of hashie pull request 671

**Request changes on `c6b53fa7f15ad38beb053f3b8d6b00dc1fed5cb9`.** Reviewed independently in `T-01a22631-74dc-7570-9aeb-54fb782fa174` on 2026-11-29, against immediate base `71943821c8169ffc8aee46a4850ce082ec6177d9`. No GitHub comment, review, reaction, fork push or settings change was made. The coordinator's review was not read. Scripts, exact source snapshots and raw results are in [astra/evidence.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_perf/review-671/astra/evidence.tar.gz).

## A valid encoded name can read the wrong key

The last-byte test ignores character boundaries. A valid Windows-31J character can end in `0x5f`, which is also the byte for `_`. This is not an override or a private-helper-only difference: `public_send`, `respond_to?`, StrictKeyAccess, DefineAccessors and collision warnings change. It also reproduces with the tested Shift_JIS, Big5 and GBK-family inputs. This is a correctness blocker for users retaining those encodings, even though ordinary UTF-8 names work.

Run from either checkout with `ruby -Ilib -rhashie`:

```ruby
name = "x\x83\x5f".b.force_encoding('Windows-31J')
p [name.valid_encoding?, name[-1].bytes, name.end_with?('_')]
mash = Hashie::Mash.new('x' => 73)
p [mash.respond_to?(name), mash.public_send(name)]
```

The first line prints `[true, [131, 95], false]` on both. Base prints `[false, nil]`; current head prints `[true, 73]`. The head removes a whole character and treats the name as `x_`. With StrictKeyAccess and no keys, base raises `KeyError`, while head returns an empty StrictMash. With DefineAccessors and the exact name stored as a key with value `83`, base returns `83`, while head returns `nil`. A class defining a real method with this name loses the collision warning when assigning that key (`boundaries.rb`).

`repro.rb` demonstrates these outcomes on CRuby 3.0.7, 3.1.7, 3.2.11, 3.3.14, 3.4.13, 4.0.9 and master `b557a36bdd`, and JRuby 10.1.0.0 and 10.1.3.0 on Temurin 21.0.13.1. The latest JRuby run is the focused repro, not the full differential matrix.

**Smallest fix:** retain `end_with?(*ALLOWED_SUFFIXES)` to decide whether the name has a suffix in both helpers; only then return the shared frozen suffix from `SUFFIXES_BY_BYTE`. Leave `prefix_method?` as it is on current head. This preserves the String allocation saving without assuming a byte is a complete character. `guard.rb` exercises that fix without editing the candidate: all public-result fields in the differential matrix match base on the seven CRuby pins and JRuby 10.1.0.0. That does not certify arbitrary private-helper overrides or replacement of `ALLOWED_SUFFIXES` (see below), and the guarded form needs fresh timing measurements.

The same issue also removes encoding errors for some UTF-16/32 or malformed names. For example, `Hashie::Mash.new.public_send('x'.encode('UTF-16BE'))` raises `Encoding::CompatibilityError` on base but returns nil on head in the CRuby probes. Returning to the original encoding-aware match preserves those errors too; merely rejecting a candidate byte after it is found does not cover all old errors.

## Scope, execution and exactness

Fetched both exact heads and the immediate base from `hashie/hashie`, rather than reviewing master-to-head. Primary upstream master `063017ff3b5c49c126d0038ef8b663729385a42c` to the immediate base also includes the benchmark additions and IndifferentAccess change; those are not changes introduced by this PR. The initial review used `48fc669d450673fe29c0fd6f3e7d4a95ce53f4c9`. `update.diff` confirms the only subsequent changes were restoring `prefix_method?` and deleting its new spec assertion. Results with `current` or `final-` in their names and the version-prefixed `*-guard.json` use `c6b53fa`. Results named for `head`, the unversioned `guard.json`/`guard-public-diff.json`, initial `4.0.9-diff.json`/`4.0.9-public-diff.json`, `alloc-*.txt` and `change.diff` are the initial head. The final runner re-ran the important probes and measurements on the current head. `pr-final.json` confirms it remained the remote head at the final check.

`probe.rb` emits 1,839 records per CRuby pin and 1,739 on JRuby 10.1.0.0 (the engines accept different Symbol inputs). Each ordinary matrix record compares both helpers, `prefix_method?`, `respond_to?`, method dispatch plus resulting Hash state, and an exact stored-key read. Inputs include String/Symbol names, empty names, every suffix alone and after a name, repeated suffixes, UTF-8 CJK, invalid UTF-8, UTF-16/32, Windows-31J, Shift_JIS, Big5, GBK, GB18030, EUC-JP, ISO-8859-1, binary and US-ASCII. Receivers include Mash, StrictKeyAccess, DefineAccessors, KeepOriginalKeys and a subclass defining its own `ALLOWED_SUFFIXES`, frozen and mutable. This is a bounded differential matrix, not an exhaustive encoding proof. The probe records bytes and encodings rather than attempting to serialize invalid text as UTF-8.

Additional checks in `boundaries.rb` and the matrix:

* Singleton methods, a String subclass returning itself from `to_s`, `extend`, prepend and duck/private conversion methods. Current `prefix_method?` still calls `to_s` once and `end_with?`; the original head called `getbyte` instead. Direct private helpers now invoke `getbyte` rather than `end_with?`/`[]`; private overrides are not claimed equivalent.
* A fiber suspended inside conversion sees the intervening key deletion on both versions. The conversion call count stays one. Mutable sliced names still reach public default procs: a DefineAccessors default that uppercases and stores its key succeeds with identical state on both.
* The returned private suffix changes identity, freezing and encoding: repeated `:x?`/`:y?` calls return separate mutable US-ASCII Strings on base, one frozen UTF-8 String on head. Read every in-tree consumer: none mutates, exposes or uses the suffix as a key; they branch or compare it. The name, which is exposed to user defaults, remains mutable. This is not a second public-API blocker.
* A subclass's own `ALLOWED_SUFFIXES` does not affect the lexically resolved constant on either version. Replacing **Mash's** constant after load changes base behavior but leaves the new table stale. No documented configuration hook was found for replacing it; this unsupported monkey-patch boundary is recorded, not promoted to the public encoding finding.
* The new table is private and Ractor-shareable. A warmed-library Ractor can call the helper, `respond_to?` and a query on both versions; only the private suffix's String metadata changes. JRuby has no Ractor coverage. No cold non-main-Ractor autoload or multithreaded reload stress was performed.

The tests exercise every direct in-tree helper consumer, with `_log_collision?` also checked by the separate warning test. The guard yields **zero public-result differences** in the exercised matrix; it intentionally still shares the frozen suffix. Exceptions and messages, frozen receivers and resulting Hash state were compared. `ALLOWED_SUFFIXES` replacement occurs after the ordinary matrix and is reported separately.

## The allocation saving remains with both JITs

`allocations.rb` warms each operation 30,000 times and counts `GC.stat(:total_allocated_objects)` around 100,000 calls with GC disabled. `run-final.sh` runs base/current/base separately on one Ruby pin per comparison. **Every final A/A object count matches exactly.** Each cell below is base → current objects per call; all three modes on each pin returned the same counts.

| Operation | Ruby 4.0.9 interpreter / YJIT / ZJIT | Ruby master b557a36bdd interpreter / YJIT / ZJIT |
| --- | --- | --- |
| `_method_suffix(:x?)` | 1.00001 → 0.00001 | 1.00001 → 0.00001 |
| `_method_name_and_suffix(:x?)` | 3 → 2 | 3 → 2 |
| `respond_to?(:missing?)` | 1 → 0 | 1 → 0 |
| `m.x?` | 4 → 3 | 4 → 3 |
| `m.x = 2` (existing key) | 5 → 4 | 4 → 3 |
| `m.missing` | 3 → 3 | 2 → 2 |
| `prefix_method?(:x?)` | 2 → 2 | 1 → 1 |

The first row includes one measurement-overhead object per process, equally on both sides. Full Ruby versions are in `out/*-version.txt`; master is the 2026-11-28 daily ruby-dev-builder snapshot, not a claim to have tested every newer master commit. The system's mise 4.0.9 lacked ZJIT; final 4.0.9 runs use the official ruby-builder Ubuntu 22.04 binary of the same Ruby revision, with ZJIT present. `--zjit-stats` runs are retained separately for base/current/control; they show compiled execution, not a timing result. An initial multi-version mise install stalled after installing 3.2.11, 3.3.14 and 3.4.13; prebuilt binaries supplied the remaining test pins. No incomplete install is counted as tested.

Read the round-2 held literal-suffix lead in `bench/upstream/hashie_perf/round2/README.md`. This candidate additionally avoids copying the suffix: the one-object reduction persists on master and both JITs, rather than being solely a splat-compilation workaround. I did not collect local wall-time claims, machine-instruction counts, or independent hosted Duel runs. The primary Duel comments for both reviewed heads compare against master, so they include the stacked IndifferentAccess change and cannot establish this PR's isolated timing gain. The coordinator owns the isolated Duel comparison; I did not duplicate it or read its result. Allocation savings are not evidence that every workload is faster.

## Code, tests and prose

* `ruby -Ilib …/rspec spec/hashie/mash_spec.rb spec/hashie/extensions/mash`: base **254 examples, 0 failures**; both reviewed heads **256 examples, 0 failures** on Ruby 4.0.9. The two new examples also pass unchanged while loading the base library. They cover UTF-8 CJK operations and an exact bracket read, not a multibyte character ending in an ASCII-valued byte. Add the Windows-31J missing/exact-key behavior above as a regression, including DefineAccessors if retaining its separate dispatch.
* JRuby 10.1.0.0 and 10.1.3.0 reproduce the documented `public_send` EncodingError for the CJK suffixed strings before entering Mash. A plain CJK name and bracket lookup work. Explicit `String#to_sym` succeeds in a separate 10.1.0.0 check, so do not generalize this to every symbol conversion. The skip comment explains a real test limitation; a more precise one-line wording is: `# JRuby 10.1 raises EncodingError in public_send before these names reach Mash.`
* RuboCop on the two changed Ruby files: **2 files inspected, no offenses detected**. This is targeted lint, not a claim to have rerun the entire PR body's full suite, docs examples and lint commands.
* `SUFFIXES_BY_BYTE` clearly names the table, has appropriate private visibility, is frozen with frozen values, and does not add mutable shared state. Repeating a table lookup in the two differently shaped helpers does not by itself need another abstraction. The three-line comment's assertion that no multibyte character contains an ASCII-valued byte is false; remove it with the encoding fix. The CHANGELOG's link, credit and description match the actual PR and its diff, and the placeholder is preserved.
* Flog: `_method_name_and_suffix` 10.1 → 10.4, `_method_suffix` 6.3 → 6.1. RuboCop ABC 9 → 9.17 and 5.48 → 5.20; cyclomatic 4 → 4 and 3 → 2; perceived 5 → 5 and 3 → 2; length 6 → 7 and 2 → 2. The slight split-helper increase is the local suffix assignment, not added layering. Zero thresholds were used only to expose scores, never to change the project's baseline. Cold read: convert the name once, find a suffix, then return the chopped name and shared suffix or the original unsuffixed name. The readability problem is the false encoding assumption, not the lookup's complexity.

Read the live PR body, its GraphQL edit history, commit messages, submitted and inline reviews, and Duel comments through `gh api`; raw responses are kept. The current body removed its timing table. Its first paragraph overgeneralizes the call frequency: TracePoint in `call-counts.rb` finds one `_method_suffix` call for a new plain key or an ordinary overwrite, two for a new suffixed key, zero suffix reads for an exact existing-key method read, and one split for a missing method. Smallest wording correction: **“Writes check for collisions with built-in methods, and missing-method dispatch splits a name and its suffix. These paths use the suffix helpers.”** The unsupported 150-of-264-ns profiling claim was not independently reproduced; I would not include it in our review. The body and code comment must not assert that the last-byte rule works for every Ruby String encoding.

Currency check: hashie is active, with 3,035 stars at the fetched GitHub response, 507,251,831 RubyGems downloads, and latest gem 6.0.0 released 2026-11-11. These are context, not benchmark evidence. The installed JRuby 10.1.3.0 describes itself as released 2026-11-05. No external project was added to a proposed upstream comment solely for prominence.

## Short review text for Thomas to approve

I confirmed one fewer object for suffix reads on Ruby 4.0.9 and master under both YJIT and ZJIT, with matching repeated-base controls. There is an encoding regression, though: Windows-31J characters can end in the byte for `_`.

```ruby
name = "x\x83\x5f".b.force_encoding('Windows-31J')
mash = Hashie::Mash.new('x' => 73)
p [name.valid_encoding?, name.end_with?('_')]
p [mash.respond_to?(name), mash.public_send(name)]
```

The name is valid and has no `_` suffix. Against the immediate base this returns `[false, nil]`; this head returns `[true, 73]`. DefineAccessors also loses an exact stored-key read. I reproduced it on Ruby 3.0–4.0, master and JRuby. Please keep the encoding-aware suffix match before returning the shared frozen String, and add a non-UTF-8 regression test.

This is draft text only. Thomas must approve the exact text before any posting. No timing improvement or universal compatibility claim is approved by this review.

## Draft text

2026-11-29: **approve** the text below the rule in `draft.md` at Lowrail `988aac27`, for a review of type **Comment** on `c6b53fa7f15ad38beb053f3b8d6b00dc1fed5cb9`. SHA-256 using `sed -n '/^---$/,$p' draft.md | sed 1d | sha256sum`: **`2697e71cd1ae327c71adb30075f2cba1e2e9246bd9cc42d0cdce7167df0f7df7`**. The two earlier draft hashes are superseded. This approves this review text, not the unfixed upstream head.

**I do not insist on the original splat-based match.** The text now confines the comparison to ASCII-compatible names and no longer calls changed UTF-16/32 error handling harmless. The measured `suffix && (name.ascii_only? || name.end_with?(suffix))` addresses the demonstrated character-boundary regression. Its fetched fork diff matches the supplied patch byte for byte. My 1,839-record Ruby 4.0.9 probe has zero differences in the compared public paths outside UTF-16/32; the 240 differing records within them remain in the evidence, outside this draft's stated comparison. This is not a proof for arbitrary private overrides or every possible String.

The opening claim agrees with the five kept sweep summaries for the tested names across all 90 ASCII-compatible encodings. The Japanese repro, StrictKeyAccess result, trailing-byte examples, suffix distinctions and UTF-8 statement agree with the source, kept sweep summaries and focused checks. Counts 60/94/126 reproduce as Ruby-valid one-character two-byte sequences; they are not counts of Unicode-mappable characters (52/89/117). Read in that Ruby encoding sense, the counts are supported; deleting that sentence is an optional shortening, not a required correction.

Independently extracted the suffix-read row from 36 kept Duel logs and checked four primary GitHub runs' heads and attempts. Head/guard/simple medians: interpreter 0.839/0.865/0.920, YJIT 0.801/0.813/0.875, ZJIT 0.864/0.886/0.929; A/A 0.997/1.004/0.999. **0.87** is the decimal half-up rounding of 0.865. The other rounded values and “about half” agree. These are Ruby 4.0.10 results against #670, not Ruby master timings; the earlier benchmark head's `prefix_method?` change is not on this path.

The code comment/body really make the false multibyte claim. Independently ran `probes/win31j_spec.rb` on Ruby 4.0.9: base and measured guard **1 example, 0 failures**; current head **1 example, 1 failure**, expected false/got true. JRuby 10.1.3.0 reproduces the focused public result; I did not run RSpec there or independently rerun the coordinator's Ruby 4.0.10 spec or multi-million-row sweep.

Tone complies with Upstream etiquette and Nothing internal upstream: invited, concrete review; no ping, credit claim, internal names, queue/process details or Lowrail link. The measurements bear on the proposed fix. No required wording replacements. No GitHub posting or draft edit was made.

Evidence: [astra/draft-text-evidence.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_perf/review-671/astra/draft-text-evidence.tar.gz), plus the existing Duel logs, sweep summaries and original Astra archive.

2026-11-29 confirmation: **approve** body SHA-256 **`2da568d7d51ed8669dbc011fc27d2c0fe6a30ddca6aae3be4f1d117365f9fea7`** at Lowrail `6d259802`, superseding `2697e71c…`; the body diff changes only the counts sentence to “Dozens of characters…”. `out/trail-bytes.txt` supports dozens even among Unicode-mapped characters (Shift_JIS 37, Windows-31J 52, Big5 89, GBK 117, GB18030 126), and my retained `check-base.txt` verifies every named example's final byte is 95 (`0x5F`). No wording changes required; the existing Comment-review approval and its scope remain unchanged. Nothing posted upstream.
