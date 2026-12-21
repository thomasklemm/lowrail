# L3: `attributes_for_database` and `attributes_before_type_cast` after rails/rails#59141

Census 9's [lead 3](../../../docs/upstream/rails-main-census-9.md#marshal-and-messagepack-lead-3), investigated and
built 2026-11-14 in [thread T-01a1da35](https://ampcode.com/threads/T-01a1da35-808b-72d5-afdd-88fbe97771ac). Queue item:
[L3](../pr-queue/items/L3.md). Branch `thomasklemm/attrs-for-database-row` on thomasklemm/rails, head `52587b6f5d`,
built on rails/rails main `50c54eed06` ([patch](results/L3.patch), +24 in `attribute_set.rb`). Ruby 4.0.9,
PostgreSQL 17.

## Cause

`ActiveRecord::Marshalling#_marshal_dump_7_1` (`marshalling.rb:23`) and the MessagePack coder's `build_entry`
(`message_pack.rb:89`) call `attributes_for_database`, which is `@attributes.values_for_database`.
`attributes_before_type_cast` is `@attributes.values_before_type_cast`. Both are inherited from `AttributeSet`
(`attribute_set.rb:115/119`): `attributes.transform_values(&:value_…)`. For a `LazyIndexedAttributeSet`,
`attributes` (`:457`) runs `materialize` (once per set), then on **every** call copies the set's attribute Array into
a fresh `IndexedRow.unset_row` and wraps it in a new `IndexedRow::Mutable`, which `IndexedRow#transform_values` then
walks name by name, checking each slot again with `index_for`.

Measured directly (interpreter Ir per call on a warm record, [cause](results/raw/cause)), the protected
`attributes` call alone is the copy:

| | 30 cols: 8.1 | main (A/A) | 300 cols: 8.1 | main (A/A) |
|---|---:|---:|---:|---:|
| set's `attributes` | 794 (0 objects) | 32,820 / 32,820 (3 objects) | 794 | 281,509 / 281,504 |
| `attributes_for_database` | 71,995 (1) | 161,515 / 161,451 (4) | 715,250 | 1,564,549 / 1,564,907 |
| `attributes_before_type_cast` | 21,249 (1) | 123,523 / 123,460 (4) | 206,113 | 1,182,587 / 1,183,721 |

8.1's `LazyAttributeSet#attributes` returns the materialized Hash it keeps, so these are one C
`Hash#transform_values` there. On main the copy plus the second walk are 55k of `attributes_before_type_cast`'s
124k at 30 columns; the fix removes exactly that (below).

## Can the broken piece go?

* **The copy in `attributes`.** It is needed: `@attributes` marks unbuilt slots with `nil` and `IndexedRow` marks
  them with `UNSET`, and other callers (`each_value`, `values`, `accessed`, `cast_types`, `==`, `read_only`) use the
  row. Sharing the Array would need the set to switch to `UNSET`, which every reader checks with `&.`/truthiness.
  Not a small change, and not ours to make inside tenderlove's design.
* **`values_for_database`/`values_before_type_cast` on `AttributeSet`.** They can't go: they are the public
  `attributes_for_database`/`attributes_before_type_cast`. So the fix overrides them on `LazyIndexedAttributeSet`,
  like czj's `to_hash` (19022a4aa4, inside #59141).
* **`materialize`.** It can't go without changing output (the lead's open question, answered no):
  * Reading values from the row (`type.serialize(value_at(...))`, [variant](results/variant-row-read.diff)) is not
    exact. `Attribute#value_for_database` keeps what it returns, so main dumps the same ciphertext for a
    non-deterministically encrypted attribute on every call; the row read re-encrypts each time
    (`attributes_for_database` twice equal: main and fix true, row read false; `Marshal.dump(r) == Marshal.dump(r)`
    likewise). It also changes `accessed_fields`. Probe diff: 529 changed lines
    ([gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/l3/results/probe-rowread-diff.txt.gz)). Nor is it faster on a record that is dumped more than once, since it
    serializes again on every call: at 30 columns `Marshal.dump` of a warm record is 427,955 Ir against main's
    362,232 and the fix's 306,514; only `find` then `Marshal.dump` is cheaper (989,072, fix 1,150,291), because it
    skips building the attributes ([raw](results/raw/shape/fixB-interp-w30.jsonl)).
  * Reading only `values_before_type_cast` from the row ([variant](results/variant-row-read-btc-only.diff)) still
    changes `accessed_fields` after `attributes` (35 lines, [gz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/l3/results/probe-rowread-btc-only-diff.txt.gz)): main
    builds every attribute, so `#attributes` reads each one, including those whose value is `nil`; without
    `materialize` those stay unread.

So the fix keeps `materialize` and the attributes it builds, and drops only the per-call row copy and the second
`index_for` walk. Laziness is the same as main's: these calls built every attribute on main, and still do.

## The change

```ruby
def values_before_type_cast    # values_for_database the same, with value_for_database
  materialize
  hash = {}
  indexes.each_key do |name|
    if attribute = lookup(index_for_name(name))
      hash[name] = attribute.value_before_type_cast
    end
  end
  hash
end
```

Same keys in the same order as `IndexedRow#transform_values` over the copy: it walks `indexes.each_key` and keeps
the names whose slot `attributes` filled, which are exactly the slots with a built attribute. Same method on the
same attribute objects, so the values and every attribute's state afterwards are the same.

Shapes tried at 30 columns ([raw](results/raw/shape)): a shared private helper with a block
([diff](results/variant-shared-helper.diff)) costs 15k Ir more per call; reading `@attributes[indexes[name]]` inline
([diff](results/variant-inline-lookup.diff)) saves 10k more but bypasses `lookup`'s nil guard for a set with no
attributes stored. The branch keeps the two plain methods.

## Exactness

[probe.rb](probe.rb) prints, per scenario and sequence of operations, `attributes_for_database` (twice, compared),
`attributes_before_type_cast`, reads, writes, in-place mutation, `name_for_database`/`read_attribute_before_type_cast`,
`#attributes`, `changes`, `accessed_fields`, `new_record?`, `frozen?`, a Marshal round trip (dump stable, copy
state, copy's `attributes_for_database`, cached association), a MessagePack round trip with
`ActiveRecord::MessagePack::Extensions`, and `save` (then both Hashes, `changed?`, `previous_changes`, `reload`).

* 17 scenarios × 12 sequences: loaded, loaded with nil columns, `new` (full, empty, by alias), `create!`, partial
  select, partial select with `AS` extras, `select(:id, :full_name)`, STI subclass and via parent, `becomes`,
  `find_by_sql` with an extra column, `readonly`, `includes(:notes)`, `dup`, `freeze`. The model has string,
  integer, boolean, datetime with µs, date, decimal, float, JSON-serialized text, YAML `Array` text, `json`, a
  non-deterministic and a deterministic encrypted attribute, binary, an enum, `alias_attribute`, two virtual
  attributes with defaults (one a proc), and an STI subclass with its own attribute.
* Payloads: Marshal (7.1 format, and 6.1 format from 8.1) and MessagePack, clean and dirty, of loaded, new, partial,
  STI, `includes` and created records, dumped by **8.1** (`71e963ed1b`), **main** and the **fix**, then loaded and run
  through every sequence on each tree. 66 payload files per adapter.
* SQLite and PostgreSQL 17. Time frozen with `travel_to`, ciphertext shown decrypted, object addresses masked.

Result ([sha256](results/probe-sha256.txt), main's output [SQLite](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/l3/results/probe-sqlite-main.txt.gz),
[PG](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/l3/results/probe-pg-main.txt.gz)): main, main2 and the fix print byte-identical output on both adapters (8,274 and
8,295 lines).

Unrelated finding, same on main and the fix: records dumped by 8.1.4.1 in the **6.1 format** fail on main. A loaded
record raises `ArgumentError: undefined class/module ActiveRecord::Result::IndexedRow` on `Marshal.load`; a new
record loads, but `save` raises `NoMethodError: undefined method 'transform_row' for an instance of Hash`
([repro](marshal_6_1_repro.rb); 8.1 loads and saves both). Main's 6.1 fixtures were dumped by Rails 6.1 and pass.
tenderlove's open #59249 removes 6.1 loading. Not part of this change. Investigated afterwards: intended and
documented, not built ([census 9](../../../docs/upstream/rails-main-census-9.md#records-in-the-61-marshal-format-from-81-not-a-lead)).

## Tests on the fix

* Active Model: 1,269 runs, 5,633 assertions, 0 failures, 0 errors.
* Active Record SQLite: 10,375 runs, 0 failures, 4 errors in `sqlite_rake_test` from a missing `sqlite3` CLI;
  15/15 once installed.
* Active Record PostgreSQL 17: 11,298 runs, 40,907 assertions, 0 failures, 0 errors, 31 skips.
* RuboCop 1.90.0 (Rails' config) on `attribute_set.rb`: no offenses. `git diff --check` clean. No comments added.
* GitHub Actions on the fork (devcontainer smoke test, rails-new-docker): green on `52587b6f5d`.
* No new test: the contract (same Hash, same attribute state) is covered by the existing marshal, MessagePack,
  before-type-cast and encryption tests, and a plausible regression (dropping `materialize`) is what the probe
  above catches; a unit test for it would have to assert on internal state.
* Merged with K1 (`thomasklemm/lazy-indexed-keys`, `bbdd9945d3`): no conflict; Active Model 1,269 runs and the AR
  marshal, MessagePack, dirty, attribute-methods, serialized-attribute and encryption files (563 runs) pass.

## Measurement

[attr_bench.rb](attr_bench.rb) under [run.sh](run.sh), the K1 harness: one process per tree, width and mode, stock
Valgrind 3.24 Callgrind client requests (`bench/upstream/k1/irwin.c`) around each window of N=200 calls after 100
warmup calls (under YJIT, until three warm windows compile nothing), `GC.start` then `GC.disable` around the window,
census fixed heap (`RUBY_GC_HEAP_{0..4}_INIT_SLOTS`), the `_empty` window subtracted. Table as census 9's
`attr_micro.rb`: `id`, `type`, data columns cycling string, integer, boolean, datetime, float, text, and timestamps;
Marshal format 7.1 on every tree. Trees: 8.1 (`71e963ed1b`), main and main2 (A/A, both `50c54eed06`), fix.
Tables: [interp](results/sweep-interp.md), [yjit](results/sweep-yjit.md) ([table.rb](table.rb)); raw:
[results/raw/sweep](results/raw/sweep).

Interpreter, fix against main (A/A = largest |main2 − main| of these rows at that width):

| interp | 6 cols | 30 cols | 100 cols | 300 cols |
|---|---:|---:|---:|---:|
| `Marshal.dump(record)` | −15.9% | −15.4% | −15.2% | −15.3% |
| `find` then `Marshal.dump` | −3.2% | −4.6% | −5.2% | −5.4% |
| MessagePack dump | −25.1% | −27.1% | −27.7% | −28.1% |
| `attributes_for_database` | −42.2% | −34.3% | −33.1% | −32.7% |
| `attributes_before_type_cast` | −53.2% | −44.4% | −43.1% | −42.7% |
| `find`, dump, `save` | −1.8% | −2.3% | −2.4% | −2.5% |
| `find`, reader, `#attributes`, `Marshal.load` | ±0.1% | ±0.1% | ±0.1% | ±0.1% |
| A/A | ≤ 0.21% | ≤ 0.26% | ≤ 0.08% | ≤ 0.05% |

Objects: 3 fewer per call (4 → 1 for each Hash; 28 → 25 per `Marshal.dump` at 30 columns).

Against 8.1, the fix recovers 60–70% of main's `Marshal.dump` regression on a warm record, not all of it:
`Marshal.dump` main +29.6% / +33.3% / +34.0% / +33.9% vs 8.1 at 6/30/100/300 columns, fix +9.1% / +12.8% / +13.7% /
+13.5%; MessagePack dump main +52% to +87%, fix +14% to +35%. What remains is the walk itself: 8.1 runs one C
`Hash#transform_values`, main (with or without the fix) a Ruby loop over the indexes. `find` then `Marshal.dump` is
+21.2% / +3.7% / −2.0% / −4.3% on main against 8.1 and +17.3% / −1.0% / −7.1% / −9.5% with the fix, since loading is
much cheaper on main.

YJIT, fix against main, only cells where main, main2 and the fix all compiled nothing in the measured window
(the others are `rej` in [sweep-yjit.md](results/sweep-yjit.md)):

| yjit | 6 cols | 30 cols | 100 cols | 300 cols |
|---|---:|---:|---:|---:|
| `Marshal.dump(record)` | −15.8% | −15.7% | −16.1% | −15.8% |
| MessagePack dump | rej | −34.8% | −36.2% | −36.8% |
| `attributes_for_database` | −56.7% | −46.1% | −45.4% | −44.6% |
| `attributes_before_type_cast` | −58.8% | −48.3% | −47.3% | −46.9% |
| `find` then MessagePack dump | −7.6% | −7.8% | rej | −9.4% |
| `find`, reader, `#attributes`, `Marshal.load` (flat cells) | −0.3% to +0.1% | ±0.1% | ±0.1% | ±0.0% |
| A/A | ≤ 1.67% | ≤ 0.41% | ≤ 0.84% | ≤ 0.40% |

At 6 columns the A/A reaches 1.67% (`find` then MessagePack dump); the warm-record rows are far outside it.

### Ruby master × ZJIT (opus review, 2026-11-14)

Measured in the second review ([thread T-01a1da62](https://ampcode.com/threads/T-01a1da62-b789-701f-bfba-2a80985ad208))
on Ruby master `9aa0898240` (`--enable-yjit --enable-zjit`, `-O3`), the pin K1's pass used; same harness (now with
K1's ZJIT gate: warmup until three windows in a row compile no ISEQ and take no new side exit), census heap, N=200,
trees main, main2 (A/A) and the fix. Master has no invalidation count, so this is an observation: the JIT column is
compiled ISEQs + side exits in the measured window for main / main2 / fix; every window spent 0 ns invalidating.
Raw: [results/master](results/master) (one run; `rep1`–`rep3` repeat `find` at 300 columns).

| Ir per call | ZJIT main | A/A | fix | JIT | interp main | A/A | fix | objects main → fix |
|---|---:|---:|---:|---|---:|---:|---:|---:|
| **30 cols** `Marshal.dump(record)` | 312,716 | −0.06% | **−16.3%** | 0/0/0 | 374,901 | +0.10% | **−15.0%** | 28 → 25 |
| MessagePack dump | 143,034 | +0.20% | **−35.5%** | 0/0/0 | 211,181 | +0.02% | **−26.8%** | 23 → 20 |
| `attributes_for_database` | 110,874 | +0.11% | **−45.8%** | 0/0/0 | 169,063 | +0.12% | **−33.4%** | 4 → 1 |
| `attributes_before_type_cast` | 96,108 | +0.12% | **−50.3%** | 0/0/0 | 125,582 | +0.16% | **−44.3%** | 4 → 1 |
| `find` then `Marshal.dump` | 698,461 | rej | −3.2% | 0/26/0 | 1,224,073 | +0.03% | −4.6% | 145 → 142 |
| `find` | 203,786 | −0.01% | −0.09% | 0/0/0 | 408,585 | −0.01% | +0.04% | 70 → 70 |
| `Marshal.load` | 200,478 | +0.28% | −0.18% | 0/0/0 | 233,597 | −0.09% | −0.04% | 80 → 80 |
| **300 cols** `Marshal.dump(record)` | 3,196,493 | rej | **−12.3%** | 0/32/0 | 3,498,234 | −0.02% | **−14.9%** | 163 → 160 |
| MessagePack dump | 1,529,907 | +0.01% | **−26.7%** | 0/0/0 | 1,903,344 | −0.04% | **−27.4%** | 68 → 65 |
| `attributes_for_database` | 1,320,120 | −0.12% | (−31.2%) | 6/0/0 | 1,644,376 | −0.04% | **−31.8%** | 4 → 1 |
| `attributes_before_type_cast` | 935,988 | +0.09% | **−49.1%** | 0/0/0 | 1,204,954 | −0.05% | **−42.8%** | 4 → 1 |
| `find` then `Marshal.dump` | 5,541,481 | −0.03% | −8.8% | 0/0/0 | 9,589,421 | −0.01% | −5.4% | 820 → 817 |
| `find` (3 repeats, median) | 1,044,568 | +0.01% | +0.02% | 0/0/0 | 1,761,308 | −0.06% | −0.06% | 205 → 205 |
| `Marshal.load` | 1,820,013 | −0.06% | −0.07% | 0/0/0 | 2,001,294 | −0.04% | −0.04% | 665 → 665 |

No ZJIT loss. `rej` marks an A/A cell where main2 compiled in the window; the parenthesized 300-column
`attributes_for_database` cell is main's window compiling 6, so it is not a flat comparison. The first 300-column
`find` run read fix +0.62% with all three windows flat; three fresh repeats give fix −0.01% / +0.08% / +0.01% against
main (one main2 repeat compiled 26 and is left out of the A/A), so that run was process noise, not the change, which
`find` does not reach. A/A over flat cells: ≤ 0.28% at 30 columns (`Marshal.load`), ≤ 0.12% at 300.

## K1 and L3 together (opus review, 2026-11-14)

K1 (`thomasklemm/lazy-indexed-keys`, `bbdd9945d3`) and the fix merge without conflict (`675c0fb913`,
[patch](results/k1l3/k1l3.patch)). K1 drops `materialize`'s second walk over the type keys; L3 keeps `materialize`
and only reads what it built, so neither changes what the other relies on.

* **Exact.** [probe.rb](probe.rb) with payloads dumped by main, the fix and K1+L3, on SQLite (7,544 lines) and
  PostgreSQL 17 (7,565): main, main2, fix, K1 and K1+L3 print byte-identical output
  ([sha256](results/k1l3/probe-sha256.txt)). Control: K1+L3 without `materialize` in `values_for_database` changes
  6,151 lines.
* **Additive, no overclaim.** Ruby 4.0.9 interpreter ([raw](results/k1l3/interp-4.0.9)): the warm-record rows are
  L3's alone (K1 alone ±0.16%), and L3 saves the same share on top of K1 as on main. `find` then dump is where both
  act, since `find` leaves the set unmaterialized; there the two savings add up.

| interp 4.0.9, fix vs main | 30 cols: L3 | K1 | K1+L3 | L3 on top of K1 | 300 cols: L3 | K1 | K1+L3 | L3 on top of K1 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `Marshal.dump(record)` | −15.2% | −0.2% | −15.4% | −15.3% | −15.2% | −0.1% | −15.2% | −15.2% |
| MessagePack dump | −26.9% | +0.1% | −27.1% | −27.2% | −28.0% | +0.1% | −28.0% | −28.1% |
| `attributes_for_database` | −34.1% | +0.1% | −34.3% | −34.3% | −32.6% | +0.2% | −32.6% | −32.7% |
| `attributes_before_type_cast` | −44.1% | −0.0% | −44.4% | −44.4% | −42.6% | +0.1% | −42.7% | −42.8% |
| `find` then `Marshal.dump` | −4.6% | −4.6% | −9.2% | −4.8% | −5.5% | −5.9% | −11.3% | −5.7% |
| `find` then MessagePack dump | −5.3% | −5.3% | −10.5% | −5.5% | −6.5% | −7.0% | −13.4% | −6.9% |
| `find`, dump, `save` | −2.1% | −13.7% | −16.0% | −2.6% | −2.5% | −16.3% | −18.7% | −2.9% |
| `find`, `#attributes`, `Marshal.load` | ≤ 0.18% | ≤ 0.23% | ≤ 0.30% | | ≤ 0.04% | ≤ 0.04% | ≤ 0.08% | |
| A/A (main2) | ≤ 0.13% | | | | ≤ 0.06% | | | |

K1's own cases at 30 columns with L3 merged ([raw](results/k1l3/k1-cases), K1's harness): `changed?` −37.0% (K1)
→ −37.0% (K1+L3), `serializable_hash` −35.2% → −35.0%, `update!` −18.3% → −18.3%, `find` then `save` −19.0% →
−19.0%, `find` then `dup` −4.8% → −4.8%, `find` −0.2% → −0.3%, `new` +0.0% → −0.0%. L3 changes none of K1's claims.

Ruby master, 30 columns ([raw](results/master)): ZJIT, K1+L3 against main `Marshal.dump` −16.0%, MessagePack dump
−35.6%, `attributes_for_database` −45.8%, `attributes_before_type_cast` −50.3%, `find` then `Marshal.dump` −11.0%
(L3 −3.2%, K1 −7.0%), every window of main, the fix and K1+L3 flat. Master interpreter: −14.8%, −26.5%, −33.1%,
−44.2%, `find` then `Marshal.dump` −9.1% (L3 −4.6%, K1 −4.3%). On master's interpreter K1 alone reads +0.3% to
+0.5% on the four warm-record rows, which call neither `keys` nor `materialize` (A/A ≤ 0.16%); this is the shift
K1's own pass saw in `new` on master and traced to ID-table lookups, it is K1's, and it does not show on 4.0.9 or
under ZJIT.

## Concurrency, frozen records and Ractors (opus review, 2026-11-14)

[concurrency_probe.rb](concurrency_probe.rb), Ruby 4.0.9, main and the fix: 200 freshly loaded records, each hit by
8 threads at once, half calling `attributes_for_database` and half `attributes_before_type_cast`, with a type whose
cast and serialize yield the GVL. Neither tree locks `materialize`, so a thread that finds `@materialized` false runs
it too; with a yield injected between finding a slot empty and storing its attribute, both trees build the same
30,800 slots twice. Every result equals a single-threaded call on both trees, in content and key order; 0 errors.
The fix adds no new window: main read each slot of `@attributes` once to copy it, the fix reads each slot once in its
walk, and a slot never goes back to `nil`, so a thread past its own `materialize` sees every slot built. What is
racy (a concurrent build replacing a slot whose `value_for_database` another thread already memoized, so an
encrypted attribute can dump a second ciphertext) is in `materialize` and the same on main.

Frozen records: `freeze` materializes before freezing the Array, so both calls only read; frozen clean and frozen
dirty records return the same Hashes on both trees. Ractors: a set made shareable after one `attributes_for_database`
call returns both Hashes inside a Ractor (22 keys); a cold one raises `FrozenError` from `Attribute`'s memoization on
main and the fix alike.

## Overlap (2026-11-14)

* #59141's thread (body, 24 comments, 18 reviews, 24 review comments, read in full): tenderlove's announced follow-ups are removing `IndexedRow`
  for ORM queries (byroot: keep it for `exec_query`), a width-based backing strategy, decoupling `becomes`,
  index-based generated writers and other generated methods, and removing 6.1 Marshal (#59249). On `#attributes`
  he suggested a Hash-like wrapper; czj's row-reading `to_hash` went in instead. Nobody mentions
  `values_for_database`, `values_before_type_cast`, `attributes_for_database`, MessagePack or the cost of dumping;
  Marshal comes up only as restoring and later removing 6.1 support, and whether the `UNSET` sentinel leaks into Marshal or YAML dumps.
* Open PRs touching these files: kamipo's #58380 (`StoreAttribute`, edits `attribute_set.rb` but not these methods),
  tenderlove's #59249 (6.1 Marshal loading; `builder.rb` and tests), tenderlove's draft #53344 (old refactoring,
  already conflicts with main in six files), ikraamg's #58002 (`builder.rb`). `git merge-tree` of each with the fix
  conflicts in exactly the files it already conflicts in with main. hasannadeem's #59684 only adds a PG MessagePack
  test.
* GitHub search of open rails/rails PRs and issues for `values_for_database`, `attributes_for_database` and
  `attributes_before_type_cast`: #51420 (`Model` type), #58614 (bytea), #59684 and issue #59682 (PG arrays in
  MessagePack); none touches this path.
* If tenderlove removes `IndexedRow` from ORM loads or changes `@attributes`' `nil` convention, `attributes` gets
  cheaper by itself and this override becomes unnecessary. Neither is in an open PR.

## benchmark-ips for the body (2026-11-17)

The body leads with [l3_ips.rb](l3_ips.rb) (a 30-column table: 9 × string, integer, boolean, `id` and timestamps)
under YJIT, Ruby 4.0.9, on this orb (2 cores), pinned to core 1 by [ips_rounds.sh](ips_rounds.sh): 6 rounds of main,
the fix and main2 (a second checkout of main, the A/A), interleaved. Raw: [l3_ips_aa.txt](l3_ips_aa.txt); best
rounds by [ips_best.rb](ips_best.rb):

| best of 6, i/s | main | fix | main2 (A/A) |
|---|---:|---:|---:|
| `Marshal.dump` | 37,427 | 45,888 (+22.6%) | 36,021 (−3.8%) |
| `attributes_for_database` | 92,856 | 165,488 (+78.2%) | 92,600 (−0.3%) |

Every fix round beats every main and main2 round on both rows (slowest fix 42,689 and 156,953 i/s against the fastest
main 37,427 and 92,856). The body shows main's and the fix's best rounds. Its ZJIT sentence and the A/A sentence went
to this record (DECISIONS: the body names no other Ruby; A/A stays in the record).

## Rerun

```
Trees under ~/l3 (git worktree add --detach from a blobless rails clone), bundles ~/l3/suite-TREE (BUNDLE_PATH=~/l3/gems),
irwin.so built from bench/upstream/k1/irwin.c into ~/l3/ext.
N=200 WARM=100 bench/upstream/l3/run.sh OUT TREE WIDTH interp|yjit [CASE...]
FIX=fixA ruby bench/upstream/l3/table.rb OUT interp|yjit
RAILS=~/l3/TREE BUNDLE_GEMFILE=~/l3/suite-TREE/Gemfile [ADAPTER=postgresql] ruby bench/upstream/l3/probe.rb dump DIR
RAILS=~/l3/TREE BUNDLE_GEMFILE=~/l3/suite-TREE/Gemfile [ADAPTER=postgresql] ruby bench/upstream/l3/probe.rb probe DIR...
RAILS=~/l3/TREE BUNDLE_GEMFILE=~/l3/suite-TREE/Gemfile [ADAPTER=postgresql] ruby bench/upstream/l3/review_probe.rb > TREE.txt
Master: Ruby 9aa0898240 in ~/w/ruby-master, bundles ~/l3/suiteM-TREE (activesupport, activemodel, activerecord, sqlite3,
msgpack; BUNDLE_PATH=~/l3/gemsM), irwin.so built for it in ~/l3/extM:
RUBY_BIN=~/w/ruby-master/bin SUITE=suiteM BUNDLE_PATH=~/l3/gemsM IRWIN_DIR=~/l3/extM \
  N=200 WARM=100 bench/upstream/l3/run.sh OUT TREE WIDTH zjit|interp [CASE...]
K1+L3: git merge of the two branches into ~/l3/k1l3; K1's cases with bench/upstream/k1/run.sh, its tree paths
pointed at ~/l3. BUNDLE_GEMFILE=~/l3/suite-TREE/Gemfile ruby bench/upstream/l3/concurrency_probe.rb
(YIELD_IN_STORE=1 or 2 injects yields into store or before default_attribute).
benchmark-ips: trees ~/ips/{main,main2,l3,l6} (worktrees of 50c54eed06, 52587b6f5d, 641c84c43a), each with
~/ips/b-TREE/Gemfile (activesupport, activemodel, activerecord by path, sqlite3, msgpack, benchmark-ips; BUNDLE_PATH ~/ips/gems):
bench/upstream/l3/ips_rounds.sh $PWD/bench/upstream/l3/l3_ips.rb l3 6 --yjit > OUT; ruby bench/upstream/l3/ips_best.rb OUT
```

## Rebuild on main 088fc0cf61 (2026-11-27)

Cherry-picked cleanly onto `088fc0cf61` as `f70d3e0917` (patch-id equal to `cf1607c76d`). Since `f785381cca`, main
changed `attribute_set.rb` only through #59800 (`#keys` and `materialize` no longer merge type keys);
`values_for_database`, `values_before_type_cast` and `LazyIndexedAttributeSet#attributes` are unchanged, so main still
copies the row. Raw data: [results/rebuild-2026-11-27](results/rebuild-2026-11-27).

Body numbers, `script/upstream-bench`, Ruby 4.0.9 ([body/l3_body.rb](body/l3_body.rb)):

| 30 columns | interp main → branch | A/A | YJIT main → branch | A/A |
| --- | ---: | ---: | ---: | ---: |
| `Marshal.dump` | 319,572 → 260,103 (−18.6%) | 0.15% | 259,729 → 213,668 (−17.7%) | 0.08% |
| `attributes_for_database` | 161,641 → 102,578 (−36.5%) | 0.02% | 107,195 → 61,187 (−42.9%) | 0.19% |
| `attributes_before_type_cast` | 124,157 → 69,743 (−43.8%) | 0.11% | 95,343 → 50,911 (−46.6%) | 0.22% |
| MessagePack dump | 190,579 → 131,109 (−31.2%) | 0.04% | 129,953 → 84,046 (−35.3%) | 0.03% |

Every YJIT window JIT-flat ([L3-2026-11-27](body/L3-2026-11-27/table.md)). Interpreter at 6 and 102 columns
([L3-w6](body/L3-w6-2026-11-27/table.md), [L3-w102](body/L3-w102-2026-11-27/table.md)): Marshal.dump −14.6% / −19.9%,
MessagePack −24.2% / −33.5%, attributes_for_database −39.9% / −36.4%, attributes_before_type_cast −49.8% / −42.7%,
A/A ≤ 0.07%. Objects: attributes_for_database 4 → 2, attributes_before_type_cast 4 → 1, Marshal.dump 16 → 14.

Ruby master `f3e180b5eb` × ZJIT ([L3-master-zjit](body/L3-master-zjit-2026-11-27/table.md)): −19.2% / −47.4% /
−50.0% / −39.7% (A/A ≤ 0.33%). The tool prints "not JIT-flat" because master's `RubyVM::ZJIT.stats` has no
`invalidation_count`; compiled ISEQs, failed ISEQs and side exits are unchanged in every window. No ZJIT loss.

benchmark-ips for the body (the body's script, `l3_ips.rb`, byte-identical), YJIT, 6 interleaved rounds of main, L3
and main2 (a second worktree of `088fc0cf61`) on core 1 with `results/fix-snapshot-2026-11-25/ips_rounds.sh`
([body-ips.txt](results/rebuild-2026-11-27/body-ips.txt)): best rounds Marshal.dump 37,337 → 42,863 i/s (+14.8%),
attributes_for_database 93,220 → 153,856 (+65.0%); main2 −1.6% and −2.3%.

Exactness and suites on `f70d3e0917`: thermos-sol's `exactness_extension.rb` (718 lines) identical on main and head on
SQLite and PostgreSQL 17 ([sha256](results/rebuild-2026-11-27/extended-probe-sha256.txt)); Active Model 1,277 runs,
Active Record SQLite 10,460 and PostgreSQL 17 11,392 runs, 0 failures; the 4 SQLite errors needed the `sqlite3` CLI
and `sqlite_rake_test.rb` passes once it is installed ([suites.txt](results/rebuild-2026-11-27/suites.txt)).

## Snapshot fix for `values_before_type_cast` (2026-11-27)

thermos-sol on `f70d3e0917` showed that `values_before_type_cast` read the live attribute Array, and that
`Attribute::UserProvidedDefault#value_before_type_cast` runs a callable default: a default that assigns a later
attribute changed the returned Hash (main David, head Mary;
[repro](results/review-thermos-sol-2026-11-27/callable_default_repro.rb)). `41af869c78` reads from
`@attributes&.dup` there too, adds a callable-default test (fails on `f70d3e0917`, passes on main and head) and
asserts the record's value in the first test. Both methods now allocate 2 objects instead of 4.

On `41af869c78` ([results/rebuild2-2026-11-27](results/rebuild2-2026-11-27)): the 718-line extended probe is identical
to main on SQLite and PostgreSQL 17 and the repro prints David; Active Model 1,277, Active Record SQLite 10,461 and
PostgreSQL 17 11,393 runs, 0 failures.

Callgrind, 30 columns ([body/L3b-2026-11-27](body/L3b-2026-11-27/table.md)):

| | interp main → branch | A/A | YJIT main → branch | A/A |
| --- | ---: | ---: | ---: | ---: |
| `Marshal.dump` | 319,455 → 259,947 (−18.6%) | 0.04% | 259,976 → 213,977 (−17.7%) | 0.03% |
| `attributes_for_database` | 161,916 → 102,716 (−36.6%) | 0.14% | 107,019 → 61,088 (−42.9%) | 0.15% |
| `attributes_before_type_cast` | 124,061 → 65,797 (−47.0%) | 0.03% | 95,748 → 51,169 (−46.6%) | 0.59% |
| MessagePack dump | 190,762 → 131,188 (−31.2%) | 0.08% | 130,282 → 84,461 (−35.2%) | 0.09% |

benchmark-ips for the body, YJIT, 6 full interleaved rounds of main, L3 and main2 on core 1
([body-ips.txt](results/rebuild2-2026-11-27/body-ips.txt)): best rounds Marshal.dump 36,872 → 44,549 i/s (+20.8%),
attributes_for_database 91,454 → 160,185 (+75.2%); main2 −0.4% and −0.6%. Every L3 round is above every main round
(slowest L3 40,053 and 132,956 against the fastest main 36,872 and 91,454). The earlier `rebuild-2026-11-27/body-ips.txt`
kept only 3 complete rounds, as thermos-sol noted; it is superseded. The 6/102-column and master × ZJIT runs above are
from `f70d3e0917` and were not repeated.

## Shared helper (2026-11-27)

thermos-sol on `41af869c78` asked to fold the two overrides into one private `attributes_to_hash` helper with an
explicit block (DECISIONS readability gate: duplicated method). `319e55a661` does exactly that; tests unchanged.
On it ([results/rebuild3-2026-11-27](results/rebuild3-2026-11-27)): extended probe (718 lines) and review probe (676)
identical to main on SQLite and PostgreSQL 17, the callable-default repro returns David, Active Model 1,277, Active
Record SQLite 10,461 and PostgreSQL 17 11,393 runs, 0 failures.

Callgrind, 30 columns ([body/L3c-2026-11-27](body/L3c-2026-11-27/table.md)):

| | interp main → branch | A/A | YJIT main → branch | A/A |
| --- | ---: | ---: | ---: | ---: |
| `Marshal.dump` | 319,622 → 268,058 (−16.1%) | 0.03% | 259,698 → 215,645 (−17.0%) | 0.00% |
| `attributes_for_database` | 161,606 → 110,739 (−31.5%) | 0.04% | 107,006 → 63,174 (−41.0%) | 0.02% |
| `attributes_before_type_cast` | 124,089 → 74,278 (−40.1%) | 0.00% | 95,368 → 52,537 (−44.9%) | 0.16% |
| MessagePack dump | 190,789 → 139,355 (−27.0%) | 0.01% | 130,232 → 86,191 (−33.8%) | 0.35% |

The block call costs about 8,000 instructions per call in the interpreter against the two separate methods (86% of the
gain kept); under YJIT the difference is about 2,000. benchmark-ips, YJIT, 6 full interleaved rounds
([body-ips.txt](results/rebuild3-2026-11-27/body-ips.txt)): Marshal.dump 36,143 → 43,776 i/s (+21.1%),
attributes_for_database 92,570 → 150,662 (+62.8%); main2 +0.5% and −4.7%. Every L3 round is above every main round
(slowest L3 39,560 and 136,396 against the fastest main 36,143 and 92,570).

## Wall-time follow-ups (2026-11-27)

On head `319e55a661` against main `088fc0cf61`, `script/upstream-bench --wall 30` (30 rounds of fresh
main/branch/main2 processes on one core, 95% bootstrap intervals). Every wall window is JIT-flat. The tool now gates
ZJIT on `invalidation_time_ns`, so master's missing `invalidation_count` no longer leaves the cells ungated.

Ruby master `f3e180b5eb` × ZJIT, `l3_body.rb`, 30 columns ([L3-master-zjit-wall](body/L3-master-zjit-wall-319e55a661/table.md);
replaces the ungated run on `f70d3e0917`):

| | Instructions | A/A | Wall | A/A |
| --- | ---: | ---: | ---: | ---: |
| `Marshal.dump` | −18.3% | 0.17% | −16.9% [−17.3, −16.5] | +0.2% [−0.2, +0.5] |
| `attributes_for_database` | −45.8% | 0.15% | −46.6% [−46.9, −46.4] | +0.4% [−0.6, +1.4] |
| `attributes_before_type_cast` | −47.9% | 0.04% | −49.9% [−50.1, −49.5] | +0.6% [−0.3, +1.4] |
| MessagePack dump | −38.2% | 0.01% | −34.3% [−34.6, −33.9] | +0.1% [−0.3, +1.5] |

The two 1 MiB cases from thermos-sol's sweep (−3.0% and −2.3% there, short and ungated), in
[`l3_large_values.rb`](body/l3_large_values.rb) on a 6-column table, `--warmup 300` (the objects pass and the default
3,000 warm-up calls run with GC off, which at 1 MiB per call ran out of the orb's 3.9 GB; the objects pass ran with
6 GB of swap added for the run):

| | YJIT, Ruby 4.0.9 | A/A | ZJIT, master `f3e180b5eb` | A/A |
| --- | ---: | ---: | ---: | ---: |
| `Marshal.dump`, 1 MiB string | −0.6% [−0.9, −0.2] | +0.3% [+0.1, +0.8] | −1.1% [−1.4, −0.7] | +0.1% [−0.5, +0.7] |
| `attributes_for_database`, 1 MiB serialized every call | −0.6% [−1.0, −0.2] | +0.1% [−0.2, +0.7] | −0.8% [−1.0, −0.3] | −0.3% [−0.5, +0.0] |

([YJIT](body/L3-large-yjit-wall-319e55a661/table.md), [ZJIT](body/L3-large-zjit-wall-319e55a661/table.md).) No
loss: no cell has a change interval excluding 0 in the slower direction. The YJIT `Marshal.dump` cell's A/A interval
excludes 0, so the tool makes no claim there; the other three are small gains, as expected when copying a 1 MiB value
dominates the call. Nothing changes on the PR.
