# ZJIT census 14: Rails main 439aad5ac9 on Ruby master, interpreter, YJIT and ZJIT (2026-11-30)

The ZJIT part of census 14: census 12's apps on Rails main and one Ruby master build, with ZJIT stats, Callgrind Ir,
wall time and allocations, each with an A/A control. The goal: find hot Rails paths where ZJIT does worse than
YJIT or the interpreter, find out why, and record who owns each fix. Nothing was opened, posted or commented on.

**Result.** ZJIT on master is **faster than the interpreter everywhere** (Ir −21% to −44%) and **slower than YJIT
on all seven apps**: Ir +3.7% to +12.2% (worst Writebook +12.2%, Hackatime +11.4%), wall time +6.8% to +14.7%
on the six apps with a JIT-flat YJIT measurement (Writebook +14.7%; CASA +3.2% ungated). Four wall A/A cells fail
(below), so the wall ratios carry ± their A/A; the JIT Ir A/As are ≤ 0.38% outside Blog. The cause is the one
round 3 found: ZJIT sends dynamically 1.6–3.1× as often as YJIT (polymorphic and megamorphic sends, ivar reads
without a profile, `send`, `(...)`, protected sends, block arguments). Every family at the top maps to a commit on
k0kubun's `zjit-headline8` or an open PR. New this round:

* **Composite: two collector shapes.** The top Rails site in all seven apps is a generic ivar read in
  `Arel::Collectors::Composite#<<`. It comes from two Composite shapes: `cacheable_query` sets `retryable=` and
  never `preparable=`. ZJIT pays +37% over YJIT on that path in a micro; headline8 fixes it (below YJIT).
  Defining both ivars in `initialize` would also save 8% in the interpreter, a Rails-side shape that helps all
  three modes, but too small an app effect to open.
* **Three ZJIT leads queued** ([zjit-iseq-leads](zjit-iseq-leads.md#queue-which-leads-are-free-2026-11-03)): SN1
  `new` on a String subclass (free; ZJIT lacks the interpreter's `rb_str_s_new` branch, +1 Hash and +278 Ir per
  `SqlLiteral.new(s, retryable:)` over YJIT), RA1 the empty rest Array of `initialize(*)` (covered by k0kubun's
  `zjit-rest-alloc-elim`), GSM1 `super` sites that side-exit on every call (covered by k0kubun's
  `zjit-sfr-exp/exit-policy`).
* **No correctness problem.** Every run finished, interpreter and ZJIT give identical SQL on all 64 workloads,
  and no crash was seen. Our Shopify/ruby#1101 (`Hash.new` skipped a refinement of `Hash#initialize` only in the
  JITs) no longer diverges: on this master the interpreter skips it too.

## Pins and method

* **Ruby:** ruby/ruby master [`0d399335b7`](https://github.com/ruby/ruby/commit/0d399335b7) (2026-11-27 16:40 UTC),
  the build of earlier ZJIT records: `./configure --prefix=$HOME/rubies/master-0d399335b7 --enable-zjit
  --enable-yjit --disable-install-doc --with-baseruby=<4.0.9> optflags=-O3` (Rust 1.100.1, GCC 14.2.0 Debian),
  built by [`zjit_gap_bet/setup.sh ruby`](../../bench/upstream/zjit_gap_bet/setup.sh); `ruby 4.1.0dev
  (2026-11-27T16:40:23Z HEAD 0d399335b7) +PRISM [x86_64-linux]`. Interpreter, YJIT and ZJIT all run on this
  binary. **4.0.10** (the DECISIONS pin) was checked first: its `zjit/src/stats.rs` (tag `v4.0.10`) has no
  `compiled_side_exit_count`, so the harness's JIT-flat gate can't run on it, as
  [rk3/delegate](../../bench/upstream/rk3/delegate/README.md) found.
* **Headline:** k0kubun/ruby `zjit-headline8` [`58ce40c2ca`](https://github.com/k0kubun/ruby/commit/58ce40c2ca)
  (2026-11-28), 102 commits on master, same configure, used only for micros and ownership.
* **Rails main** [`439aad5ac9`](https://github.com/rails/rails/commit/439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7)
  (ls-remote 2026-11-30).
* **Apps:** census 12's eight, `script/census setup --corpus censusz14 --rails 439aad5ac9… --ruby
  ~/rubies/master-0d399335b7 --ruby-overlays fixtures/corpus/frontier-master`
  ([setup.sh](../../bench/upstream/census14z/setup.sh)). Seven ran (Blog, Writebook, PingCRM, Redprints CFP,
  react-starter-kit, CASA, Hackatime; 64 workloads). **CodeTriage is a gap:** bluecloth 2.2.0 does not compile on
  4.1 (`Data_Wrap_Struct`, `OBJ_INFECT` removed; [ruby-master-round-3](ruby-master-round-3.md) row 1). Not forced.
* **Database state:** every measured process starts from the state setup left
  ([db.sh](../../bench/upstream/census14z/db.sh): SQLite files copied back, PostgreSQL databases recreated from a
  template). Fixed heap `RUBY_GC_HEAP_INIT_BYTES=32 MiB` everywhere.
* **ZJIT flags:** `--zjit-exec-mem-size=512 --zjit-mem-size=1024` in every stats, Callgrind and wall run.

| pass | labels | what |
| --- | --- | --- |
| allocations | `c14a`, `c14a2` | `script/census run --aa --modes interp,zjit`, `CENSUS_WARMUP=200`, objects per op ([phases.sh](../../bench/upstream/census14z/phases.sh)) |
| ZJIT stats | `c14z1`, `c14z2` | `--stats` with `--zjit-trace-exits --zjit-trace-exits-sample-rate=20 --zjit-trace-fallbacks-sample-rate=20`, F1's method |
| YJIT stats | `c14y1`, `c14y2` | `--stats` (`--yjit-stats=quiet`), same windows |
| Callgrind | `c14cg-a`, `c14cg-b` | `script/census run --callgrind`, one lane per app ([lane.sh](../../bench/upstream/census14z/lane.sh) `cg`): 60 warmup cycles, 15 warm windows of 2 cycles, one measured window (cycles 91–92 in every mode; the interpreter gets 90 warmup cycles instead of the windows) |
| wall | `rNN-MODE-{a,b}` | `script/census run --wall`, [wall_all.sh](../../bench/upstream/census14z/wall_all.sh): 4 lanes pinned to CPUs 2, 6, 10, 14 (every other physical core; siblings and the cores between idle), PostgreSQL and Redis on CPUs 0–1, apps one after another per lane; per round 6 fresh processes, interpreter, YJIT and ZJIT twice each (the twins are the A/A), order I Y Z Z Y I / Z Y I I Y Z; 30 warm and 20 timed windows of about 0.5 s (5 cycles CASA and Hackatime, 10 Writebook, 25 the others); GC on, fixed heap; 6 rounds, CASA 4 |

The orb is an a1.xxlarge: **Intel(R) Xeon(R) Processor @ 2.60GHz**, 16 vCPUs as 8 cores × 2 threads, 54 MiB L3
(`lscpu`, [machine-start.txt](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/census14z/data/wall-raw.tar.xz)).

## ZJIT stats

0 `compile_error_out_of_memory` in all 14 ZJIT stats runs; the largest code region was 69 MB (CASA).
**577 reasons pass F1's gate** (≥ 3 apps at ≥ 1 per op in both runs, ≤ 5% drift); full list in
[reasons.txt](../../bench/upstream/census14z/data/reasons.txt). Per op, mean of the two runs
([stats_table.rb](../../bench/upstream/census14z/stats_table.rb)):

| app | ZJIT dynamic sends/op | YJIT fallback sends/op (`num_send_dynamic`) | ZJIT side exits/op | YJIT side exits/op | ZJIT generic ivar reads/op | ZJIT ISEQs/op | code region MB | OOM |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 1008 | 505 | 28 | 7 | 1097 | 0.24 | 34 | 0 |
| casa | 23846 | 14955 | 445 | 113 | 13583 | 0.52 | 69 | 0 |
| hackatime | 7283 | 3709 | 155 | 33 | 3201 | 0.18 | 52 | 0 |
| pingcrm | 1939 | 623 | 18 | 9 | 543 | 0.07 | 32 | 0 |
| react-starter-kit | 776 | 412 | 18 | 6 | 143 | 0.06 | 28 | 0 |
| redprints-cfp | 1140 | 565 | 35 | 7 | 458 | 0.08 | 38 | 0 |
| writebook | 19021 | 8909 | 57 | 84 | 12159 | 0.31 | 45 | 0 |

ZJIT sends dynamically 1.6–3.1× as often as YJIT on every app (round 3 found 1.5–2.2× on ruby-bench). Ranked by
apps reached, then the summed rate (all accepted, 7 apps each): `send_polymorphic_fallback` 26,308, getivar
`no_profile_missing_ic` 20,406, getivar `no_side_exits` 10,651, `send_megamorphic` 9,700, not-inlined `Hash#fetch`
6,601, `send_block_arg_not_nil` 3,942, `one_or_more_complex_arg_pass` 2,985, `invokeblock_not_specialized` 2,714,
`sendforward_not_specialized` 2,570, not-inlined `Hash#key?` 2,401 and `Array#fetch` 2,383, `send` as an optimized
method 1,750, `invokeblock_polymorphic_miss` 1,625, `need_permission` (protected) 1,310. Side exits: guard type
failures 323, `exit_exception_handler` 208, `guard_super_method_entry` 73 per op (summed over apps).

## Ir per operation

Callgrind, `script/census run --callgrind` ([cg_table.rb](../../bench/upstream/census14z/cg_table.rb)), M Ir per
operation without the compile, profiling and invalidation entry points (round 2's measure), twins a / b:

| app | interp M Ir a / b | YJIT a / b | ZJIT a / b | A/A interp, YJIT, ZJIT | **ZJIT/YJIT** | **ZJIT/interp** | YJIT/interp | ZJIT/YJIT total (with compile) | gates (YJIT a b, ZJIT a b) |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | --- |
| blog | 8.740 / 8.470 | 4.556 / 4.471 | 4.718 / 4.971 | 3.13%, 1.89%, 5.22% | **+7.3%** | **-43.7%** | -47.5% | +43.2% | fail fail, fail fail |
| casa | 124.572 / 124.514 | 93.321 / 93.371 | 98.097 / 98.118 | 0.05%, 0.05%, 0.02% | **+5.1%** | **-21.2%** | -25.0% | +6.0% | fail fail, fail fail |
| hackatime | 31.864 / 31.808 | 18.149 / 18.174 | 20.221 / 20.237 | 0.18%, 0.14%, 0.08% | **+11.4%** | **-36.5%** | -43.0% | +13.0% | fail fail, fail fail |
| pingcrm | 11.865 / 11.743 | 6.675 / 6.657 | 6.939 / 6.939 | 1.03%, 0.27%, 0.01% | **+4.1%** | **-41.2%** | -43.5% | +3.0% | fail fail, fail fail |
| react-starter-kit | 6.990 / 7.253 | 4.405 / 4.388 | 4.560 / 4.560 | 3.70%, 0.38%, 0.01% | **+3.7%** | **-36.0%** | -38.3% | -0.1% | fail fail, fail fail |
| redprints-cfp | 8.309 / 8.337 | 4.688 / 4.676 | 5.040 / 5.028 | 0.34%, 0.27%, 0.24% | **+7.5%** | **-39.5%** | -43.7% | +5.6% | fail fail, fail fail |
| writebook | 141.799 / 141.778 | 74.643 / 74.638 | 83.757 / 83.795 | 0.01%, 0.01%, 0.04% | **+12.2%** | **-40.9%** | -47.4% | +12.8% | fail fail, fail fail |

Every JIT window fails the JIT-flat gate (both JITs keep compiling a few ISEQs per window in these apps, lead F1-c),
which is why the steady measure leaves compilation out; the total-Ir column keeps it. Blog's operations are small
(4.5 M Ir), so its A/A is 1.9–5.2%, as in round 2; its ZJIT run `b` compiled inside the window (+43% with
compilation). Every other A/A is ≤ 0.38% under the JITs and ≤ 3.7% interpreted.

## Wall time per operation

[wall_table.rb](../../bench/upstream/census14z/wall_table.rb), ms per operation, the mean of each process's
JIT-flat timed windows; per round the mean of the twins; across rounds the geometric mean with a 95% bootstrap
interval ([wall-table.md](../../bench/upstream/census14z/data/wall-table.md)):

| app | rounds | interp ms/op | YJIT ms/op | ZJIT ms/op | **ZJIT/YJIT** [95%] | **ZJIT/interp** [95%] | YJIT/interp | A/A interp | A/A YJIT | A/A ZJIT | rejected windows (YJIT, ZJIT) |
| --- | ---: | ---: | ---: | ---: | --- | --- | --- | --- | --- | --- | --- |
| blog | 6 | 6.731 | 2.499 | 2.748 | **+9.9% [+7.6%, +13.7%]** | **-59.2% [-60.2%, -57.8%]** | -62.9% | +0.4% [-4.6%, +5.3%] | -0.1% [-4.5%, +4.1%] | +3.4% [-0.5%, +7.1%] | 118/240, 66/240 |
| hackatime | 6 | 22.895 | 15.560 | 16.612 | **+6.8% [+3.4%, +10.2%]** | **-27.4% [-29.5%, -25.6%]** | -32.0% | -0.3% [-5.3%, +5.3%] | -0.7% [-5.1%, +3.9%] | +0.9% [-4.1%, +5.5%] | 144/240, 39/240 |
| pingcrm | 6 | 5.695 | 3.264 | 3.499 | **+7.2% [+4.9%, +9.2%]** | **-38.6% [-40.6%, -36.3%]** | -42.7% | -5.5% [-12.6%, +3.0%] | -7.7% [-11.7%, -4.5%] | +3.5% [-0.2%, +7.1%] | 1/240, 0/240 |
| react-starter-kit | 6 | 3.275 | 1.859 | 2.039 | **+9.6% [+6.6%, +13.0%]** | **-37.8% [-39.5%, -35.5%]** | -43.2% | +1.6% [-4.3%, +9.8%] | -1.6% [-5.7%, +2.5%] | +0.7% [-3.4%, +5.8%] | 3/240, 3/240 |
| redprints-cfp | 6 | 3.860 | 1.984 | 2.229 | **+12.4% [+6.4%, +18.4%]** | **-42.2% [-46.1%, -38.2%]** | -48.6% | -3.2% [-11.3%, +3.1%] | -2.1% [-9.8%, +6.4%] | -0.0% [-3.9%, +4.5%] | 12/240, 16/240 |
| writebook | 5 | 13.972 | 7.535 | 8.641 | **+14.7% [+11.6%, +17.8%]** | **-38.2% [-40.5%, -35.5%]** | -46.1% | +5.3% [+2.0%, +8.1%] | -4.5% [-10.0%, +1.3%] | -3.6% [-6.7%, -1.4%] | 160/200, 0/200 |
| casa (ungated) | 4 | 48.552 | 35.469 | 36.595 | +3.2% [+1.6%, +5.8%] | -24.6% [-26.2%, -22.7%] | – | -3.7% [-7.2%, -0.2%] | -1.4% [-3.5%, +1.0%] | +0.9% [-1.5%, +3.3%] | 160/160, 34/160 |

Ungated rows average every timed window: their JIT kept compiling or invalidating in every window of some process.
ZJIT/YJIT with rejected windows included: blog +7.5%, hackatime +5.2%, pingcrm +7.3%, react-starter-kit +9.6%, redprints-cfp +12.1%, writebook +13.5%

* **ZJIT is slower than YJIT on every app** (+6.8% to +14.7%, every interval above 0) and **27–59% faster than the
  interpreter**, matching the Ir ranking within a few points (Writebook worst in both).
* **A/A cells that fail** (interval excludes 0): PingCRM YJIT −7.7%, Writebook interpreter +5.3% and ZJIT −3.6%,
  CASA interpreter −3.7%. Twin a always runs before twin b in a round, so the A/A also measures drift within a
  round; the three modes sit at the same mean position (2.5 of 1–6), so linear drift cancels in the ratios.
  Treat each ratio as ± its A/A. Nothing in the app copies grows between processes; steal was 0.11% over the run.
* **CASA has no JIT-flat YJIT window**: YJIT compiled in every timed window of all 8 processes (lead F1-c), so its
  row averages every window and is not gated. Writebook's YJIT keeps 40 of 200 windows (its 6th round has a YJIT
  process with none and drops out). The JIT-flat gate otherwise rejected little (PingCRM, react-starter-kit,
  Redprints ≤ 16 of 240).
* **Rejected cohort `wall-v1`** (kept in [wall-raw.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/census14z/data/wall-raw.tar.xz)): the
  first cohort ran 7 lanes on CPUs 2–14 with windows of 5 cycles (about 80 ms on the small apps). Window-to-window
  spread was ±20–50% and react-starter-kit's YJIT A/A was −13.3% [−22.1, −4.5], so it was stopped after 2–8 rounds
  and replaced by the 4-lane, 0.5 s-window cohort above. Its ratios point the same way (+5% to +20%).

## Where ZJIT does worse on Rails main

Sampled traces (1 in 20, whole process, both runs), Rails sites reached in all 7 apps, ranked by samples
([traces.tsv](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/census14z/data/stats.tar.xz)). Owner is where the fix lives; "h8" means the
commit is in `zjit-headline8`.

| # | Rails site (main 439aad5ac9) | ZJIT reason | samples a / b | YJIT | owner |
| --- | --- | --- | ---: | --- | --- |
| 1 | `Arel::Collectors::Composite#<<` ([composite.rb:21](https://github.com/rails/rails/blob/439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7/activerecord/lib/arel/collectors/composite.rb#L21)), also `retryable=`, `add_bind`, `value` | generic ivar read through the private `left`/`right` readers (`no_profile_missing_ic`) after a shape-guard exit | 253k / 255k | specializes | lead 11: tekknolagi ruby/ruby#18616 (open); h8 `97593c40ff`, `a4d4def912`, measured below. Rails-side: [below](#composite-two-collector-shapes) |
| 2 | `Arel::Visitors::Visitor#visit` (visitor.rb:35, `send dispatch[...]`) | `send` as an optimized method; polymorphic at :34 | 81k / 80k + 45k | falls back too | tekknolagi ruby/ruby#19583 (open); h8 `6284486204` |
| 3 | `Relation::WhereClause#empty?` (where_clause.rb:8, `delegate ... (...)`) | `(...)` forwarding not specialized, plus ivar read | 57k / 58k each | `send_forwarding` falls back | nozomemein ruby/ruby#18326 (open); h8 `65c3938ba0` |
| 4 | `InheritableOptions#initialize` (ordered_options.rb:108), `WhereClause#-`/`#merge` | protected send | 54k / 54k | specializes | ours, closed ruby/ruby#19483; h8 `1ddd4e91a8`. Rails side: OO1 held |
| 5 | class-level ivars on models: `schema_attributes`, `columns_hash`, `primary_key`, `loaded_mapped_table`, `schema_context`; `Association#klass`, `AssociationReflection#polymorphic?` | generic ivar read | 47k + 16k + 18k …, 45k, 25k | `getivar_megamorphic` on some | h8 `db8033f277`, `a4d4def912`; k0kubun `61327ecd80` (class ivars, `zjit-headline-exp/rails`) |
| 6 | `ActiveRecord::Base.attribute_aliases`, `._reflections`, `Associations#association`, `Tryable#try`, `Value#cast`, `ERBUtil#html_escape`, `Arel.arel_node?` | polymorphic or megamorphic send | 44k, 8k, …, 26k, 15k, 14k, 13k | specializes more | h8 `809e06c5d7`, `940a798067`, `bc640d7f80` (method entry checks); lead 3 (ours, built, not opened) |
| 7 | `Fanout#iterate_guarding_exceptions`, `BaseGroup#each`, `ConnectionPool::Queue#synchronize`, `_load_from_sql`, `with_connection`, `store_if_absent` | `&block` passed on | 35k, 20k, 13k, 12k, 9k, 11k | falls back at most | h8 `f9ea2dc021` (k0kubun, #1039 row 7) |
| 8 | `LazyIndexedAttributeSet#fetch_value_at!` / `#value_at!` (`&:value!`) | Symbol block argument | 22k / 21k | falls back (`send_iseq_block_arg_type`) | ours, ruby/ruby#19912 (open), in h8 as `8de2da029b`; ZS1-F |
| 9 | `AssociationRoute::Cache#fetch_or_store` ([association_route.rb:189](https://github.com/rails/rails/blob/439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7/activerecord/lib/active_record/association_route.rb#L189)) | `super` passing the frame's block | 20k / 20k | specializes | k0kubun `554bd43ec8` (`zjit-headline-exp/super13`, not in h8); lead 8b |
| 10 | `QueryAttribute#initialize` (`super(...)`), `Core::ClassMethods#relation`, `Hash#stringify_keys`, `TransactionManager#restorable?` | `super(...)`, keyword `**rest`, complex arguments | 11k, 11k, 13k, 8k | mixed | h8 `08cc7dbada`, `7e58acb1d6`; k0kubun `super13`; lead 14c |
| 11 | `PostgreSQL::OID::DateTime#cast_value` (date_time.rb:16), `HashWithIndifferentAccess#key?` (via `Parameters#include?`), `ControllerHelper#respond_to?` | side exit on every call (`GuardSuperMethodEntry`) | 6.0k / 6.0k samples (3 PG apps), 845 / 793 | no exit | GSM1, covered: k0kubun `c16ccfbfaf` (`zjit-sfr-exp/exit-policy`), `0410a5eebd`; not in h8 |
| 12 | `Hash#fetch`, `Hash#key?`, `Array#fetch`, `Array#any?` from Rails code | C methods called with a frame, not inlined | 6.6k, 2.4k, 2.4k, 1.7k per op (summed) | frame too | `Hash#fetch`: nithya4005 ruby/ruby#19949 (open); frame cost: k0kubun Shopify/ruby#1030 |

`exit_exception_handler` (13–68 per op per app) leaves no trace sample; exception handlers are lead 17 (h8
`594bbe5671` "Resume frames in JIT code after exception handlers").

### Composite: two collector shapes

In steady state every `Composite` at `<<` has one shape, `@left,@right,@retryable,@preparable`
([shape_probe.rb](../../bench/upstream/census14z/shape_probe.rb), all 7 apps). But
[`cacheable_query`](https://github.com/rails/rails/blob/439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7/activerecord/lib/active_record/connection_adapters/abstract/database_statements.rb#L60-L64)
sets `collector.retryable = true` and never `preparable=`, while `to_sql_and_binds` sets both. The statement-cache
path builds the second shape (`@left,@right,@retryable`), `Composite#<<` takes one `GuardShape` exit, and its
recompiled version reads `left` and `right` generically (`getivar_fallback_no_profile_missing_ic`, 2 per `<<`).
[composite_micro.rb](../../bench/upstream/census14z/composite_micro.rb) with `MIX=1` (one collector in four built
as `cacheable_query` does, 12 appends per query) reproduces it: 24 generic reads per query on ZJIT, 0 with one
shape. Ir per query ([composite_ir.sh](../../bench/upstream/census14z/composite_ir.sh), N=5000 minus N=0, twins
identical):

| variant | interpreter | YJIT | ZJIT master | ZJIT headline8 |
| --- | ---: | ---: | ---: | ---: |
| Rails main (`private attr_reader :left, :right`) | 25,208 | 8,028 | **11,037** | 6,933 |
| `@retryable = nil; @preparable = nil` in `initialize` | 23,191 (−8.0%) | 7,991 (−0.5%) | 7,907 (−28.4%) | 6,788 |
| `@left << str; @right << str` | 22,694 (−10.0%) | 7,885 (−1.8%) | 7,958 (−27.9%) | 6,922 |

So master ZJIT is +37% over YJIT on this path and headline8 is −14%: the JIT side is k0kubun's to land (lead 11).
The Rails-side shape fix wins on its own in the interpreter and doesn't lose under YJIT, so it is not YJIT-only
and not a JIT workaround. But at ~144 Ir saved per `<<` and 4–780 `<<` per op it is about 0.1% of an operation
interpreted (CASA, 779 per op of 124.5 M Ir) and ~0.2% on master ZJIT. Census 8 rejected the ivar-read variant as
below the bar (−151 Ir interpreted, −3 YJIT). **Held as a parked idea**, not a queue item.

### SN1: `new` on a String subclass

`Arel::Nodes::SqlLiteral < String`, and `Arel.sql`
([arel.rb:62](https://github.com/rails/rails/blob/439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7/activerecord/lib/arel.rb#L62)),
`AliasPredication#as` (alias_predication.rb:8) and `SelectManager#as` (select_manager.rb:59) call
`SqlLiteral.new(s, retryable: true)`. The interpreter's `opt_new` now has a `rb_str_s_new` branch (byroot's
`14285dee21` "Optimize `String.new(capacity:)`", 2026-10-28): it allocates and sends `initialize` with the keywords
on the stack. ZJIT's `opt_new` only recognizes `rb_class_new_instance_pass_kw`, so it calls `String.new` as a C
method, which builds a keyword Hash and calls `initialize` from C. That Hash is the largest ZJIT − interpreter Hash
site (CASA 10 + 14 per op, Hackatime 4 + 1.5, Writebook 1.6; 6 apps). Ir per call
([new_micro.rb](../../bench/upstream/census14z/new_micro.rb), twins identical):

| call | interpreter | YJIT | ZJIT master | ZJIT headline8 |
| --- | ---: | ---: | ---: | ---: |
| `SqlLiteral.new(s, retryable: true)` shape | 3,799 | 3,716 | **3,994** | 3,980 |
| `SafeBuffer.new(s)` shape | 3,563 | 2,998 | 3,074 | 3,022 |
| `Hash` subclass `.new` | 2,046 | 2,408 | 1,632 | 1,661 |
| plain class `.new(s)` | 1,203 | 733 | 637 | 647 |

Small (+278 Ir over YJIT per call, at most ~24 calls per op), YJIT allocates the same Hash, and headline8's
`f357f1d982` (opt_new on the profiled class) doesn't add the branch. Queued as SN1, free.

### RA1: the empty rest Array of `initialize(*)`

`AbstractAdapter#collector` ([abstract_adapter.rb:1440](https://github.com/rails/rails/blob/439aad5ac9b0af1c24ef0aa0ff05b0d07c9da9a7/activerecord/lib/active_record/connection_adapters/abstract_adapter.rb#L1440))
builds `Arel::Collectors::SQLString.new` for every query, and `SQLString#initialize(*)` passes on to
`PlainString#initialize` with `super`. ZJIT inlines `initialize` and fills the anonymous rest with an empty Array;
the interpreter doesn't allocate it (`zsuper_rest.rb`: 2 / 3 / 3 objects per call interpreter / YJIT / ZJIT, and
1 / 2 / 2 for `def initialize(*)` alone). One Array per query, the ZJIT − interpreter Array at that line in all 7
apps (0.2–21.8 per op). Same on headline8. k0kubun's `9b6a4d381c` "Defer non-escaping rest array allocation to side
exits" (`zjit-rest-alloc-elim`, July, no PR) is aimed at exactly this; not built here. A Rails-side `def
initialize; super` would drop it in both JITs, but `SQLString.new` takes no arguments anywhere in Rails and it is one
object per query; not a candidate.

## Allocations

`c14a` / `c14a2`, 64 workloads, objects per op ([phases.sh](../../bench/upstream/census14z/phases.sh)):

* **A/A:** interpreter median +0.1 (14 moved ≤ −1, 25 ≥ +1), ZJIT median +0.0 (21 / 19); SQL changed on 0
  workloads in both modes.
* **ZJIT − interpreter:** median **+7.4 / +5.5** objects per op, 58 / 56 of 64 workloads higher; per app Writebook
  +84 / +85, CASA +54 / +52, Hackatime +13 / +11, PingCRM +5, Blog, Redprints and react-starter-kit +3 to +4. SQL
  identical in every workload.
* **Where:** most of the per-line difference is attribution: ZJIT runs Ruby-defined `Array#each`/`map`/`select`
  (`<internal:array>`), so their allocations move from the Rails caller to array.rb. Net by class across all
  workloads it is **+939 Arrays and +391 Hashes**. Repeatable sites: CASA's "GET case contacts" +72 Hash / +37
  Array and "GET casa case edit" +79 Array / +30 Hash in both runs. Identified: the `SqlLiteral` keyword Hash (SN1)
  and the `SQLString` rest Array (RA1), both above; `ActiveModel::Type::String#cast_value`'s `::String.new(value)`
  (string.rb:40, 6 apps) is attribution only (−560 at `<internal:string>:92`).

## Rails side

* **Composite collector shapes** ([above](#composite-two-collector-shapes)): the one shape whose fix helps all three
  modes (interpreter −8%, ZJIT −28%, YJIT −0.5% on the micro). Held: ~0.1% of an operation.
* Everything else in the table is a JIT construct Rails uses idiomatically (`delegate` with `(...)`, `send`,
  `&block`, protected readers, `super`); per DECISIONS ("Rails doesn't take JIT workarounds") those stay JIT
  items. No Rails PR candidate this round.

## Looked at and dropped

* **Census apps on headline8:** not set up (each app would need its own master bundle for the branch); headline8 was
  checked with the micros above and by commit.
* **GSM1 in a micro:** a method with `super` called on two subclasses, directly and through `super`, reached
  through a polymorphic `cast` site, takes `send_fallback_super_polymorphic`, not the app's repeated exit. Recorded
  with its sites and owner, not reproduced.
* **Upstream survey, 2026-11-30** ([survey.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/census14z/data/survey.tar.xz)): 69 open
  ruby/ruby PRs with ZJIT in the title, 132 open Shopify/ruby issues, 590 k0kubun `zjit*` branches with their
  3,287 commit titles on master and headline8's 102 commits. Open ZJIT correctness issue seen there, not ours:
  Shopify/ruby#1133 (zsuper with keyword parameters into a `(...)` method passes the wrong arguments).

## Data

[`bench/upstream/census14z/`](../../bench/upstream/census14z/): scripts, and in `data/`: `alloc.tar.xz` (`c14a`,
`c14a2`), `stats.tar.xz` (`c14z1`/`c14z2` JSONs without the raw traces, `c14y1`/`c14y2`, trace TSVs, reasons and
traces rankings, shape probe), `cg.tar.xz` (Callgrind JSONs and dumps), `wall-raw.tar.xz` (wall JSONs, logs,
machine), `micros.tar.xz` (micro outputs and dumps), `survey.tar.xz`, plus the tables as Markdown.

## Reproduce

```sh
bench/upstream/zjit_gap_bet/setup.sh ruby                   # Ruby master 0d399335b7
script/bench-valgrind ~/w/vg319brk                          # pinned Valgrind 3.19
bench/upstream/census14z/setup.sh                           # corpus censusz14
for a in blog writebook pingcrm redprints-cfp react-starter-kit casa hackatime; do bench/upstream/census14z/db.sh snapshot $a; done
bench/upstream/census14z/phases.sh OUT alloc zstats ystats
ruby bench/upstream/frontier_rank.rb reasons OUT/c14z1 OUT/c14z2
for a in ...; do bench/upstream/census14z/lane.sh cg CG - $a & done; ruby bench/upstream/census14z/cg_table.rb CG
bench/upstream/census14z/wall_all.sh WALL 6; ruby bench/upstream/census14z/wall_table.rb WALL
```
