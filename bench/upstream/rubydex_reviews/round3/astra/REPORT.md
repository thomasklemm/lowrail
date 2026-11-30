# Astra round 3

**Approve RDX8, RDX3, RDX1 and RDX5 at the requested exact heads, including their bodies. RDX7 still needs changes: nested `singleton_class` receiver resolution newly exposes duplicate diagnostics in mixin arguments. Its body has no remaining factual finding.** Replace `#RDX8PR` with the actual PR number before posting either stacked body.

Reviewed against Lowrail [da27f66e](https://github.com/thomasklemm/lowrail/commit/da27f66e). Body snapshots and hashes are `RDX*-body.md` and `body-sha256.txt` beside this report. All experiments were local; no commits, pushes or upstream posts. Experimental source edits were reverted and both Lowrail and the Rubydex scratch checkout are clean.

| Item | Exact head | Head verdict | Body verdict |
| --- | --- | --- | --- |
| RDX8 | [c4ab1357de](https://github.com/thomasklemm/rubydex/commit/c4ab1357de) | approve | approve |
| RDX7 | [e546aa5310](https://github.com/thomasklemm/rubydex/commit/e546aa5310) | changes | approve wording, with PR-number substitution |
| RDX3 | [d115a3794b](https://github.com/thomasklemm/rubydex/commit/d115a3794b) | approve | approve, with PR-number substitution |
| RDX1 | [8a760149c4](https://github.com/thomasklemm/rubydex/commit/8a760149c4) | approve | approve |
| RDX5 | [ce02464783](https://github.com/thomasklemm/rubydex/commit/ce02464783) | approve | approve |

## RDX7 still duplicates a diagnostic through singleton_class

```ruby
class C
  include factory::X.singleton_class.build
end
```

Base and RDX8 emit one `DynamicAncestor`. RDX7 additionally emits **two identical `DynamicConstantReference` diagnostics on `factory`**, at line 2, column 11 in the CLI. This is reproduced on both Rust backends, through the Ruby API and through actual `rdx lint`: one offense versus three. The isolated CLI fixture disables only the unrelated RuleStructure custom rule, exactly as the previous review did.

The same problem occurs with `.new` instead of `.build`, and in unowned blocks and at top level. The expanded 504-case receiver matrix finds 18 newly duplicated diagnostic cases per backend, all involving `factory::X.singleton_class` as the receiver. These cases were absent from the original 306-case mixin matrix, which now passes without newly duplicated diagnostics or references. No new reference duplication or crash was found in the expanded matrix.

Cause: `RubyIndexer::method_receiver` at `ruby_indexer.rs:1137–1143` and `RubyOperationBuilder::method_receiver` at `ruby_builder.rs:447–451` recurse through `singleton_class` and attempt its dynamic constant-path receiver, producing a diagnostic. The outer visitor receives `None`, then visits the `singleton_class` CallNode, whose receiver analysis produces it again. The new guards only recognize a direct ConstantPathNode, not this already-attempted nested receiver. This ordinary-call defect predates RDX7; visiting previously skipped mixin arguments newly exposes it there.

Fix the repeated attempt at that recursive-resolution/fallback boundary and extend the full diagnostic-list regression with this input. Do not simply skip the whole CallNode: that would lose its method reference and any arguments/block references. No speculative fix is approved in this pass.

Raw evidence under the parent directory: `r3-rdx8-singleton-api.jsonl`, `r3-rdx7-singleton-api.jsonl`, `base-singleton-*`, `r3-rdx8-singleton-cli.log`, `r3-rdx7-singleton-cli.log`, `r3-*-receivers-{ruby,ops}.jsonl`. Minimal fixture: `singleton-fixture/repro.rb`; enumerated cases: `new-duplicates-{ruby,ops}.json` beside this report.

## The extra helper guard is otherwise supported by the controls

Removing only the `index_method_reference_for_call` guard causes the updated test to fail on both backends with the duplicated `.new` diagnostic. Removing only the default visitor guard causes both backend tests to fail on `.build`. Each negative control exits 101; restoring the head makes both pass.

The helper-isolation control (same exact head, only those two helper guard lines removed) changes 72 of 504 receiver cases per backend, solely by removing repeated dynamic-constant diagnostics. It removes one duplicate on the 1,441-file Rails corpus, changing no other projected row. Both guards together change 42 of 126 ordinary-call cases, including `factory::X.new` and `foo::Bar.baz`, only by removing duplicate diagnostics. Thus the added helper guard is not the remaining regression.

Compared with its RDX8 parent, the full RDX7 corpus adds 42 constant references, 55 method references, 8 declarations and 7 ancestor rows; removes 6 candidates and adds 3 synthetic candidates; removes 6 duplicate diagnostic rows. The expression-traversal changes match round 2; the diagnostic removals are five from the default guard plus one from the helper guard. Both backends agree. Raw outputs: `r3-helper-only-corpus-*.diff`, `r3-no-helper-*`, `r3-no-default-*`, `r3-restored-regression.log` and the `r3-*-corpus-*.tsv` snapshots. Guard-removal patches are beside this report.

## Other heads and gates

RDX8 differs from its previous head only in helper visibility/documentation and commit text. Its corpus and 63 actual LSP request outputs are identical to round 2. RDX3's corpus and all nine rename fixtures match the previously tested RDX3+RDX8 combination exactly; the qualifier-erasing rename regression is fixed. RDX1's tree and corpus are identical to its previously approved code, and its corrected commit/body are approved. RDX5 changes only the requested comment; file/API/workspace probes match round 2, and CLI results match the old head under the same Gemfile.

All five exact heads independently passed `cargo test -p rubydex`, `cargo clippy --all-targets -- -D warnings`, `cargo fmt --check`, and Ruby 4.0.9 `bundle exec rake compile ruby_test`. Unit counts: RDX1/RDX5 1158 each, RDX8 1159, RDX3/RDX7 1161 each; every head also passes nine Rust CLI tests, two doctests and 417 Ruby tests with 1845 assertions, zero failures/errors/skips. These suite passes do not override the demonstrated RDX7 finding.

A/A corpus controls are identical. Targeted same-source, empty, restored and deleted document checks pass, including the new receiver fixtures. Direct whole-corpus deletion matches base for all five heads. The already-recorded whole-corpus reindex/empty→restore failures remain baseline limitations, not newly introduced findings.

Recipes: `round3.sh`, `gates.sh`, `r3-receivers.py`, `matrix.py`, `api.rb`, `lsp.rb`, `r3-check.py`. Run the last script from any directory to validate the retained conclusions; `checks.log` records its output, including the remaining regression. The corpus is the same 1,441-file Rails manifest and source pin retained in round 2. The archive excludes binaries and source clones; rebuilding uses the retained manifests, scripts and exact upstream heads.

RDX5 harness notes: the first relative-script-path invocation produced a file-URI oracle mismatch; the absolute-path invocation passes. Its old saved CLI count differs from the newly used Gemfile environment, but old and new native libraries run under the same Gemfile both return 131423. This is not a head difference. Both initial and controlled outputs are retained.

## Citations and delivery

Refreshed GitHub/RubyGems metadata for Rails, RBS, Ruby LSP and Rubydex; all remain active/unarchived with the same latest releases. Rails now has 59114 stars and 824042275 downloads; the other metadata is unchanged from round 2. Re-fetched the exact Ruby LSP beta5 caller permalink and confirmed its range-edit loop. Latest beta remains 0.27.0.beta5 with 7417 downloads; stable remains 0.26.11. No additional body/currency finding. Raw records are in `currency/` beside this report.

New raw evidence is under `/home/user/workspace/repo/.amp/in/orb-backup/rdx-review/`, using `r3-*` names and the `round3/` directory. `round3-evidence.tar.xz` packages this pass, and `round3-evidence.sha256` verifies it. Earlier controls are already retained in the committed round-2 evidence; this archive includes the controls needed by `r3-check.py`. Transfer and retain the new archive with the review record; it is not committed here.
