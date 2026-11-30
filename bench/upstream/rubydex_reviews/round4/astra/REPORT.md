# Astra round 4

Approve RDX7 at `c8088192e3f4c40da6a19f768d8ea2c46e226067`, including the body in `RDX7-body.md` with its updated stacked-head SHA. Approve appending this exact sentence to #1116: “#1113 (mixin references outside a class or module body) is stacked on this one.” The GitHub read confirms #1113 is open at d115a3794b and explicitly stacked on #1116. RDX8's prior head approval remains unchanged.

The final head differs from the reviewed 33a112685f solely by deleting the two redundant helper doc comments. The remaining comments explain why a second traversal would duplicate a diagnostic. No further source-text or body finding. No demonstrated new runtime regression in this pass. No upstream actions, commits or production changes were made here. The Lowrail and scratch Rubydex worktrees are clean; raw evidence is local and must be retained by the coordinator.

## Demonstrated differences and controls

Minimal repro:

```ruby
class C
  include factory::X.singleton_class.build
end
```

RDX8 parent c4ab1357de emits one DynamicAncestor. Previous RDX7 e546aa5310 emits that plus two identical DynamicConstantReference diagnostics. The final head emits DynamicAncestor and one DynamicConstantReference. Both method references (`singleton_class`, `build`) remain. Both Rust backends agree; the Ruby API reproduces the same result, and actual `rdx lint` reports 1 / 3 / 2 offenses on the three heads under the same fixture/Gemfile. This is an intentional new diagnostic from visiting a previously unvisited expression, not a remaining duplicate.

The 504-case receiver matrix changes 24 cases per backend relative to e546aa5310, solely removing repeated dynamic-constant diagnostics. There are no newly duplicated references/diagnostics relative to the RDX8 parent. The original 306-case mixin matrix is unchanged from e546aa5310. An additional 144-case wrapper matrix per backend covers one, two and three singleton_class wrappers, ordinary/owned/unowned/top-level calls, build/new, argument lambdas and blocks. Its 72 direct dynamic-parent cases change only by deduplicating diagnostics and retain all four distinct outer/wrapper argument/block references. The remaining 72 cases are unchanged.

The wrapper harness initially overasserted that static or nested-path receiver resolution had to retain wrapper arguments; the previous head omits those too. The initial oracle failure is preserved. The corrected check requires reference equality everywhere and explicit presence for the 72 direct dynamic-parent cases affected by this fix. It does not suppress a head difference.

Removing the singleton_class guard independently from either backend makes that backend's expanded regression fail with duplicate diagnostics, while the other backend passes (exit 101; 1 passed, 1 failed). Restoring the exact code passes both. Negative controls were run at 33a112685f; c8088192e3 has identical executable source and tests, only two fewer comments.

## Gates and real-code differential

Both 33a112685f and final c8088192e3 independently pass:

* `cd rubydex/rust && cargo test -p rubydex`: 1161 unit tests, 9 CLI tests and 2 doctests.
* `cargo clippy --all-targets -- -D warnings` and `cargo fmt --check`.
* Ruby 4.0.9 `bundle exec rake compile ruby_test`: 417 tests, 1845 assertions, no failures/errors/skips.

The 1441-file Rails corpus at c3466ea00d7121798e3aa3144ffdf7174b81d8cb is identical to e546aa5310 on both backends, including multiplicities; A/A controls are identical. The projections contain 137502 rows for RubyIndexer and 137501 for OperationBuilder. Relative to the RDX8 parent the already-reviewed RDX7 changes remain: +42 constant references, +55 method references, +8 declarations, +7 ancestor rows, -6/+3 candidate rows, -6 repeated diagnostic rows. No new corpus changes from this round.

All 63 actual Ruby LSP beta5 request results match the preceding head exactly. Targeted same-source reindex, empty/restore and delete checks pass, including the receiver Ruby API fixtures. Whole-corpus delete projections equal base. Whole-corpus incremental restore still exits 101, as on base and every preceding head; it is a retained baseline limitation, not a new finding.

Recipes from the evidence root:

```sh
bash gates.sh r4-final
python3 r3-receivers.py r4-final
python3 matrix.py r4-final
python3 r4-wrappers.py
python3 r4-check.py
./probe-r4-final ruby "$PWD/corpus.manifest" delete
./probe-r4-final ops "$PWD/corpus.manifest" delete
```

`gates.sh` operates on the already checked-out exact head; the final head must be checked out before rebuilding. It also runs corpus A/A, targeted lifecycle, API and Rust CLI controls. `probe/`, `api.rb`, `lsp.rb`, manifests, fixtures and the previous-head control projections are retained. Binaries/source clones are excluded from the archive; regenerate from the exact heads and the previously retained Rails pin. `checks.log` and `wrappers-check.log` record assertion-backed analysis.

## The 1843 count was not reproduced

The coordinator log really reports 417 tests / 1843 assertions at seed 31348; its downloaded copy is `coordinator-1843.log`. In this orb, old e546aa5310 and 33a112685f native libraries have identical per-test assertion counts at seeds 11284, 34450 and 31348: 417 entries totaling 1845. Final c8088192e3 also matches every test at seed 31348. Ruby test source is unchanged between these heads.

The saved per-test records establish no assertion-count change from switching these native libraries under the same environment. They do not establish the cause of the coordinator's different total. One environment-dependent count exists in `GraphTest#test_workspace_paths`, which asserts once per locked gem require path (53 assertions here); a bundle difference is a possibility, not a demonstrated explanation. No flaky-test or seed explanation is claimed.

Reproduction command, from the scratch Rubydex root, with ROOT set to the evidence root:

```sh
REVIEW_COUNTS="$ROOT/round4/final-counts-31348.jsonl" mise exec ruby@4.0.9 -- bundle exec ruby --enable=frozen_string_literal -I"$ROOT/native-r4-final":test "$ROOT/r4-test-counts.rb" --seed 31348
```

Use a new output filename when repeating: the instrumentation appends one JSON line per test. The loaded native-library path is recorded in each log.

## Body relevance and currency

Refreshed GitHub and RubyGems records are in `currency/`. Rails: active/unarchived, 59114 stars, 824042275 gem downloads, last push 2026-11-30, released 8.1.4.1 on 2026-11-04. Ruby LSP: active/unarchived, 2046 stars, 41782718 downloads, last push 2026-11-30; stable 0.26.11, latest prerelease remains 0.27.0.beta5 (7419 downloads). The body explicitly cites that prerelease's Rubydex backend; the executed 63-request LSP suite uses it. Rubydex itself is active/unarchived: 384 stars, 5142788 downloads, last push 2026-11-26, released 0.4.4 on 2026-10-28. These are relevant, current projects. No new citation or body finding.

Raw evidence root: `/home/user/workspace/repo/.amp/in/orb-backup/rdx-review/`. This round uses `r4-*` output files and `round4/`; `round4-evidence.tar.xz` plus `round4-evidence.sha256` packages the report, commands, raw outputs and required preceding controls. Retain it with the Lowrail review record before considering evidence delivery complete.
