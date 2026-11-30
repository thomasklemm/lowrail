# Astra round 5

RDX7 d6e843fc5cc1be83b90b94ee6b2c37a648eee8e0: **nits** for a demonstrated regression-test coverage gap, not a runtime finding on this head. The exact head's runtime changes and body are approved; no demonstrated new runtime regression was found. The approved body is `RDX7-body.md`, extracted from Lowrail main ec17239e. No new source comments are added in this round, and no body/commit-message wording change is requested.

## The OR guards are not protected by the current suite

Removing just the new `visit_or_node` guard from both backends still passes all 1161 unit tests, 9 CLI tests and 2 doctests. The new regression includes `&&` and `||=` but no `||` expression. Thus the supplied claim that every added guard fails its backend's test when removed is not true for these two guards.

The guard-removal mutant restores the duplicate diagnostic on this valid input, on both backends:

```ruby
class C
  include(factory::Mixin || Features)
end
```

Previous head c8088192e3 and the mutant each emit one DynamicAncestor plus two identical DynamicConstantReference rows. The reviewed d6e843fc5c head emits one DynamicAncestor plus one DynamicConstantReference. No other projected row differs. Smallest coverage improvement: add one `include(self.class::Thud || Features)` line to the existing `index_references_inside_dynamic_mixin_arguments` test and update its expected constants and diagnostics; that shared test runs on both backends. This is a coverage nit, not evidence that d6e843fc5c behaves incorrectly.

Evidence: `no-or-guards.patch`, `no-or-guards-tests.log`, `no-or-guards-tests.exit`, `or.rb`, and `r5-no-or-or-{ruby,ops}.tsv` alongside the previous/head projections in this directory. Experimental source changes were restored; the scratch checkout is clean at the reviewed head.

## Both backends retain references while removing duplicates

`python3 r3-receivers.py r5-rdx7` and `python3 matrix.py r5-rdx7` rerun the 504-case receiver and 306-case mixin matrices. Both are identical to c8088192e3 on each backend.

`python3 r5-forms.py` executes 900 additional cases per backend against the RDX8 parent c4ab1357de, preceding head c8088192e3 and reviewed head d6e843fc5c. It varies 15 receiver shapes, 15 forms and four contexts (ordinary, owned mixin, unowned block and top-level mixin). Forms include `&&`, `||`, `and`, `or`, call `&&=`/`||=`/`+=`/`**=`, safe navigation, multiple-assignment call targets, indexed compound assignments, simple assignment and call/block controls. Receivers include dynamic parents with arguments/blocks, nested paths, parentheses, singleton_class wrappers, qualified/rooted/multiline static paths, calls, nil and self.

Exactly 176 cases per backend change relative to c8088192e3, solely removing 192 repeated DynamicConstantReference rows. Constants, methods, declarations, ancestors and candidates are unchanged. There are no parse errors, crashes or newly duplicated references/diagnostics relative to the RDX8 parent. The right-hand-side Features reference is present in every head case. All raw sources and all three versions' multiplicity-preserving projections are retained in `forms-{ruby,ops}.jsonl`.

The six-form fixture in `forms-fixture/repro.rb` independently exercises the Ruby API, actual `rdx lint`, and both backend lifecycle probes. RDX8 / previous RDX7 / reviewed head yield 6 / 18 / 12 diagnostics respectively. The final head retains all nine method references and the same constants/candidates as previous RDX7. Same-source reindex, empty/restore and delete controls pass; deleted graphs contain no source diagnostics or methods.

## Gates, corpus and LSP

On the exact head, `bash gates.sh r5-rdx7` passes `cargo test -p rubydex` (1161 unit, 9 CLI, 2 doctests), `cargo clippy --all-targets -- -D warnings`, `cargo fmt --check`, and Ruby 4.0.9 `bundle exec rake compile ruby_test` (417 tests, 1845 assertions, no failures/errors/skips).

The 1441-file Rails corpus at c3466ea00d7121798e3aa3144ffdf7174b81d8cb is identical to c8088192e3 on each backend: 137502 RubyIndexer rows and 137501 OperationBuilder rows, with identical A/A controls. Whole-corpus deletion matches the previous/base controls. Targeted lifecycle checks pass. Whole-corpus incremental restore still fails as it did on base and preceding heads; this pre-existing limitation is not reported as a new finding.

All 63 actual Ruby LSP beta5 request results are unchanged. `r5-check.py` validates the retained projections, counts, API/CLI results and the OR coverage discrepancy; `checks.log` records its successful output.

## Body relevance, evidence and delivery

The body names Rails as its ecosystem example and no new project. Refreshed metadata in `currency/` confirms Rails remains active/unarchived: 59114 stars, 824068316 gem downloads, last push 2026-11-30, latest release 8.1.4.1 dated 2026-11-04. `Searchable` and `Features` are example constants, not project citations. The new receiver sentence is supported by the new-form differential, including controls through singleton_class. The #1116 backlink was outside this round's requested changes and was not modified here.

Evidence root: `/home/user/workspace/repo/.amp/in/orb-backup/rdx-review/`. New raw outputs use `r5-*` and `round5/`. Recipes: `gates.sh`, `r3-receivers.py`, `matrix.py`, `r5-forms.py`, `r5-check.py`, `api.rb`, `lsp.rb`, `probe/`. The archive `round5-evidence.tar.xz` includes the report, approved body, raw new outputs, relevant previous-head controls and recipes, excluding binaries/source clones; `round5-evidence.sha256` verifies it. The prior round-4 archive is already committed in Lowrail; retain this new archive with the review record too.

No commits, pushes, upstream posts or external writes were made. Both Lowrail and the scratch Rubydex worktree are clean. The review is complete; evidence has not been committed by this thread.
