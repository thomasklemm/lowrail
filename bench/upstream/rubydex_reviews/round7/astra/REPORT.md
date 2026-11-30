# Astra alias follow-up

**Approve exact RDX7 head 6289fdbfe4a089c1741988e36e62e24d73f622cd and the body in RDX7-body.md.** No demonstrated new runtime regression, body finding or comment finding. This is the requested round-6 alias pass; the local evidence directory is named round7 because round6 already holds the preceding test-only confirmation.

Lowrail main e80aaa1d was pulled and its guidance checked. The new comments explain why alias-target analysis must leave dynamic-path diagnostics to the value visitor. The body accurately names aliases and no longer claims every repeated diagnostic occurred exactly twice.

## Demonstrated alias changes

Minimal examples, inside a class or module body:

```ruby
include build { A = factory::Mixin }
include build { A = B = factory::Mixin }
```

The previous production code emits two DynamicConstantReference rows for the first expression and three for the second; this head emits one for each. DynamicAncestor remains. These are demonstrated removals of duplicate diagnostics, not removal of the unsupported-dynamic-path boundary.

The 960-case alias matrix per backend combines 12 value shapes, 16 assignment forms and five contexts: ordinary, owned mixin, unowned block, top-level mixin, and Module.new mixin arguments. It covers plain aliases, ||=, &&= and += controls, constant-path writes and ||=, two- and three-assignment chains, mixed path/plain chains, multiple assignment and dynamic assignment targets. Values include dynamic parents with arguments/blocks, nested paths, parentheses, singleton_class, static qualified/rooted/multiline paths and call controls.

Exactly 220 cases per backend change, removing 360 duplicate DynamicConstantReference rows only. Every changed diagnostic remains once. There are no parse errors, crashes, newly duplicated references/diagnostics, or other projected changes: constants, methods, declarations, ancestors and candidates match the preceding production code. All three versions' projections and generated sources are in aliases-{ruby,ops}.jsonl.

The six-alias fixture independently exercises both Rust backends, Ruby API and actual rdx lint. Parent / preceding / head report 6 / 22 / 12 total diagnostics. The preceding dynamic-constant counts per expression are 2, 3, 2, 2, 3, 4; the head emits one per expression, plus each unchanged dynamic-mixin diagnostic. All six method references, constant references and candidates are retained. Same-source reindex, empty/restore and delete checks pass.

Removing the new alias guard only from RubyIndexer fails its updated regression while OperationBuilder passes. Restoring it and removing only OperationBuilder's guard reverses those results. Each negative control exits 101 with a diagnostics mismatch; restored exact code passes both. Patches, logs and exits are no-{ruby,ops}-alias.* and restored.log. Experimental source edits were restored.

## Existing matrices, corpus and gates

The 504-case receiver matrix, 306-case mixin matrix and 900-case logical/assignment matrix were rerun per backend and are identical to the preceding production code. Their retained commands are r3-receivers.py, matrix.py and r7-replay-forms.py. The new alias matrix is r7-aliases.py. The comparisons use the saved d6e843fc5c binary/native library labeled r5-rdx7; its production source is identical to immediate predecessor 0ba558944f, whose only change was the OR regression test. The RDX8 parent control remains c4ab1357de.

The 1441-file Rails corpus at c3466ea00d7121798e3aa3144ffdf7174b81d8cb is unchanged: 137502 RubyIndexer rows and 137501 OperationBuilder rows. A/A controls match exactly. Whole-corpus delete results match previous/base controls. Whole-corpus incremental restore still has the already-recorded baseline failure; it is not counted as passing or as a new regression. All 63 actual Ruby LSP beta5 request outputs match the previous head.

The exact head independently passes cargo test -p rubydex (1161 unit tests, 9 CLI tests, 2 doctests), cargo clippy --all-targets -- -D warnings, cargo fmt --check, and Ruby 4.0.9 bundle exec rake compile ruby_test (417 tests, 1845 assertions, no failures/errors/skips). gates.sh r7-rdx7 records these runs. r7-check.py validates the retained conclusions; checks.log records its output.

## Body currency and delivery

Rails is the body's only named ecosystem project; the other names are example constants. Refreshed GitHub/RubyGems metadata in currency/ confirms it is active/unarchived: 59113 stars, 824068316 downloads, last push 2026-11-30, latest release 8.1.4.1 from 2026-11-04. No relevance/currency finding.

Evidence root: /home/user/workspace/repo/.amp/in/orb-backup/rdx-review/. New outputs are r7-* and round7/. round7-evidence.tar.xz packages this report, approved body, recipes, raw outputs and required older controls; round7-evidence.sha256 verifies it. Binaries and source clones are excluded; rebuild from the exact heads and retained Rails pin. Both Lowrail and the scratch Rubydex worktree are clean. No commits, pushes, upstream posts or other external writes were made. The coordinator must retain this new archive with the review record; it is not committed here.
