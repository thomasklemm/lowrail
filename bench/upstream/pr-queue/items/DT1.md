---
id: DT1
repo: rails/rails
fork: thomasklemm/rails
kind: perf
area: Active Model dirty tracking
reviewer:
branch: thomasklemm/dt1-zero-overhead
head: "58c2052887b72f30f22ac8079bfa1eb4e32c291f"
base: main
built_on: "544db9a9ab"
introduced_by:
depends_on: []
stacked_on:
alternative_of: L6
impact: "Skips untouched raw-row attributes in Active Model dirty tracking and forgetting_assignments, bypasses the untouched check when @materialized is already true, marks @materialized when forgetting_assignments finds all attributes built, iterates indexes.each (with ExtendedIndexes#each) instead of allocating row_keys and repeating index lookups, and adapts ReindexedAttributeSet for retyped attributes. On Ruby 4.0.10, 30 columns, 10-round YJIT wall CPU (all 30 processes JIT-flat, all 6 A/As contain 0, all 6 intervals exclude 0): find + changed? 83.87 -> 58.85 us (-29.8%, A/A -0.3%, 90 -> 59 objs), find + update! 435.76 -> 396.32 us (-9.1%, A/A -0.6%, 305 -> 250 objs), materialized + update! (CASA) 444.55 -> 431.31 us (-2.2%, A/A -0.5%, 307 -> 307 objs), all-built unmaterialized + update! (CASA) 435.07 -> 426.47 us (-2.1%, A/A -1.1%, 305 -> 304 objs), all-read + update! (CASA) 483.93 -> 474.69 us (-2.1%, A/A -1.1%, 316 -> 315 objs), reused two update! 754.34 -> 692.90 us (-7.9%, A/A -1.4%, 518 -> 436 objs). Reach: every save and dirty check of a loaded record on Rails main."
evidence: [bench/upstream/lead6/realworld-2026-11-27, bench/upstream/dt1/body/DT1-2026-11-27, bench/upstream/dt1/redesign-2026-12-19, bench/upstream/dt1/2026-12-20/wall-yjit]
rank:
risky: true
pr: 60777
state: ready
note: "2026-12-20 (rebased onto main 544db9a9ab incl. f73a6c8487, head 58c2052887, 252 changed lines -> requires thermos pass): adapted ReindexedAttributeSet#forgetting_assignments to delegate to map(&:forgetting_assignment) when @types is non-empty, collapsed duplicated indexes.each loops, added missing require 'active_model/attribute_mutation_tracker' in attribute_set_test.rb for standalone runs, added targeted tests for retyped ReindexedAttributeSet, empty-@types ReindexedAttributeSet, and nil/false/in-place mutable attributes, tightened test 2 with any_changes? assert, updated commit message. Verification on 58c2052887: diff_probe.rb (68 states, normalized timestamps/addrs) and extended dt1_extra_probe.rb (incl. 5 retyped_* cases) identical vs main 544db9a9ab in interp and --yjit; attribute_set_test.rb standalone 50 runs / 141 assertions / 0F / 0E; ActiveModel suite (57 files excl. secure_password_test.rb and railtie_test.rb) 1,259 runs / 5,131 assertions / 0F / 0E; AR SQLite3 (dirty, attribute_methods, persistence, base, readonly, locking, encryptable_record) 830 runs / 3,586 assertions / 0F / 0E / 1 skip; AR PostgreSQL same 7 files 841 runs / 3,615 assertions / 0F / 0E / 0 skips. 2026-12-20 10-round YJIT wall benchmark (Ruby 4.0.10, Intel Xeon @ 2.00GHz, core 1, bench/upstream/dt1/2026-12-20/wall-yjit): JIT-flat in all 30 processes, all 6 A/As contain 0, all 6 intervals exclude 0 (all 3 CASA worst cases strictly faster). Earlier history preserved in bench/upstream/dt1/redesign-2026-12-19 and lead6/realworld-2026-11-27."
ownership: {date: 2026-12-20, checked: ["open PRs naming attr_names, touched_keys, forgetting_assignments, attribute_at, untouched?, forget_attribute_assignments, each that change activemodel/lib/active_model/attribute_mutation_tracker.rb, activemodel/lib/active_model/attribute_set.rb, activemodel/lib/active_model/dirty.rb, activemodel/lib/active_model/indexed_row.rb"], hits: ["names untouched?, changes its file (26 open PRs name it): rails/rails#58380 (PR, open, kamipo): Rewrite `store_accessor` on top of Active Model's attribute API"]}
passes:
  - {reviewer: thermos, head: "6776dc03e5d054edf90842539cbf03a563a1d7c6", date: 2026-12-20, verdict: nits, open: "no must-fix code bugs; nits (test assertions/coverage, commit message precision) applied on 58c2052887"}
  - {reviewer: thermos, head: "58c2052887b72f30f22ac8079bfa1eb4e32c291f", date: 2026-12-20, verdict: approve, open: "code, tests, commit message, body & 2026-12-20 numbers verified"}
  - {reviewer: thomas, head: "58c2052887b72f30f22ac8079bfa1eb4e32c291f", date: 2026-12-20, verdict: approve, open: "approved opening reviewed PRs in chat 2026-12-20"}
---

# Skip attributes that are only in the row when tracking changes

An attribute of a loaded record that hasn't been read or written still holds the value it was loaded with, so it can't have changed. Dirty tracking built an `Attribute` for every column anyway: `changed?`, `has_changes_to_save?`, and `changed_attribute_names_to_save` checked every attribute, and `forget_attribute_assignments` after a save built and replaced all of them.

`LazyIndexedAttributeSet#touched_keys` returns only built or cast attributes, and `#forgetting_assignments` leaves untouched row values unbuilt. Both skip the untouched check once `@materialized` is true and iterate `indexes.each` (via `ExtendedIndexes#each`) to avoid allocating `row_keys` and repeating index lookups. `ReindexedAttributeSet` combines `@shared` and `@own` in `#touched_keys` and delegates `#forgetting_assignments` to `#map` when retyped attributes are present; other attribute sets delegate to `keys` and `map(&:forgetting_assignment)`.

Time and allocated objects per call on a 30-column model (YJIT, Ruby 4.0.10):

| | Before | After | Change | Objects |
| --- | ---: | ---: | ---: | ---: |
| `find`, then `changed?` | 83.87 µs | 58.85 µs | −29.8% | 90 → 59 |
| `find`, then `update!` of one column | 435.76 µs | 396.32 µs | −9.1% | 305 → 250 |
| materialized, then `update!` | 444.55 µs | 431.31 µs | −2.2% | 307 → 307 |
| all attributes built, then `update!` | 435.07 µs | 426.47 µs | −2.1% | 305 → 304 |
| all attributes read, then `update!` | 483.93 µs | 474.69 µs | −2.1% | 316 → 315 |
| reused record, two `update!` calls | 754.34 µs | 692.90 µs | −7.9% | 518 → 436 |
