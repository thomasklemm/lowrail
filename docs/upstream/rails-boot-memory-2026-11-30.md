# Rails boot cost and per-worker memory on Rails main (2026-11-30)

This round measures production boot to the first served request and copy-on-write (CoW) loss in Puma cluster mode on
census 14's eight apps, on Rails main
[`8b77cc819b`](https://github.com/rails/rails/commit/8b77cc819b9cae8474619b499094fe1fe0df9460) (2026-11-30). The
[2026-11-03 boot round](rails-boot.md) used Rails main of that day, Ruby 4.0.7, five larger apps and stackprof. The
[2026-11-27 memory round](../../bench/upstream/memory_main/README.md) measured retained heap in one process. Neither
measured memory per preforked worker. Nothing was built, queued, opened or posted.

The background is [Snails](https://snails-rb.org/manual/performance/). It reports, for Rails 8.1:

- about 1.0 s to the first response;
- 95 MiB of memory at idle;
- 701 MiB under load, for Puma cluster mode with 12 workers (about 58 MiB per worker).

The worker numbers here are in the same range. With `preload_app!`, a worker of one of these apps holds 67–166 MB of
private dirty memory after 2,000 census requests in the interpreter, and 102–192 MB under YJIT.

**Result.**

* **Boot cost is mostly not Rails.** Rails' own initializers and `eager_load!` together are 5–17% of boot
  instructions.
  * Per app, the largest single phase is `require` work:
    * gems through `Bundler.require`: up to 33%;
    * `rails/all` and `config/application.rb`: up to 37%;
    * one gem's `after_initialize` hook: ViewComponent's precompile is most of redprints-cfp's 59% on_load share, because of Avo.
  * Rails' `TZInfo.eager_load!` is the one phase every app pays at about the same absolute cost: 1.25–1.55 G
    instructions and 416k objects. That is 18–27% of boot in the four smaller apps. On the zoneinfo data source,
    which every app here uses, tzinfo parses each zone file and keeps nothing, so the copy-on-write sharing Rails
    wants from it never happens. This is already in tzinfo/tzinfo#174 (open, not reviewed).
* **Rails' lazy work after fork is small, with one exception.** Active Record defines attribute methods lazily in
  each worker. That costs up to 584 M instructions and 61k objects in the first cycle per worker (Casa), and up to
  270 ms of CPU in a direct probe. It is lazy on purpose: a production app must boot without its database. Templates
  compile lazily too (up to 429 M instructions, CodeTriage), and that work is owned upstream. Constants autoloaded
  after boot come to about 0.25 MB per worker.
* **Most copy-on-write loss is the GC and malloc, not Ruby objects being changed.**
  * In the traced worker heaps, 4–9% of the copied Ruby heap pages have an object that visibly changed (mostly
    `T_DATA` such as method and proc objects, and shapes).
  * About half of the copied pages (34–64%) show no visible change: GC writes to object flags (age), freelist links in free
    slots, and objects freed or promoted after the fork.
  * `Process.warmup` before fork on Ruby 4.0.10 cuts worker private dirty memory by 12–32 MB in the interpreter
    (by 8–46 MB under YJIT).
  * Running the census workloads in the master before fork, then `Process.warmup` ("prefork"), cuts it by 28–73 MB.
* **Lead for Ruby master:** on master `0d399335b7`, `Process.warmup` saves nothing in 5 of 6 apps. Interpreted,
  worker private dirty memory is −2 to +6 MB against plain (Hackatime −9 MB, against −28 MB on 4.0.10). Under ZJIT
  it is −12 to +11 MB. The Ruby heap saving is still there (−9 MB), but about 20 MB of other anonymous memory becomes
  private after fork.

## Candidates, ranked by reach and size

Ownership comes from searches of open and recently closed PRs and issues, and maintainer commits since 2025-06, run on
2026-11-30. The queries are listed under [Ownership searches](#ownership-searches). None of these is a queue item, so
`script/ownership` was not run. Prices are per boot or per worker, for each app measured.

| # | Candidate | Where | Price across apps | Exact? | Ownership |
| --- | --- | --- | --- | --- | --- |
| 1 | `TZInfo::DataSource#eager_load!` parses every zone on the zoneinfo source and keeps none | tzinfo | 1.25–1.55 G Ir and 416k objects per boot in all 8 apps (4.3–27.5% of boot); ~3 MB of zone data each worker could share if kept | keeping them is exact, see #174 | **owned:** tzinfo/tzinfo#174 (linyiru, open since 10-31, no review); rails/rails#59460 closed, byroot: fix it in tzinfo |
| 2 | `Process.warmup` before fork in Puma cluster mode | puma config, app config | −12 to −32 MB private per worker interpreted, −8 to −46 MB under YJIT (Ruby 4.0.10); 0 on master | not a library change; compaction risk in C extensions | **related:** puma/puma#3304 closed 2024-08 (maintainer wants proof of a broad benefit); no Rails template mention |
| 3 | `Process.warmup` on Ruby master mostly no longer reduces private memory (about +20 MB of anonymous memory becomes private) | ruby/ruby | −12 to −32 MB on 4.0.10 vs −9 to +6 MB on master interpreted (5 of 6 apps within ±6) | Ruby, not investigated | **related:** ruby/ruby#18433 (byroot, merged 2026-09, warmup heap accounting); not bisected |
| 4 | Attribute methods defined lazily in each worker | Active Record railtie | 16–584 M Ir and 3–61k objects in the first cycle per worker; 36–270 ms CPU (pingcrm–casa) | eager definition at boot is deliberately off (boot must not need the DB); cheaper `define_attribute_methods` would be exact | **unowned** for the cost of definition (190 objects per attribute; skipkayhil cut parts of it in 2026-08); the lazy choice is rails/rails#48743 |
| 5 | Templates compiled per worker on first render | Action View | 1–429 M Ir per worker (CodeTriage, Slim) | precompiling at boot is a design change | **owned:** joelhawksley/jhawthorn (rails/rails#57234, #58823 closed, dynamic_locals) |
| 6 | ViewComponent precompile in `after_initialize` | view_component 4.20.0 | about 10 G Ir and 3.7 M objects at boot in redprints-cfp (most of its 59% on_load share) | gem | **owned:** ViewComponent#2746, #2771 and others, merged up to 4.25.0; re-measure on 4.25.0 first |
| 7 | `Bundler::CurrentRuby` defines ~220 methods at load | rubygems/bundler | 13k of the 111–144k objects of `Bundler.setup` (0.52–0.76 G Ir per boot) in every app | exact, small | **unowned** for `current_ruby.rb`; Bundler.setup boot work is linyiru's (ruby/rubygems#10003, #10005, #10006 open) |
| 8 | Autoloaded Rails constants loaded after boot in every worker (`ActiveRecord::Key`, transaction classes, `RetryBudget`, `ActiveSupport::Ractors::Cell`, message_pack on load) | Active Record, Active Support | ~0.25 MB of ISEQs per worker | `eager_autoload` is exact for `eager_load = true` | not searched in depth; below the relevance bar, recorded only |

No Rails candidate clears the bar of an exact change with large reach. The one cost every app pays at the same size
(#1) is owned upstream and waits for tzinfo's maintainer. The largest memory lever (#2) is configuration, and on
Ruby master it currently does nothing (#3, a Ruby lead to investigate before anything else).

## Pins and method

* **Rails:** main `8b77cc819b9cae8474619b499094fe1fe0df9460`, resolved with `git ls-remote` on 2026-11-30.
* **Apps:** census 14's eight apps: blog, writebook, codetriage, pingcrm, redprints-cfp, react-starter-kit, casa and
  hackatime. They are census copies (`script/census setup --corpus censusbm --ruby 4.0.10 --ruby-overlays
  fixtures/corpus/frontier-master`), so 4.0.10 and master share one dependency set.
* **Rubies:**
  * 4.0.10 (`a704b7cd95`, mise source build): the DECISIONS pin, for the interpreter and YJIT.
  * Ruby master `0d399335b7`, release build `--enable-zjit --enable-yjit`: for the interpreter and ZJIT. This is
    the build recorded in [rk3/delegate](../../bench/upstream/rk3/delegate/README.md). 4.0.10's `RubyVM::ZJIT`
    isn't built in by mise, and its stats lack `compiled_side_exit_count` for the JIT-flat gate.
  * Every comparison is within one pin.
* **JIT mode:**
  * YJIT is enabled the way production apps do it, by `config.yjit` in Rails' finisher.
  * ZJIT is enabled the same way through `config.zjit`.
  * So neither compiles boot code, and boot Ir under both equals the interpreter's. The JIT costs land in the
    first request and the first cycles.
* **Orb:** one a1.xxlarge, Intel Xeon @ 2.60GHz, 16 vCPUs, up to 8 measured processes at a time. No timing claims
  are made: this round counts instructions, objects and memory pages only.

### Boot

[`phases.rb`](../../bench/upstream/boot_memory/phases.rb), driven by [`boot.rb`](../../bench/upstream/boot_memory/boot.rb):

1. Ruby starts without `bundle exec`, so `Bundler.setup` is measured.
2. The census harness boots in production with `eager_load`.
3. One `GET /` (any 2xx/3xx).
4. The census request workloads are built (their setup requests included) and run once (cycle 1), then twice
   more (cycles 2 and 3).

Cycle 1 minus cycle 3 is the work done on first use.

* **Phases:** wrapping the boot methods by prepending at first class open (TracePoint `:class`), so nothing loads
  earlier than the app loads it:
  * `Bundler::Runtime#require`;
  * `Rails::Initializable::Initializer#run` (by owner: Rails, gems, `config/initializers`);
  * Zeitwerk `eager_load`/`eager_load_all`;
  * `ActiveSupport::LazyLoadHooks#execute_hook`;
  * `RoutesReloader#reload!`, `RouteSet#draw` and `#eager_load!`;
  * `load_schema!`, `ConnectionPool#new_connection`, `define_attribute_methods`;
  * I18n `eager_load!`/`init_translations`;
  * `TZInfo::DataSource#eager_load!`;
  * `ActionView::Template#compile!`;
  * `CallbackChain#compile`.

  Each phase is charged exclusively (the innermost phase on the main thread). A second dimension charges `require`
  work to the owner of the required file.
* **Instructions:** Callgrind (`script/bench-valgrind` 512 MiB brk build, brk overflow checked in every log).
  [`bootcg.c`](../../bench/upstream/boot_memory/bootcg.c) dumps at every phase change, and `boot.rb` sums the dumps
  per phase. There are two runs per app and configuration; the A/A is the boot total of the pair.
* **Objects:** `GC.stat(:total_allocated_objects)` per phase, from two separate runs (the A/A).
* **Instrumentation cost:** on blog, the uninstrumented probe under Callgrind counted 5.698 G in total, against
  5.928 G with phases, so phase totals are about 4% high. Shares are not corrected.
* **Not measured:** CPU time (the orb ran Valgrind next to the boots). Casa and CodeTriage are missing on master:
  Casa's Valgrind runs take about 10 minutes each, so it was left out to finish the round, and bluecloth doesn't
  build on master for CodeTriage.

### Copy-on-write

[`cow.rb`](../../bench/upstream/boot_memory/cow.rb) with
[`cow_puma.rb`](../../bench/upstream/boot_memory/cow_puma.rb) and
[`cow_hooks.rb`](../../bench/upstream/boot_memory/cow_hooks.rb):

1. Puma 8.0.2 (7.2.1 for Writebook, as locked) boots in cluster mode with `preload_app!`, 4 workers and 3 threads,
   through the census boot.
2. After all workers are ready, the pages are scanned (s0).
3. 30 real HTTP `GET /` go through Puma.
4. Each worker in turn runs 1,000 census requests in process, through a command FIFO thread (as the census does,
   Rack::Test against the same app), and the pages are scanned (s1).
5. Another 1,000 requests run, and the pages are scanned again (s2).

The arms are:

* **plain:** as apps ship.
* **warmup:** `Process.warmup` in `before_fork`.
* **prefork:** 1,000 census requests in the master, then `Process.warmup`.

Each configuration runs twice (the A/A). Prefork ran only on 4.0.10 interpreted. Casa ran only the plain and warmup
arms on 4.0.10 interpreted: each Casa Puma run takes about 9 minutes, most of it loading Faker's locales. CodeTriage
has no master runs (bluecloth).

* **Pages:** [`cowscan.rb`](../../bench/upstream/boot_memory/cowscan.rb) runs as root. It reads `/proc/PID/pagemap`
  and `/proc/kpagecount` for the master and every worker. Each present page of a worker is classified as one of:
  * shared with the master;
  * shared with a sibling;
  * copied by the worker (same frame as the master at s0, own frame now);
  * copied before s0;
  * new.

  Pages are also classified by region: Ruby heap pages holding objects, the main malloc arena (`[heap]`), other
  anonymous mappings (malloc arenas, thread stacks, mmap), JIT code and files. `smaps_rollup` `Private_Dirty`/`Pss`
  are kept as well.
* **Detail runs** (`--detail`, 2 workers, 4.0.10, plain and warmup, one rep):
  * allocation tracing from boot;
  * `ObjectSpace.dump_all` of the master before fork and of each worker after 2,000 requests.

  [`cowattr.rb`](../../bench/upstream/boot_memory/cowattr.rb) explains every copied 4 KiB page of an inherited Ruby
  heap page by the objects overlapping it:
  * an object freed;
  * a new object in an inherited slot;
  * the same object with changed shape, ivars, length or memsize ("mutated");
  * promoted to old;
  * or nothing visible.

  It also lists the objects allocated after fork and alive at the end ("lazy fill"). The detail runs' RSS isn't
  used, because tracing makes the process larger.

## Boot to first request (4.0.10, interpreter)

Callgrind Ir, with the A/A between the two Callgrind runs. Objects are allocations, with the A/A between the two
phase runs.

| App | Boot Ir (A/A) | Boot objects | GCs | First request Ir / objects | Cycle 1 / cycle 3 Ir | Models / routes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 5.55 G (0.05%) | 1,155k | 22 | 103 M / 28k | 107 / 100 M | 31 / 30 |
| casa | 31.54 G (0.01%) | 2,460k | 28 | 185 M / 28k | 2,801 / 1,252 M | 86 / 317 |
| codetriage | 7.76 G (0.02%) | 1,618k | 25 | 581 M / 105k | 387 / 81 M | 20 / 72 |
| hackatime | 8.22 G (0.01%) | 1,688k | 25 | 98 M / 23k | 1,622 / 340 M | 53 / 243 |
| pingcrm | 5.60 G (0.00%) | 1,165k | 24 | 33 M / 4k | 273 / 118 M | 9 / 40 |
| react-starter-kit | 5.31 G (0.02%) | 1,149k | 23 | 59 M / 11k | 124 / 73 M | 31 / 43 |
| redprints-cfp | 17.23 G (0.18%) | 5,257k | 42 | 42 M / 6k | 195 / 62 M | 26 / 38 |
| writebook | 14.62 G (0.01%) | 1,388k | 23 | 105 M / 22k | 921 / 305 M | 21 / 108 |

The object A/A is at most 0.001% in every app.

### Under the JITs and on master

* **YJIT (4.0.10, `config.yjit`):** boot Ir is the interpreter's within 1.3%. The first request costs 1.0–2.0× the
  interpreted one, and the first cycle costs 2.5–6.5× (compilation).
* **Master (interpreter):** boot is 6–9% fewer instructions than 4.0.10 in five apps: blog 5.06 G, hackatime
  7.57 G, pingcrm 5.14 G, react-starter-kit 4.82 G, redprints-cfp 16.18 G.
  * Writebook, which has no Bootsnap and so compiles every ISEQ at boot, drops from 14.62 to 8.19 G.
  * That is context, not a claim: the pins differ.
  * The hackatime A/A on master is 4.5% (Zeitwerk eager load and framework `eager_load!` traded about 0.3 G between
    runs), so its master number carries that spread.
* **ZJIT (master, `config.zjit`):** boot is the master interpreter's within 0.8%, except hackatime at +4.4%, inside
  its own A/A. The first request is 1.4–6.2× the interpreter's (ZJIT compiles from the first request), and the
  first cycle is 5.4–14×.

Full tables, also for master and the JITs: [tables.md](../../bench/upstream/boot_memory/tables.md).

### Where boot goes (4.0.10, % of boot + first request Ir)

| Phase | blog | casa | codetriage | hackatime | pingcrm | react-sk | redprints | writebook |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruby start (VM, RubyGems) | 4.1 | 0.7 | 2.8 | 2.8 | 4.1 | 4.3 | 1.3 | 1.6 |
| `Bundler.setup` | 11.5 | 2.4 | 9.1 | 8.5 | 11.2 | 11.9 | 4.1 | 4.3 |
| `Bundler.require` | 2.5 | 33.1 | 27.8 | 17.9 | 8.5 | 4.7 | 6.5 | 14.1 |
| other requires (`rails/all`, `config/application.rb`) | 27.4 | 21.0 | 15.4 | 19.2 | 24.6 | 22.7 | 6.6 | 36.6 |
| Rails initializers | 5.5 | 3.7 | 2.9 | 2.0 | 2.8 | 4.9 | 2.0 | 7.8 |
| gem initializers | 0.2 | 0.8 | 0.7 | 1.3 | 0.3 | 0.4 | 0.3 | 0.2 |
| `config/initializers` | 0.0 | 0.4 | 0.4 | 0.5 | 0.3 | 0.0 | 0.1 | 7.9 |
| on_load hooks | 2.6 | 4.0 | 3.1 | 8.3 | 2.8 | 2.5 | **59.2** | 3.1 |
| Zeitwerk eager load | 13.2 | 5.6 | 5.0 | 10.9 | 4.2 | 13.9 | 7.8 | 4.7 |
| framework `eager_load!` | 5.0 | 5.9 | 3.4 | 4.4 | 6.6 | 5.2 | 2.9 | 9.0 |
| **`TZInfo.eager_load!`** | **25.2** | 4.3 | 16.4 | 18.6 | **25.6** | **27.2** | 7.2 | 8.9 |
| i18n load | 0.0 | **14.6** | 0.0 | 0.2 | 0.0 | 0.0 | 0.1 | 0.1 |
| routes draw + compile | 1.0 | 2.9 | 6.1 | 4.3 | 8.6 | 1.2 | 1.5 | 0.9 |
| schema, attribute methods, templates, callbacks (in the first request) | 0.5 | 0.3 | 3.6 | 0.1 | 0.0 | 0.1 | 0.0 | 0.2 |
| first request, rest | 1.4 | 0.4 | 3.3 | 1.0 | 0.6 | 1.0 | 0.2 | 0.6 |

* **Casa:** the i18n load is Faker's 1,583 locale files, bundled in production (as Faker was in Lobsters on
  2026-11-03).
* **redprints-cfp:** the on_load share is ViewComponent's `eager_load_actions` hook. Avo's components are compiled
  and digested at boot: 3.7 M objects.
* **Rails-owned, the same in every app:**
  * framework `eager_load!`: 45–61k objects;
  * `active_record.initialize_database` on_load: 10–21k;
  * `active_support.initialize_time_zone`: 12–13k, which is `TZInfo::DataSource.get` plus `Time.find_zone!`;
  * the middleware stack: 3–7k;
  * no other single initializer above 6k.

  The `require` part of "other requires" is mostly ISeq loading of Rails and gems, as in the 2026-11-03 round.

### TZInfo eager load (candidate 1)

`active_support.initialize_time_zone` adds `TZInfo` to `eager_load_namespaces` (rails/rails#49987, so the data is
shared by copy-on-write). `TZInfo::DataSource#eager_load!` (tzinfo 2.0.6, `data_source.rb:255`) calls
`load_timezone_info` for each of the 485 identifiers, not `get_timezone_info`, so nothing is cached.

On Linux without `tzinfo-data` (all eight apps), each call parses a TZif file. A probe on blog's bundle:

| | Objects | Retained |
| --- | ---: | ---: |
| `ds.eager_load!` | 428,703 | 0.19 MB |
| the same zones through `get_timezone_info` (cached) | 428,697 | 3.08 MB |

So the boot work buys nothing: every worker that uses a zone parses it again, privately. The phase costs 1.25–1.55 G
Ir and 416k objects in every app on both pins.

tzinfo/tzinfo#174 makes `eager_load!` keep what it loads. That turns the cost into about 3 MB of shared data rather
than removing it. rails/rails#59460 tried loading only the zones Rails maps, and was closed: tenderlove said Rails
can't predict an app's zones, and byroot said to fix it in tzinfo. Nothing to build here. #174's own record would
carry these numbers if tzinfo asks.

### Lazy work after fork (candidate 4)

Ir / objects in the first request plus the first cycle, which every worker repeats after fork (4.0.10 interpreter):

| App | attribute methods | templates compile | connect | one warm cycle |
| --- | ---: | ---: | ---: | ---: |
| blog | 16 M / 3k | 11 M / 2k | 4 M | 100 M |
| casa | **584 M / 61k** | 149 M / 18k | 17 M | 1,252 M |
| codetriage | 101 M / 18k | **429 M / 124k** | 4 M | 81 M |
| hackatime | 245 M / 32k | 6 M / 1k | 5 M | 340 M |
| pingcrm | 58 M / 10k | 1 M | 4 M | 118 M |
| react-starter-kit | 19 M / 4k | 2 M | 4 M | 73 M |
| redprints-cfp | 45 M / 9k | 2 M | 4 M | 62 M |
| writebook | 159 M / 21k | 35 M / 6k | 12 M | 305 M |

Schema loading and callback chain compiles are under 4 M Ir each.

* **Defining all attribute methods at once** (probe [attrprof.rb](../../bench/upstream/boot_memory/attrprof.rb),
  after `load_schema`; the CPU times are from one process each):

  | App | Models | Attributes | CPU | Objects | Of which `module_eval` |
  | --- | ---: | ---: | ---: | ---: | --- |
  | casa | 79 | 702 | 169–269 ms | 134.5k | 986 calls, 29–38 ms |
  | hackatime | 43 | 448 | 114–193 ms | 106k | |

  * The largest sites are:
    * `AttributeMethodPattern#method_name` (`String#%`, 14.9k);
    * `CodeGenerator::MethodSet#apply`'s `instance_method` (14.4k);
    * `define_proxy_call`'s namespace Symbol (13.1k);
    * `define_attribute_method_pattern` (13.0k);
    * `define_cached_method`'s `to_sym` (7.6k).
  * That is about 190 objects per attribute.
  * Rails defines them at boot only when `check_schema_cache_dump_version` is false and a schema cache is present.
    The railtie comment explains why: booting must not depend on the database.
  * An app can take that path itself (schema cache dump plus `check_schema_cache_dump_version = false`).
  * The exact Rails lever is the cost of definition. That area saw allocation cuts by skipkayhil in 2026-08; it
    would need a rails-main micro, an L0/L1 shape and the review gates before it could be an item.
  * **Followed up (AMD1, 2026-11-30): dropped.** An exact cut of the definition (−12% CPU, −16% objects per
    attribute) moved no worker's first request or first cycle outside A/A, because attribute methods are 7–10% of a
    worker's first cycle ([record](../../bench/upstream/attr_methods/README.md)).
* **Constants autoloaded after boot:** on blog, pingcrm and react-starter-kit, the workers loaded these after an
  eager-loaded boot:
  * `active_record/key.rb`;
  * `connection_adapters/abstract/transaction.rb`;
  * `retry_budget.rb`;
  * `active_support/ractors/cell.rb`;
  * `message_pack*` (through `on_load(:message_pack)`, from Solid Cache);
  * pagy's modules.

  Their ISEQs total about 0.25 MB per worker in the lazy-fill dumps. Marking them `eager_autoload` would be exact
  for `eager_load = true`, but it is below the relevance bar and is recorded only.

## Copy-on-write in Puma cluster mode

Private dirty memory per worker after 2,000 requests, in MB. Each value is the mean over 4 workers and 2 reps, with
the spread between reps (the A/A) in brackets. Arms are compared within one configuration. i4/y4 are Ruby 4.0.10
interpreted and YJIT; im/zm are master interpreted and ZJIT.

| App | Config | Worker RSS (plain) | plain | warmup | prefork | warmup − plain | prefork − plain |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | i4 | 143 | 69.3 [1.0] | 57.6 [4.7] | 37.0 [3.2] | -11.8 | -32.3 |
| blog | im | 132 | 65.5 [1.7] | 67.2 [1.8] | – | +1.7 | – |
| blog | y4 | 176 | 105.1 [0.6] | 94.8 [5.6] | – | -10.3 | – |
| blog | zm | 161 | 97.2 [2.6] | 101.9 [3.8] | – | +4.7 | – |
| casa | i4 | 281 | 166.0 [0.3] | 135.1 [0.6] | – | -30.9 | – |
| codetriage | i4 | 219 | 118.9 [0.2] | 86.9 [28.5] | 56.6 [18.8] | -32.0 | -62.3 |
| codetriage | y4 | 267 | 171.2 [5.7] | 125.4 [0.4] | – | -45.8 | – |
| hackatime | i4 | 232 | 135.7 [3.3] | 107.6 [5.5] | 62.7 [0.2] | -28.1 | -73.0 |
| hackatime | im | 191 | 100.5 [4.0] | 91.5 [0.1] | – | -8.9 | – |
| hackatime | y4 | 283 | 192.1 [1.0] | 170.5 [11.1] | – | -21.6 | – |
| hackatime | zm | 237 | 156.3 [1.8] | 144.3 [0.1] | – | -12.0 | – |
| pingcrm | i4 | 149 | 67.4 [0.2] | 55.1 [0.1] | 39.1 [1.7] | -12.3 | -28.3 |
| pingcrm | im | 136 | 64.1 [2.5] | 65.3 [0.7] | – | +1.2 | – |
| pingcrm | y4 | 181 | 102.4 [1.7] | 94.1 [6.8] | – | -8.4 | – |
| pingcrm | zm | 160 | 93.5 [1.5] | 97.2 [1.2] | – | +3.7 | – |
| react-starter-kit | i4 | 153 | 83.0 [1.1] | 57.0 [18.2] | 44.2 [1.7] | -26.1 | -38.8 |
| react-starter-kit | im | 122 | 61.6 [1.8] | 59.3 [1.7] | – | -2.3 | – |
| react-starter-kit | y4 | 178 | 111.5 [1.1] | 79.2 [4.6] | – | -32.3 | – |
| react-starter-kit | zm | 141 | 86.0 [1.3] | 87.9 [0.4] | – | +1.9 | – |
| redprints-cfp | i4 | 174 | 90.9 [2.6] | 66.4 [0.8] | 47.1 [0.3] | -24.6 | -43.8 |
| redprints-cfp | im | 151 | 73.6 [10.3] | 78.3 [1.9] | – | +4.7 | – |
| redprints-cfp | y4 | 202 | 126.9 [0.7] | 103.6 [0.7] | – | -23.3 | – |
| redprints-cfp | zm | 182 | 112.4 [3.5] | 107.7 [2.9] | – | -4.7 | – |
| writebook | i4 | 174 | 92.8 [0.9] | 75.0 [0.0] | 54.9 [0.8] | -17.8 | -37.9 |
| writebook | im | 157 | 77.1 [4.1] | 82.6 [2.0] | – | +5.5 | – |
| writebook | y4 | 226 | 146.7 [3.9] | 128.4 [1.6] | – | -18.3 | – |
| writebook | zm | 187 | 112.8 [1.2] | 123.5 [1.3] | – | +10.7 | – |

Where the private pages are (4.0.10 interpreter, blog, pingcrm, react-starter-kit and redprints-cfp, mean MB per
worker after 2,000 requests):

| Arm | Ruby heap | main malloc arena (`[heap]`) | other anonymous (arenas, thread stacks, mmap) | JIT code |
| --- | ---: | ---: | ---: | ---: |
| plain, i4 | 23.7 | 35.1 | 18.7 | 0 |
| warmup, i4 | 12.0 | 24.5 | 22.3 | 0 |
| prefork, i4 | 6.3 | 17.4 | 18.0 | 0 |
| plain, y4 | 24.0 | 40.3 | 40.9 | 6.2 |
| warmup, y4 | 12.2 | 32.3 | 42.1 | 6.2 |
| plain, im | 21.0 | 30.0 | 15.1 | 0 |
| warmup, im | 11.7 | 20.9 | **34.8** | 0 |
| plain, zm | 21.2 | 37.9 | 32.0 | 6.0 |
| warmup, zm | 11.9 | 31.5 | **49.2** | 6.0 |

At boot (s0) a worker holds only 2–17 MB privately. Everything else is filled during the first 1,000 requests; the
second 1,000 add 0.5–3 MB.

### What a worker writes to the inherited Ruby heap

From the detail runs (4.0.10 interpreter; [raw data](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/boot_memory/data/raw.tar.xz)). Each cell is pages
whose only cause is that column, for worker 1, plain / warmup (Casa has no detail run):

| App | copied heap pages (4 KiB), plain / warmup | no visible change | new object in an inherited slot | promoted | mutated | freed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| blog | 4,937 / 2,216 | 2,812 / 1,399 | 1,203 / 335 | 337 / 0 | 359 / 415 | 1 / 52 |
| codetriage | 6,611 / 3,255 | 3,154 / 1,728 | 1,925 / 866 | 726 / 0 | 371 / 581 | 39 / 69 |
| hackatime | 8,058 / 3,793 | 2,870 / 1,811 | 1,977 / 818 | 873 / 0 | 610 / 657 | 223 / 474 |
| pingcrm | 5,274 / 2,539 | 3,371 / 1,477 | 976 / 534 | 328 / 0 | 475 / 442 | 1 / 75 |
| react-starter-kit | 4,623 / 2,136 | 2,870 / 1,296 | 802 / 411 | 433 / 0 | 335 / 369 | 1 / 48 |
| redprints-cfp | 7,287 / 2,380 | 4,325 / 1,442 | 1,291 / 461 | 839 / 0 | 326 / 402 | 34 / 62 |
| writebook | 5,576 / 3,057 | 1,873 / 1,522 | 1,689 / 765 | 730 / 0 | 411 / 566 | 61 / 186 |

* **No visible change (34–64% of copied pages, about half):** these pages hold no object whose dump differs, so the write is the GC's: age
  bits in object flags as objects survive minor GCs, and freelist links in free slots that sweeping reuses.
  `Process.warmup` (full GC, compaction, promotion of survivors) removes promotion entirely and halves these, which
  is the mechanism behind arm 2. This is Ruby territory, owned by byroot's `Process.warmup` work and fuzzyrichie's
  open ruby/ruby#20100 (permanent generation).
* **Mutated objects (4–9% of copied pages in the plain arm; the breakdown is react-starter-kit's):**
  * 50–60% are `T_DATA`, untraced or from method and proc creation: `Method`/`UnboundMethod` and Proc objects in
    `ActiveSupport::Concern`, `ActionDispatch::MiddlewareStack`, params wrapper, delegation, validations.
  * Shapes: 33 pages.
  * Hashes: Concurrent::Map backends written on first lookup, 15 pages.
  * Class ivar fields (`class_attribute`, `AbstractController::Base`): about 10 pages.

  No Rails site writes more than 19 pages (76 KB) per worker, so there is nothing to price as a Rails change.
* **Lazy fill:** objects allocated after fork and alive at the end are 24–68k objects (12–38 MB) per worker. But the
  harness's own workload ISEQs and strings, plus the page listing itself, are 4–22 MB of that. Puma's per-worker
  thread VM stacks are 5.2 MB (1 MB each, mostly untouched).
  * Rails' share is 0.9–1.1 MB from Active Record (code-generated attribute methods and the late-loaded constants
    above), 0.5–4.8 MB from Active Support (Concurrent::Map caches, the message_pack serializer) and under 0.3 MB
    each from Action Pack, Action View and Active Model.

### Ruby master and `Process.warmup` (candidate 3)

In the four apps of the region table above, on master `0d399335b7`, warmup moves Ruby heap pages to shared exactly
as on 4.0.10 (−9 MB). But anonymous memory
outside the Ruby heap and the main arena grows from 15 to 35 MB private per worker interpreted, and from 32 to 49 MB
under ZJIT. That cancels the saving. On 4.0.10 the same column moves 18.7 → 22.3 MB. Hackatime is the exception: it still saves
9 MB interpreted and 12 MB under ZJIT on master, against 28 MB on 4.0.10.

Nothing was bisected. The candidate change in range is ruby/ruby#18433 ("Process.warmup: recompute
allocatable_bytes", byroot, 2026-09). Next steps:

1. Bisect between 4.0.10 and master on pingcrm (Ruby master builds take about 10 minutes here).
2. Record it in the [Ruby 4.1 regression watch](ruby-4.1-regression-watch.md).

## Ownership searches

All searches were run on 2026-11-30 with `gh search issues --include-prs`, recent ones with `--created ">2024-01-01"`.
The searches only read; nothing was posted.

* **tzinfo:** `eager_load`, `eager`, `memory`.
* **rails/rails:**
  * `TZInfo eager`, `Process.warmup`, `warmup`, `copy-on-write`, `CoW`, `preforking`, `fork eager`;
  * `define_attribute_methods`, `check_schema_cache_dump_version`, `eagerly define attribute methods`,
    `attribute methods boot`, `attribute methods fork`, `define_proxy_call`, `CodeGenerator`;
  * `precompile templates`, `eager compile`, `actionview_precompiler`;
  * `CallbackChain compile`, `callback chain compile`, `callbacks eager`, `compile callbacks boot`.
* **puma/puma:** `Process.warmup`, `warmup`. **Shopify/pitchfork:** `warmup`.
* **ViewComponent/view_component:** `eager_load_actions`, `boot time`, `precompute`, `CacheDigest`.
* **ruby/rubygems:** `current_ruby`, `CurrentRuby`, `Bundler.setup slow`, `bundler/setup performance`,
  `allocations`, `boot time`.
* **ruby/ruby:** `Process.warmup`, `copy on write`, `CoW fork`, `inline cache fork`, `author:byroot warmup`, `cc_tbl`.
* **Code search** for `Process.warmup` in puma, rails, pitchfork, unicorn and sidekiq. Only pitchfork's docs and
  Sidekiq's CLI have it.
* **Commit history since 2025-06-01** of `attribute_methods.rb`, `code_generator.rb`, `callbacks.rb`, `template.rb`,
  the Active Support railtie and Bundler's `current_ruby.rb`.

Redmine was not searched directly.

Relevant byroot work: rails/rails#49987 (TZInfo eager load for CoW), tzinfo/tzinfo#129 (`TZInfo.eager_load!`),
ruby/ruby#7662 and #18433 (`Process.warmup`), and ruby/ruby#20277 (dedup ICs, merged 2026-11-29). On ruby/ruby#20078
(dropping per-class call caches in warmup) he called it "a double edged sword", and it was closed.

## Data

Everything is in [`bench/upstream/boot_memory/`](../../bench/upstream/boot_memory/):

* **Scripts:**
  * [`phases.rb`](../../bench/upstream/boot_memory/phases.rb), [`boot.rb`](../../bench/upstream/boot_memory/boot.rb)
    and [`bootcg.c`](../../bench/upstream/boot_memory/bootcg.c): boot;
  * [`cow.rb`](../../bench/upstream/boot_memory/cow.rb), [`cow_puma.rb`](../../bench/upstream/boot_memory/cow_puma.rb),
    [`cow.ru`](../../bench/upstream/boot_memory/cow.ru), [`cow_hooks.rb`](../../bench/upstream/boot_memory/cow_hooks.rb),
    [`cowscan.rb`](../../bench/upstream/boot_memory/cowscan.rb) and
    [`cowattr.rb`](../../bench/upstream/boot_memory/cowattr.rb): copy-on-write;
  * [`attrprof.rb`](../../bench/upstream/boot_memory/attrprof.rb): the attribute-method probe;
  * [`report.rb`](../../bench/upstream/boot_memory/report.rb): the tables.
* **Raw data:** [`data/raw.tar.xz`](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/boot_memory/data/raw.tar.xz) holds every phase JSON, the
  per-phase Callgrind sums (`*.cg.json`), every CoW `summary.json`, and the detail runs' `attr.json`. Page snapshots
  and heap dumps were deleted after aggregation (several GB).
* **Tables:** [`tables.md`](../../bench/upstream/boot_memory/tables.md), generated by `report.rb` from the raw data.
