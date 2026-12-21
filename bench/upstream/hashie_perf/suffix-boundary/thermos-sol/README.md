# thermos-sol HM6: approve the three replacement heads

Reviewed 2026-11-30 in `T-01a22631-66d1-7451-818c-5ab703764ee5`, applying both loaded Thermos rubrics myself without delegation: correctness/security, then maintainability. This reviews the title/body at Lowrail `f71f5e6a11ec6a68cc6900d2c14bd6c11da9fd09`, not the superseded cost paragraph. No GitHub comment, review, reaction, workflow dispatch, fork push or settings change was made.

| Exact head | Verdict | Condition |
| --- | --- | --- |
| `23d9a8e7cfc025bbaa2c70e5bacb4000770bf144` | approve | 674 is the next free issue/PR number immediately before opening |
| `9901e3b9a9d103a227283757626804308de66a53` | approve | 675 is the next free number immediately before opening |
| `27c267292cf36e1ae409e872b264ac4ab1de0d0f` | approve | 676 is the next free number immediately before opening |

**No remaining must-fix or requested replacement text.** The new one-line comment and revised last paragraph are approved unchanged. This does not approve opening a different head or changing the number after review. The coordinator's explicit decisions to accept the possible red ZJIT Perf job and explain that cost numerically are respected, not silently treated as failing generic gates.

## Exact source and change boundaries

Fetched the three fork branches and GitHub commit responses myself. All three have exactly one parent, `32fdb4f25f98ec1645ff33bec5058093bba2008b`, Thomas as author/committer, GitHub-verified signatures, no trailers, and clean `git diff --check`. Each new head differs from its same-number predecessor only by replacing the three-line comment with the stated one-line explanation. Helpers, spec, CHANGELOG and vocabulary blobs are unchanged. The two spare heads differ from 674 only by the CHANGELOG number/link. Commit messages are byte-identical to their predecessors. These checks are executable assertions in `audit.py`.

Cold read: look up a possible suffix by its last byte; accept it immediately for an ASCII-only name, but for another name also require a real character-boundary match. With no suffix, preserve the original name. Both helpers implement that same rule in their existing ownership boundary. No new dependency, configuration, public API, shared state or privilege is introduced.

The hash table and its shared frozen values are pre-existing from 671. The change does not introduce the earlier private-result sharing/encoding differences or the snapshot of `ALLOWED_SUFFIXES`. No new user callback, constant initialization or load-order behavior is added on native method dispatch: Ruby interns String method names before these helpers receive them. The String-subclass/singleton-hook and implicit-conversion probes verify this boundary rather than assuming it.

## Independent public-API differential and regression

`public-probe.rb` is this review's independent probe, not the coordinator's sweep or its expected-output generator. Separate processes load pre-671 `91e260185af189a8983229095bef4644a4087624`, unfixed master and the candidate. Outputs retain return values, exception class/message bytes, resulting Hash contents, warning bytes, name encoding and case identity. Exception rendering normalizes only object-address substrings. Expectations are the earlier implementation's observed results, not the new helper.

Cases cover all 90 non-dummy ASCII-compatible encodings: empty/plain names, all four literal suffixes, suffix-only/double-suffix names, built-in collisions, encoded CJK/emoji, invalid sequences and NUL, plus every valid two-byte character ending in 0x5F. Names are ordinary/frozen Strings, String subclasses and Symbols where internable. Each is exercised with a prefix key and with an exact key as well; operations are `respond_to?`, calls without/with an argument, bound `method(...).call`, repeated calls and bracket writes. Classes are Mash, StrictKeyAccess, KeepOriginalKeys, DefineAccessors, PermissiveRespondTo, and StrictKeyAccess plus DefineAccessors. Generated accessor modules are reset between independent cases, while repeated calls deliberately reuse their first accessor.

| Runtime | Compared rows per pair | Candidate vs pre-671 | Unfixed master vs pre-671 |
| --- | ---: | ---: | ---: |
| CRuby 3.0.7, revision 724a071175 | 798,624 | 0 differences | 143,484 differences |
| CRuby 4.0.10, revision a704b7cd95 | 798,408 | 0 | 143,484 |
| CRuby master 4.1.0dev, b557a36bdd | 798,408 | 0 | 143,484 |
| JRuby 10.1.3.0, 3db52d02f9, Java 21 | 820,872 | 0 | 240,972 |

The larger matrix ran on the original heads while the author changed the comment. Exact code/spec equivalence transfers that result; I additionally reran all 798,408 rows against new head `23d9a8e7cf` on 4.0.10: zero differences. The spare heads have identical library/spec blobs, so their runtime verdict transfers without pretending to have run three different implementations.

`edges.rb` independently checks frozen receivers, false values, missing/existing keys, mutable default-proc keys, mutations and Fiber suspension during a default proc, implicit `to_str` conversion counts, String singleton/subclass hooks, standalone loading and Ractor use on CRuby 3.0.7, 4.0.10 and master. Every in-scope edge matches pre-671, including exception class/message and mutations. No new mutable shared state requires a separate concurrency design. Private-helper overrides, global core-method replacement and arbitrary objects directly supplied to Ruby's callbacks are not claimed as supported method-name dispatch.

**UTF-16/32:** agree with the stated ASCII-compatible scope; this fix need not restore those pre-existing 671 differences. Do not justify that scope by saying such names cannot reach the public API. They can: on 4.0.10, `mash.respond_to?('stem_'.encode('UTF-16LE'))` raises `Encoding::CompatibilityError` before 671 and returns false on the candidate; `public_send` returns nil there, and bracket assignment also reaches this path. The retained edge outputs show the corresponding UTF-32LE case. Those differences already exist on unfixed master, not a new regression from this fix. The PR body makes no promise about them.

On 4.0.10, ran the candidate's exact new spec against master by putting the master's library first on the load path; source-location output confirms which helper loaded. It fails with `expected false / got true`. The identical example passes on the fix. `bundle exec rake spec` on the replacement head reports **1,095 examples, 0 failures**. `bundle exec rake rubocop` reports **124 files inspected, no offenses detected**, followed by **156 files inspected, no offenses detected** for the exception-message pass. This uses the real spelling plugin and unchanged TODO baseline.

Fetched exact-head CI runs 46380977366 (674), 46380977192 (675), and 46380977215 (676), including job details: **12 successful jobs on each**, covering the Ruby 3.0–4.0 matrix, JRuby, integration, documentation and lint. The macOS-named JRuby matrix job actually declares `runs-on: ubuntu-latest`; I do not claim independent macOS coverage from its name. Local integration/documentation matrices were not repeated separately from their executed CI jobs.

## Full-log audit of the revised performance paragraph

Downloaded all 27 original job logs and per-attempt job metadata for candidate 46371763347 and both A/A runs 46371759816 / 46375953816. Matched them with retained `duel/logs.tar.gz` after removing only ANSI color sequences and a UTF-8 BOM. Every log identifies Ruby 4.0.10 a704b7cd95. Both A/A library trees differ from master only by the same `# probe` comment. The comparison is thus same-pin, with executed identical-code controls, not ratios carried across Rubies.

`audit.py` reads every measurement in chronological log order, including Duel's repeated measurements, independently of `probes/duel_summary.py` and the sorted `.summary.txt` files. Confirmed ranges:

| Reading | All observed ratios | Measurements |
| --- | --- | ---: |
| candidate `respond_to?`, interpreter | 1.030–1.038 | 3 |
| candidate `respond_to?`, YJIT | 1.050–1.058 | 8 |
| candidate `respond_to?`, ZJIT | 1.044–1.075 | 9 |
| the other three suffix-call benchmarks, all engines | 1.012–1.040 | all logged readings |
| `respond_to?`, both ZJIT A/A runs | 1.008–1.042 | all six attempts |

The revised 3–6%, 1–4%, 4–8% and 1–4% figures are proportionate rounded CPU ratios, not allocation counts or elapsed-time claims. Candidate interpreter/YJIT jobs succeeded in all three attempts; ZJIT failed in two, then passed with an unsettled result. The revised body states those failures separately rather than suggesting that A/A noise explains them away. Existing `c.measure('cpu', limit: 1.05)` explains the threshold; it is not altered or bypassed. No new timing run was performed locally or inferred from the untimed public probe.

Also reopened the earlier 671c raw logs, recomputed every reading for these four scenarios, and checked the measured source at `874cba918463ec7442349880114e6ab9ca91a3f6`. Both helpers, `method_missing`, `respond_to_missing?`, collision-checking code, and benchmark files match the candidate. Every observed earlier ratio for these four scenarios is below 1 under each engine; their medians range from 0.810 to 0.892. Thus “These benchmarks were faster than before #671 in the earlier comparison” is accurate. The internal impact's rounded 0.81–0.89 describes those medians, not the full per-attempt spread, which was 0.766–0.899. The full raw list is retained, not hidden by the rounded description.

The seven-variant table was read as evidence of the alternatives tried, not proof that no possible cheaper exact implementation exists. The chosen check is simpler than the encoding whitelist or underscore-only compound guards; no new abstraction or helper call is justified. The explicit coordinator decision to accept the measured ZJIT cost is a judgment call this review agrees with for the demonstrated silent wrong result in an unreleased change.

## Sentence-by-sentence text and conventions

* **Title:** accurately describes the demonstrated `_` boundary bug, without attributing blame or claiming a general encoding fix.
* **Opening two sentences:** fetched master and the merged 671 metadata; source shows the new last-byte lookup. Executed Windows-31J, Big5 and GBK cases, including the precise Windows-31J `得点` example. The literal bytes of 点 are 93 5F; master reports true / `"key"`, pre-671, release 6.0.0 and the replacement head report false / nil. Exact-key values remain accessible rather than being stripped as suffixes.
* **“A name that isn't ASCII…”:** the added condition does exactly that when a candidate suffix byte exists; ordinary non-suffix names need no extra check. `end_with?` supplies the boundary distinction shown by the probe. The same explanatory sentence in the unchanged commit message is accurate.
* **“#671 isn't released…”:** current RubyGems metadata is still 6.0.0, released 2026-11-11, while master's `Hashie::VERSION` is 6.1.0; the merged commit is later. The clause is neutral release-planning context, not a demand for a merge or an attack on the maintainer. Approved unchanged.
* **Last paragraph:** all numbers and the earlier-comparison clause are checked against original logs as above. “Small” is a qualitative description accompanied by the actual cost and failures, not concealment. Approved unchanged under the stated coordinator exception for these necessary performance numbers in a correctness PR.
* **Commit subject and first paragraph:** the source and executable repro establish every factual sentence. Its “returned that key's value” describes the concrete underbang collision when the prefix key exists, as shown by the body, not all possible receiver/key states. Parent and message equality checked on all three replacements. No internal process text or trailers added.
* **Added code comment:** the single line explains the non-obvious reason not to trust a final underscore byte; it neither restates the table nor falsely says an ordinary ASCII name has a suffix. This is an appropriate why-line next to the table whose premise previously caused the bug. It passes the one-short-line comment rule. No additional comment is requested in either helper or spec.
* **Spec description and fixture:** observable public behavior, a real valid Windows-31J name, and an asymmetric non-nil prefix value. The last-byte assertion establishes the regression precondition rather than coupling the test to a particular helper implementation. Both affected public paths are asserted. No additional permanent test is needed for every encoding alias.
* **CHANGELOG and spelling:** Fixed under Unreleased is what CONTRIBUTING prescribes for a bug; link/credit/wording match recent entries and preserve the placeholder. `gbk` is intentional encoding vocabulary used by the CHANGELOG even after removing it from the comment, correctly alphabetized, not a typo added to silence lint. The spelling check really passes.

Live upstream master still resolves to `32fdb4f25f`; the open PR list is empty, the latest issue/PR is 673, and 674/675/676 return 404. They are prospective numbers, not reservations. Recheck immediately before opening and use only the approved matching head.

## Maintainability measurements

Collected `flog` and a separate RuboCop Metrics configuration with zero maxima to expose numerical values, not to change hashie's lint settings. Method lengths are unaffected apart from the one new local assignment in `_method_suffix`.

| Method | flog master → candidate | ABC | Cyclomatic | Perceived |
| --- | --- | --- | --- | --- |
| `_method_name_and_suffix` | 10.4 → 13.6 | 9.17 → 11.83 | 4 → 6 | 5 → 7 |
| `_method_suffix` | 6.1 → 9.9 | 5.20 → 8.31 | 2 → 5 | 2 → 5 |

The rise is the necessary boundary predicate and the local result used to guard it. It is immediately readable, in the two existing helpers used by all relevant callers, and introduces no scattered feature checks. Extracting a new one-use policy or changing the architecture would add complexity, not remove it. No file crosses 1,000 lines; the code-quality rubric approves.

## Retained evidence and replay

[thermos-sol-HM6.tar.gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/hashie_perf/suffix-boundary/thermos-sol/thermos-sol-HM6.tar.gz) contains this review's probes, all row outputs compressed as `.jsonl.xz`, comparator results, original/final-head patches, a Git bundle with exact reviewed objects, raw GitHub responses/logs, spec/lint/metrics output and environment descriptions. Byte-identical row files are stored as tar hardlinks, without omitting their names or contents. It excludes installed toolchains and dependencies. No results are fabricated for runtime/OS combinations not run here. Initial missing-logger and missing-flog-path setup failures, and the terminal-escape log-download refusal, were resolved and are not counted as passing checks.

Extract the archive into `.amp/in/orb-backup/thermos-sol-HM6-replay/`. With a suitable Ruby available, `RUBY=/absolute/path/to/ruby bash reproduce.sh` recreates the source trees from the kept bundle, runs a new public-API comparison and edge probe, and reruns the pinned primary-evidence assertions without network writes. The four historical runtime outputs remain available without installing those Rubies. For the full bundled spec/lint task, use the retained lockfile and normal Hashie bundle setup; this archive does not package third-party gem installations.

Limitations: not an exhaustive enumeration of every Ruby object override or thread interleaving; no local repeat of the fork's performance measurements; no prediction of a future upstream Perf verdict. The full-log audit and the code-identical/number-only transfers are explicit above. The remaining action is the coordinator's normal exact-head/number/master recheck and the other required review, not another implementation change from this pass.
