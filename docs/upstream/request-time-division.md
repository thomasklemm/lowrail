# Request time division (TD1)

**No Rails frame takes more than 4% of a real request, and apart from one gem line no fix we found would save more
than about 4% of one.** That line is the largest avoidable cost, in the http_accept_language gem: a singleton method defined on
every request's env `Hash` makes ZJIT side-exit about 28,000 times per Mastodon request. Without it, ZJIT serves
Mastodon 24–28% faster (13.5–15.8 ms of 57 ms per request, measured), and YJIT's lead shrinks from 24–38% to
7–15%. Someone else already owns
both its fixes: a gem PR, and a ZJIT design question its team has acknowledged. Under multi-threaded Puma, most of
the time is GVL wait, which is queueing behind other threads' CPU, not a lock held too long. Database wait is 0.2–29%
of request time and the connection pool under 0.3%.

TD1 starts from whole requests in Lobsters, Mastodon and Discourse on Ruby 4.1.0 and Rails main, because earlier
per-call wins (PM3, PCC1, RF1) vanished in whole requests. The sections below divide a single-threaded request into
Rails components, list every profile frame over 1% with its owner, measure GVL, database and pool wait under Puma
with 5 threads, test interventions against those waits, and rank the candidates by saving per request. The orb has
no hardware counters (`perf stat -e cycles,instructions` is not supported), so there is no IPC.

## Setup

Lobsters, Mastodon and Discourse from the census (`script/census setup`, corpus `censustd41`) on Rails main
`24b33779f4` and Ruby 4.1.0 `149c31e378` (source build with YJIT and ZJIT), with the overlays in
[bench/upstream/td1/overlays-4.1.0](../../bench/upstream/td1/overlays-4.1.0). Mastodon and Discourse run on
PostgreSQL and Redis, Lobsters on SQLite. On top of the census seeds, Mastodon has 1,444 statuses and Discourse 1,071
posts ([seed_more.rb](../../bench/upstream/td1/seed_more.rb)). The driver replays a weighted mix of each app's routes
over HTTP: reads and writes, signed in and signed out, after ruby-bench's Lobsters mix
([plan.rb](../../bench/upstream/td1/plan.rb), [driver.rb](../../bench/upstream/td1/driver.rb)). Puma serves the app in
production mode with the probe ([probe.rb](../../bench/upstream/td1/probe.rb)): exclusive category timers around
Rack, routing, controller, Active Record, the database driver, cache, Redis, serializers and views, plus GC, JIT
compile and GVL wait per request from Ruby's thread event hooks. Harness:
[bench/upstream/td1](../../bench/upstream/td1/README.md). Host: a1.xxlarge orb, 16 vCPUs, Intel Xeon @ 2.60GHz.

Numbers in this document are Ruby 4.1.0 only. The December round on Ruby master `a296ea14e8` (Lobsters only) stays in
its archive and is not mixed in.

## Where a request's time goes, single-threaded

Single-threaded Puma, one closed-loop client, 3,000 warm-up and 2,500 measured requests per run, two runs per mode
interleaved (ZJIT, YJIT, interpreter, then again), pooled ([tables.rb](../../bench/upstream/td1/tables.rb)).
Categories are exclusive: time inside Active Record that waits on the database counts as database wait, a view
calling a URL helper counts as URL generation. Rows sum to server time; the residual is Rack, middleware and Puma's
app call. Only requests with status below 400 are counted.

Server time per request, single-threaded, ZJIT: Lobsters 10.0 ms, Mastodon 55.5 ms, Discourse 23.4 ms.

### Lobsters

| | ZJIT ms | share | YJIT ms | share | interpreter ms | share |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Rack, middleware (residual) | 0.48 | 4.8% | 0.47 | 4.9% | 0.67 | 3.5% |
| Routing | 0.03 | 0.3% | 0.03 | 0.4% | 0.07 | 0.4% |
| Controller (actions, filters) | 1.11 | 11.1% | 1.06 | 11.1% | 1.84 | 9.4% |
| Active Record, Ruby side | 1.71 | 17.1% | 1.54 | 16.2% | 3.50 | 18.0% |
| Database wait (off CPU) | 0.02 | 0.2% | 0.02 | 0.2% | 0.04 | 0.2% |
| Database driver on CPU (SQLite in process) | 0.87 | 8.7% | 0.86 | 9.0% | 1.03 | 5.3% |
| Connection pool checkout | 0.04 | 0.4% | 0.03 | 0.4% | 0.12 | 0.6% |
| View rendering | 4.09 | 40.9% | 4.01 | 42.1% | 9.80 | 50.3% |
| URL generation | 0.28 | 2.8% | 0.26 | 2.7% | 0.63 | 3.3% |
| Serialization | 0.04 | 0.4% | 0.04 | 0.4% | 0.08 | 0.4% |
| Rails.cache, Ruby side | 0.60 | 6.0% | 0.57 | 6.0% | 1.09 | 5.6% |
| Logging | 0.08 | 0.8% | 0.09 | 0.9% | 0.13 | 0.6% |
| GC | 0.45 | 4.5% | 0.46 | 4.8% | 0.46 | 2.4% |
| JIT compile | 0.17 | 1.7% | 0.06 | 0.6% | 0 | 0 |
| **Server time** | **10.00** | | **9.52** | | **19.48** | |

About 11,000 objects, 10.6 database calls and 0.03 GCs per request. A/A (run b over run a): ZJIT 1.060, YJIT
1.075, interpreter 1.016, so the 5% between ZJIT and YJIT is inside run-to-run spread and is not a result.

### Mastodon

| | ZJIT ms | share | YJIT ms | share | interpreter ms | share |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Rack, middleware (residual) | 0.75 | 1.4% | 0.63 | 1.5% | 0.92 | 1.4% |
| Routing | 0.08 | 0.1% | 0.07 | 0.2% | 0.12 | 0.2% |
| Controller (actions, filters) | 2.08 | 3.7% | 1.60 | 3.8% | 2.68 | 4.2% |
| Active Record, Ruby side | 9.44 | 17.0% | 6.49 | 15.3% | 11.49 | 18.0% |
| Database wait (off CPU) | 3.79 | 6.8% | 4.24 | 10.0% | 3.97 | 6.2% |
| Database driver on CPU | 1.16 | 2.1% | 1.14 | 2.7% | 1.05 | 1.6% |
| Connection pool checkout | 0.32 | 0.6% | 0.15 | 0.3% | 0.42 | 0.7% |
| View rendering | 0.88 | 1.6% | 0.70 | 1.6% | 1.01 | 1.6% |
| URL generation | 0.02 | 0 | 0.02 | 0 | 0.03 | 0 |
| Serialization (active_model_serializers, JSON) | 30.99 | 55.9% | 21.60 | 50.9% | 35.90 | 56.1% |
| Rails.cache, Ruby side | 1.27 | 2.3% | 0.79 | 1.9% | 1.51 | 2.4% |
| Redis calls | 1.20 | 2.2% | 1.27 | 3.0% | 1.27 | 2.0% |
| Logging | 0.45 | 0.8% | 0.41 | 1.0% | 0.61 | 0.9% |
| GC | 2.91 | 5.2% | 3.27 | 7.7% | 2.97 | 4.6% |
| JIT compile | 0.10 | 0.2% | 0.02 | 0 | 0 | 0 |
| **Server time** | **55.47** | | **42.42** | | **63.97** | |

About 38,400 objects, 82 database calls and 0.08 GCs per request. Mastodon is a JSON API app: serialization is
more than half of every request. Per run: ZJIT 55.3 and 55.7 ms, YJIT 44.7 and 40.2 ms (still getting faster after
5,500 requests), interpreter 63.9 and 64.1 ms.

**ZJIT is 24–38% slower than YJIT on Mastodon** (YJIT's slower run against ZJIT's faster one, and the reverse), and
only 13% faster than the interpreter. The gap is in serialization (31.0 against 21.6 ms) and Active Record (9.4
against 6.5 ms). On Lobsters, the two JITs are within run-to-run spread. The ZJIT census rounds never ran Mastodon
(it needs PostgreSQL), so this gap is new to Lowrail.

**The cause is one line in a gem.** `HttpAcceptLanguage::Middleware#call` runs `def env.http_accept_language` on
every request, which creates a singleton class on the Rack env `Hash`. ZJIT compiles `Hash` call sites behind a
`NoSingletonClass(Hash)` patch point. In the ZJIT stats of a Mastodon run, 157M of 157M side exits (98.9%) are that
patch point, about 28,000 per request, against 544k exits in total on Lobsters. A sampled exit trace puts 99.997% of
them on `Hash`, in `LazyIndexedAttributeSet#index_for_name`, `ActiveModel::Serializer#attributes`, Concurrent::Map
lookups and Active Record's type map. After each exit the method finishes in the interpreter, which is where the
perf profile's 11.8% interpreter loop and 6.1% frame materialization come from.

With the middleware's `call` replaced by one that sets the same env key without the singleton method
(`TD1_HAL_NOSINGLETON=1` in [td1.ru](../../bench/upstream/td1/td1.ru); Mastodon never calls `env.http_accept_language`,
its `Localized` concern parses the header itself), single-threaded ZJIT, two pairs interleaved, same request
sequence ([compare.rb](../../bench/upstream/td1/compare.rb), 95% bootstrap intervals over 2,500 requests):

| Pair | Baseline | Without the singleton | Ratio (95%) | Serialization | Active Record, Ruby side |
| --- | ---: | ---: | ---: | ---: | ---: |
| a | 56.51 ms | 40.67 ms | 0.720 (0.713–0.727) | 33.5 → 23.5 ms | 10.2 → 6.7 ms |
| b | 56.93 ms | 43.47 ms | 0.764 (0.754–0.774) | 33.7 → 25.4 ms | 10.2 → 7.1 ms |
| A/A, baseline b over a | | | 1.007 (0.998–1.018) | | |

YJIT barely notices: one pair gave 38.7 → 37.9 ms (ratio 0.978, 0.965–0.992), inside YJIT's own A/A spread, so no
claim. With the change, ZJIT is still 7–15% slower than YJIT on Mastodon (ratios 0.93 and 0.87 against the same YJIT
run). ZJIT stats on the changed app: side exits 157M → 1.9M per run (`NoSingletonClass` 155M → 209k). The gem change is iain/http_accept_language#80 (open since 2026-11-03, opt-in
flag, by another contributor, who reports the same Mastodon effect). On the ZJIT side, ruby/ruby#19658 (stop these
patch points from side-exiting on every call) and #19669 were closed: XrXr agreed it is a problem and that the
speculation is deliberately aggressive, with no general answer yet. 4.1.0 still has the behaviour #19658 describes:
`has_singleton_class_of` is true only while a class has no patch points, so ISEQs compiled later re-add the patch
point. Both fixes have owners, so there is no queue item; the number is the contribution.

### Discourse

| | ZJIT ms | share | YJIT ms | share | interpreter ms | share |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Rack, middleware (residual) | 0.37 | 1.6% | 0.39 | 1.7% | 0.65 | 1.9% |
| Routing | 0.04 | 0.2% | 0.04 | 0.2% | 0.09 | 0.3% |
| Controller (actions, filters) | 2.65 | 11.3% | 2.69 | 11.5% | 3.70 | 11.0% |
| Active Record, Ruby side | 5.86 | 25.0% | 5.78 | 24.7% | 9.53 | 28.4% |
| Database wait (off CPU) | 6.78 | 29.0% | 6.94 | 29.7% | 7.49 | 22.3% |
| Database driver on CPU | 1.10 | 4.7% | 1.11 | 4.7% | 1.14 | 3.4% |
| Connection pool checkout | 0.04 | 0.2% | 0.05 | 0.2% | 0.14 | 0.4% |
| View rendering | 0.15 | 0.6% | 0.15 | 0.6% | 0.34 | 1.0% |
| Serialization (active_model_serializers 0.8, JSON) | 4.08 | 17.4% | 3.98 | 17.0% | 7.84 | 23.4% |
| Redis calls | 0.89 | 3.8% | 0.92 | 3.9% | 1.11 | 3.3% |
| Logging (logster) | 0.49 | 2.1% | 0.52 | 2.2% | 0.61 | 1.8% |
| GC | 0.52 | 2.2% | 0.56 | 2.4% | 0.53 | 1.6% |
| JIT compile | 0.21 | 0.9% | 0.08 | 0.3% | 0 | 0 |
| GVL wait (Discourse's own background threads) | 0.40 | 1.7% | 0.38 | 1.6% | 0.64 | 1.9% |
| **Server time** | **23.40** | | **23.41** | | **33.52** | |

About 11,100 objects, 77 database calls and 0.03 GCs per request. Thread CPU is 13.6 of 23.4 ms: the rest is
PostgreSQL, Redis and V8. The probe has no V8 category, so post cooking (10.5% of request time in the Vernier
profile) counts toward whichever category was open when it ran. A/A: ZJIT 0.925, YJIT 0.885, interpreter 1.012; ZJIT and YJIT are the same within
that spread. Rows under 0.1 ms (URL generation, Rails.cache, job enqueue) are left out.

The probe's own cost, one run each (outer timer only against the full category timers, ZJIT, GVL hook off): Lobsters
9.70 → 9.92 ms (+2.2%), Mastodon 53.2 → 52.1 ms (−2.1%), Discourse 21.5 → 22.7 ms (+5.3%). These are within the A/A
spread above, so the probe costs at most a few percent and the shares stand.

### What the division says about where to look

The database wait is 0.2% (Lobsters, SQLite), 6.8% (Mastodon) and 29% (Discourse) of a single-threaded request. The
Ruby side of Active Record is 16–25% in every app, more than the database itself everywhere but Discourse. The
biggest single category is the app's output layer: views on Lobsters (41%), serializers on Mastodon (56%), Active
Record plus serializers on Discourse (42%). Rack, middleware and routing together stay under 5%, GC at 2–5% and JIT
compile under 2%. A fix that touches only one of the small rows cannot move a request by more than that row.

## Frames over 1% of request time

Vernier in wall mode (500 µs), single-threaded Puma, ZJIT, 3,000 requests after 5,000 warm-up requests
([vernier_frames.rb](../../bench/upstream/td1/vernier_frames.rb), call paths from
[vernier_callers.rb](../../bench/upstream/td1/vernier_callers.rb)). Self time, as a share of request time. A C
function's time is explained by its Ruby callers. Owners: a Rails component, a gem, Ruby, or the app.

**No Ruby-level frame reaches 4% of request time in any app.** The CPU is spread over hundreds of frames in Active
Record, Action View, Active Support and the apps' serializers. What reaches 1% is listed in full.

### Lobsters (96% running, 3.5% off CPU)

| Frame | Self | Who calls it, owner |
| --- | ---: | --- |
| `SQLite3::Statement#step` | 3.7% | `SQLite3::Statement#each` 3.4%: the sqlite3 gem's C extension running queries (SQLite itself) |
| `SQLite3::Statement#prepare` | 3.4% | `SQLite3::Statement#initialize` 3.4%: statements prepared per query (sqlite3, Active Record's SQLite adapter) |
| `Regexp#match?` | 2.3% | `Inflector#apply_inflections` 0.6% (Active Support), `TagHelper#ensure_valid_html5_tag_name` 0.5% and `AssetUrlHelper#asset_path` 0.4% (Action View) |
| `Marshal.load` | 2.1% (4.3% inclusive) | `ActiveSupport::Cache` serializer under `Rails.cache.fetch`: entries read from Solid Cache on SQLite (Active Support, Ruby's Marshal) |
| `Digest::Base#<<` | 1.6% | `Rack::ETag#digest_body` 1.6%: SHA-256 over every response body (rack, in Rails' default middleware) |
| `String#match?` | 1.5% | `ERB::Util.xml_name_escape` 0.8% (Active Support), `Journey::Router::Utils::UriEncoder#escape` 0.4% (Action Pack) |
| `home/index.html.erb` | 1.3% (29.5% inclusive) | the app's front page template |
| `TagBuilder#append_tag_option` | 1.2% (2.8% inclusive) | Action View's tag attribute building |

Just under 1%: `Zlib::Inflate.inflate` off CPU 1.0%, commonmarker 0.9%, `TagBuilder#tag_options` 0.9% (4.8%
inclusive), `Random.urandom` 0.8% (0.55% from `RequestForgeryProtection#mask_token`, one `getrandom` call per form
on the page), Psych 0.7% (Active Record's YAML column coder for activerecord-typedstore columns). By caller owner:
Active Record 25.8%, Active Support 18.7%, Action View 11.4%, Action Pack 10.5%, sqlite3 7.6%, app 5.4%.

### Mastodon (91% running, 9.4% off CPU)

| Frame | Self | Who calls it, owner |
| --- | ---: | --- |
| `PG::Connection#block` off CPU | 7.2% | waiting for PostgreSQL results (pg) |
| `Kernel#respond_to?` | 2.0% | `ActiveModel::Serializer#read_attribute_for_serialization` 1.4% (active_model_serializers 0.10) |
| `LazyIndexedAttributeSet#to_hash` | 1.8% (3.4% inclusive) | `ActiveRecord::AttributeMethods#attributes`, called by the app's `Status#local?` 2.0%, `Status#reply?` 0.4% and the `AccountStat`/`StatusStat` counters 1.0%, which read one column through `attributes['local']` and so build every attribute (app, Active Model) |
| `LazyIndexedAttributeSet#index_for_name` | 1.7% | 0.6% from the same `to_hash`, the rest from attribute reads (Active Model) |
| `Regexp#match?` | 1.6% | `Inflector#apply_inflections` 0.9%: `String#singularize` and `#pluralize` from `ActiveModel::Serializer::Fieldset#fields_for` on every `serializable_hash` (active_model_serializers) |
| `RedisClient::HiredisConnection#_read` off CPU | 1.3% | Redis replies (hiredis-client), mostly `Setting.[]` through `Rails.cache` |
| `Regexp#match` | 1.3% | `URI::RFC3986_Parser#split` 0.6% (uri), `JSONAPI::IncludeDirective#valid?` 0.5% (jsonapi-renderer) |
| `String#scan` | 1.0% | the app's URL and hashtag extractors (uts58, app) |

By caller owner: Active Record 23.6%, active_model_serializers 18.3%, Active Support 11.1%, Active Model 7.9%, app
6.5%, Action Pack 5.9%. `ActiveModel::Serializer#serializable_hash` is 61.8% of request time inclusive.

### Discourse (57% running, 43% off CPU)

| Frame | Self | Who calls it, owner |
| --- | ---: | --- |
| `PG::Connection#block` off CPU | 25.0% | waiting for PostgreSQL results (pg) |
| `MiniRacer::Context#call` off CPU | 6.5% | `PrettyText.markdown`: cooking posts in V8 (app, mini_racer) |
| `PG::Connection#exec` off CPU | 4.7% | queries through rack-mini-profiler's PG patch (still database time) |
| `MiniRacer::Context#low_memory_notification` off CPU | 4.0% | `PrettyText.protect`: a full V8 GC after every cook, because Discourse's default `mini_racer_single_threaded = true` asks for it (app) |
| `PG::Connection#send_query` | 2.3% | Active Record's PostgreSQL adapter sending queries (pg) |
| `IO#wait_readable` off CPU | 2.1% | Redis replies (redis-client) |
| `ActiveModel::Serializer#include?` | 1.1% (17.2% inclusive) | active_model_serializers 0.8 |
| `Thread::Backtrace::Location#to_s` | 1.1% | `Logster::Logger#add_with_opts`: a full backtrace captured and joined for every log line, including info lines its store drops in production (logster) |
| `BasicSocket#__write_nonblock` | 1.0% | Redis and PostgreSQL writes |
| `PG::Connection#block` running | 1.0% | pg's result loop |

Logster's whole `add_with_opts` is 1.8% of request time. By caller owner: Active Record 27.0%, app 8.2%,
active_model_serializers 3.6%, Active Model 2.8%, Active Support 2.7%, logster 1.6%.

### Native profile

perf (cpu-clock at 1,999 Hz; the orb has no hardware counters) on the same single-threaded setup. The Ruby build has
no frame pointers, so these are flat symbols without callers.

Groups from [perf_groups.rb](../../bench/upstream/td1/perf_groups.rb), as shares of process CPU:

| | Lobsters | Mastodon | Discourse |
| --- | ---: | ---: | ---: |
| Ruby binary (interpreter, VM, GC, core classes) | 57.9% | 71.5% | 45.8% |
| ZJIT-compiled code | 18.5% | 13.2% | 14.6% |
| libc | 8.7% | 8.2% | 7.2% |
| kernel | 3.8% | 5.2% | 15.9% |
| database client (sqlite3_native; libpq and pg_ext) | 4.6% | 0.7% | 2.2% |
| sha2 (Rack::ETag) | 1.5% | 0.4% | under 0.1% |
| mini_racer (V8) | 0 | 0 | 12.5% |
| Interpreter loop (`vm_exec_core`, `ruby_debug_vm_exec`) | 2.2% | 11.8% | 1.9% |
| ZJIT frame materialization and exits (`zjit_frame_write_stack`, `zjit_materialize_frames`, materialize_exit trampoline) | 0.4% | 6.1% | 0.3% |
| Generic sends and method lookup (`rb_vm_opt_send_without_block`, `vm_lookup_cc`, `rb_managed_id_table_lookup`, `rb_id_table_lookup`, `callable_method_entry_or_negative`) | 7.0% | 9.2% | 8.2% |
| glibc malloc and free (`_int_malloc`, `__malloc_usable_size`, `malloc`, `malloc_consolidate`, `unlink_chunk`, `_int_free*`) | 5.9% | 6.2% | 4.4% |
| GC (`gc_*`) | 2.1% | 2.9% | 2.0% |
| Onigmo regexps | 3.1% | 2.8% | 0.8% |

Symbols at or over 1% outside these rows: `rb_Digest_SHA256_Transform` 1.5% (Rack::ETag) and `memmove` 1.0% on
Lobsters; `vm_base_ptr` 1.2%, the kernel's `_raw_spin_unlock_irqrestore` 1.1%, and the interpreter's call setup
(`vm_call_iseq_setup_normal_0start_0params_0locals` 1.1%, `vm_call_cfunc_with_frame_` 1.0%) on Mastodon; on Discourse
the kernel's context switching (`_raw_spin_unlock_irqrestore` 4.0%, `finish_task_switch` 3.1%; which waits cause it is not
shown), V8's regexp bytecode optimizer 2.2% and V8 GC marking 1.3% (both
plausibly from the forced V8 GC after each cook throwing away compiled regexps; not shown), and
`find_table_entry_ind` 1.1%. Without call
chains, whether the generic sends come from ZJIT-compiled code (sends ZJIT did not specialize) or from C is inferred,
not shown. `__malloc_usable_size` (1.3% on both) is Ruby's malloc accounting on glibc. Mastodon's interpreter loop
and frame materialization are ZJIT side exits from the http_accept_language singleton (see the Mastodon division
above).

## GVL, database and pool wait under Puma with 5 threads

One Puma process with 5 threads, closed-loop clients without think time (3 and 6 clients), then 2 workers × 5
threads at 6 clients. ZJIT. Server time is from the app call to the response; GVL wait is the time a request's
thread was ready to run but waited for the GVL; database and Redis wait are their off-CPU time without the GVL wait
that follows them.

| App, clients | req/s | Server time | Thread CPU | GVL wait (p99) | DB wait | Redis | Pool checkout |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Lobsters, 3 | 90.0 | 25.3 ms | 10.9 (43%) | 14.3 ms, 56% (81) | 0.02 | 0 | 0.04 |
| Lobsters, 6 | 89.6 | 51.5 ms | 11.0 (21%) | 37.2 ms, 72% (166) | 0.03 | 0 | 0.04 |
| Lobsters, 2 workers, 6 | 130.7 | 35.8 ms | 10.8 (30%) | 23.2 ms, 65% (147) | 0.02 | 0 | 0.04 |
| Mastodon, 3 | 18.0 | 160.5 ms | 55.0 (34%) | 101.3 ms, 63% (327) | 4.1 (2.6%) | 1.3 | 0.40 |
| Mastodon, 6 | 19.6 | 253.1 ms | 50.4 (20%) | 198.2 ms, 78% (497) | 4.2 | 1.4 | 0.39 |
| Mastodon, 2 workers, 6 | 24.1 | 217.7 ms | 56.0 (26%) | 156.9 ms, 72% (555) | 4.5 | 1.4 | 0.33 |
| Discourse, 3 | 56.3 | 50.9 ms | 15.8 (31%) | 23.5 ms, 46% (144) | 7.1 (14%) | 1.2 | 0.05 |
| Discourse, 6 | 60.9 | 81.7 ms | 14.9 (18%) | 49.0 ms, 60% (290) | 6.8 (8%) | 1.2 | 0.05 |
| Discourse, 2 workers, 6 | 145.2 | 39.0 ms | 12.3 (32%) | 18.2 ms, 47% (107) | 5.7 (15%) | 0.8 | 0.05 |

At moderate load, with 3 clients each waiting about five times the single-thread service time between requests
(50, 225 and 100 ms), the process is 37–52% busy and the picture changes:

| App, moderate load | req/s | GVL busy | Server time | Thread CPU | GVL wait, mean (p50, p99) | DB wait | Redis | Pool |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Lobsters, think 50 ms | 46.4 | 48% | 11.6 ms | 10.3 (88%) | 1.34 ms, 11.5% (0.00, 21.5) | 0.02 | 0 | 0.04 |
| Mastodon, think 225 ms | 9.6 | 52% | 75.3 ms | 54.3 (72%) | 16.4 ms, 21.8% (0.12, 172) | 4.1 (5.4%) | 1.3 | 0.32 |
| Discourse, think 100 ms | 22.5 | 37% | 32.1 ms | 16.4 (51%) | 4.85 ms, 15.1% (0.76, 41.8) | 7.6 (23.7%) | 1.2 | 0.06 |

GVL wait by where the thread left the GVL, ms per request at moderate load: Lobsters controller 0.85 (the page cache's
file writes), cache 0.33 (zlib), log 0.16; Mastodon db 10.0, redis 5.9, log 0.35; Discourse db 3.5, redis 1.0.

### These runs are GVL-saturated, so most of the wait is queueing

At 3 clients without think time, thread CPU × throughput is 98% of one GVL for Lobsters (10.9 ms × 90/s), 99% for
Mastodon (55 ms × 18/s) and 89% for Discourse (15.8 ms × 56/s). A process cannot run more Ruby than one GVL allows,
so the throughput ceiling is 1 / thread CPU: 92, 18 and 63 requests per second, which the runs reach. In this state
most GVL wait is a thread waiting its turn after any blocking call, not a lock held longer than needed: Mastodon's
wait is filed after PG (67 ms of 101) and Redis (33 ms) because those are where its threads leave the GVL. A second
worker adds throughput (Lobsters +46%, Mastodon +23%, Discourse +138%) because it adds a GVL. The two workers took
unequal shares of the requests (1,207 and 2,811; 2,824 and 1,176), so a second worker gives less than it could; we
did not check why (keep-alive connections staying with one worker is a guess).

Connection-pool checkout costs 0.04–0.4 ms per request in every run, under 0.3% of server time: with 5 threads and
a pool of 5 no request waited for a connection. Database wait is 0.02 ms on Lobsters (SQLite in process), 4 ms on
Mastodon (2.6%) and 6–7 ms on Discourse (8–15%).

### Where threads give up the GVL

Vernier's thread states at 6 clients (wall mode, 1 ms) show where request threads stall and who holds the GVL
meanwhile ([gvl_holders.rb](../../bench/upstream/td1/gvl_holders.rb)). Shares are of request samples.

| App | Stalled | Biggest stalls (owner) |
| --- | ---: | --- |
| Lobsters | 73% | Zlib::Inflate in the cache's Marshal load 28% (ruby/zlib via Active Support cache); Logger::LogDevice's Monitor 15.7% plus its IO#write 4.2% (logger); page-cache file writes about 25% (the app's actionpack-page_caching, File.atomic_write in Active Support) |
| Mastodon | 80% | PG get_result 49.8% (pg); hiredis flush and read 28.4% (hiredis-client); Logger IO#write 0.8% |
| Discourse | 64% | PG get_result 43.1% (pg); redis-client read 10.0%; Redis#synchronize's Monitor 4.9% (redis); rack-mini-profiler's PG exec 4.9% |

The holders while Mastodon threads wait are Active Record 32%, active_model_serializers 9%, Active Support 8% and
Active Model 6%: ordinary request CPU. On Mastodon, `Setting.[]` reads go through `Rails.cache` (Redis) and cause
13.7% of the stalled time; that is the app's design.

### Interventions: what removing a wait changes

Each intervention ran once at 3 clients without think time (saturated), next to a fresh baseline: a 10 ms thread
timeslice instead of Ruby's 100 ms (`RUBY_THREAD_TIMESLICE=10`), `Rails.cache` without compression, zlib patched to
keep the GVL for inputs under 64 KB ([zlib-nogvl-min.patch](../../bench/upstream/td1/zlib-nogvl-min.patch), loaded via
`RUBYLIB`, confirmed in each app's load path), and logging at `fatal`.

| App | Run | req/s | Client latency mean (p99) | Server time | Thread CPU | GVL wait (p99) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Lobsters | baseline | 89.9 | 33.3 (107.5) | 25.3 | 10.89 | 14.2 (84.8) |
| Lobsters | timeslice 10 ms | 89.7 | 33.4 (88.8) | 26.8 | 10.90 | 15.7 (65.7) |
| Lobsters | cache uncompressed | 89.5 | 33.5 (88.1) | 22.8 | 10.85 | 11.7 (61.9) |
| Lobsters | zlib keeps the GVL < 64 KB | 90.2 | 33.2 (89.5) | 22.8 | 10.76 | 11.7 (62.2) |
| Lobsters | logging off | 90.8 | 33.0 (106.8) | 23.6 | 10.76 | 12.8 (78.2) |
| Mastodon | baseline | 17.8 | 168.8 (467.7) | 161.7 | 55.59 | 101.8 (340.7) |
| Mastodon | timeslice 10 ms | 17.8 | 167.9 (462.0) | 161.7 | 55.15 | 102.6 (301.7) |
| Mastodon | cache uncompressed | 17.4 | 172.3 (469.9) | 165.1 | 56.60 | 104.1 (340.1) |
| Mastodon | zlib keeps the GVL < 64 KB | 17.9 | 167.5 (476.9) | 160.4 | 55.10 | 101.1 (345.0) |
| Mastodon | logging off | 17.9 | 167.5 (450.4) | 160.6 | 55.10 | 101.3 (329.0) |
| Discourse | baseline | 60.4 | 49.6 (242.6) | 47.3 | 14.70 | 22.1 (130.9) |
| Discourse | timeslice 10 ms | 74.5 | 40.2 (146.9) | 37.8 | 12.12 | 19.2 (80.4) |
| Discourse | cache uncompressed | 52.1 | 57.5 (290.3) | 54.8 | 17.12 | 25.5 (151.7) |
| Discourse | zlib keeps the GVL < 64 KB | 55.7 | 53.8 (255.4) | 51.3 | 15.98 | 24.0 (136.2) |
| Discourse | logging off | 55.2 | 54.3 (268.2) | 51.7 | 16.07 | 23.7 (140.1) |

In a saturated closed loop, mean client latency is fixed by clients ÷ throughput (3 / 90 per second = 33 ms on
Lobsters), so an intervention that does not change throughput can only move time between queues and change the
tail. On Lobsters both zlib changes remove the cache's GVL wait (6.1 → 0.6 and 0.01 ms per request) and cut p99
client latency from 107.5 to 88–90 ms; throughput stays at 90 per second. The 10 ms timeslice trims Lobsters' p99
the same way (88.8 ms) by preempting long CPU stretches sooner. Logging off changes neither throughput nor the tail.
On Mastodon no intervention moves anything beyond run-to-run noise; its cache waits were under 0.5 ms to begin
with.

Discourse's runs disagree with each other more than the interventions differ: thread CPU per request moved from 12.1
to 17.1 ms between runs of the same route mix, and the 3-client gvl run of the same configuration gave 56.3 req/s
against this baseline's 60.4. Two more pairs of baseline and 10 ms timeslice, interleaved, settle it: baseline 60.4,
78.2 and 80.2 req/s, timeslice 74.5, 65.2 and 62.6. Throughput follows thread CPU per request (11.2 to 14.7 ms),
which shifts between runs of the same route mix regardless of the timeslice; why it shifts was not found. **The
timeslice changes nothing on Discourse**, and at moderate load on Mastodon it raised GVL wait from 16.4 to 23.9 ms
(one run each). Discourse's other single-run interventions cannot be read against this run-to-run spread either.

### zlib's GVL release helps only a saturated process

Zlib releases the GVL around every `inflate()` call. With five threads competing, giving it up sends the caller to the
back of the queue: a 2 KB inflate that takes 0.014 ms alone took 0.72 ms of wall time with 2 busy threads and 3.1 ms
with 5 ([zlib_small.rb](../../bench/upstream/td1/probes/zlib_small.rb)). Keeping the GVL for inputs under 64 KB keeps
it at 0.014 ms. In saturated Lobsters this removes 6 ms of GVL wait per request and cuts p99 latency by 18 ms (table
above).

At moderate load it does the opposite. Lobsters, 5 threads, 3 clients with 50 ms think time, two runs each,
interleaved:

| Run | req/s | Client latency mean (p99) | GVL wait, total | under the cache | under the controller |
| --- | ---: | ---: | ---: | ---: | ---: |
| baseline a | 45.6 | 15.5 (51.4) | 1.51 | 0.47 | 0.86 |
| zlib keeps the GVL a | 45.3 | 16.0 (48.5) | 1.98 | 0.01 | 1.59 |
| baseline b | 45.2 | 16.2 (47.5) | 1.61 | 0.45 | 0.92 |
| zlib keeps the GVL b | 43.7 | 18.4 (54.9) | 2.35 | 0.02 | 2.01 |

The cache wait goes away, but wait under the controller (the page cache's file writes) grows by more, and the total
grows in both pairs. A held 0.014 ms inflate cannot by itself add 0.5–0.8 ms of wait per request, so the cause is not
shown; two pairs establish the direction, not the size. Either way, the release costs latency only when every thread
is runnable, which a well-sized deployment avoids, and the patch does not help at realistic load. The ruby/zlib
candidate is parked (queue item ZGV1).

## Ranked candidates

Saving per request and share of request time, single-threaded ZJIT unless stated. "Measured" means an interleaved
cohort on this orb; "estimate" means a profile share, unmeasured as a change.

| Rank | Candidate | Owner | Saving per request | Share | Status |
| ---: | --- | --- | ---: | ---: | --- |
| 1 | Stop defining `env.http_accept_language` per request (ZJIT side exits on every `Hash` call site) | http_accept_language gem; ZJIT | 13.5–15.8 ms | 24–28% of a ZJIT Mastodon request, measured; YJIT unchanged within noise | Owned: gem PR iain/http_accept_language#80 (open, opt-in flag, by another contributor); ZJIT's side acknowledged and declined for now (ruby/ruby#19658, #19669, closed). No queue item. |
| 2 | Mastodon reads one column through `attributes['local']` and similar | Mastodon (app) | up to about 1.9 ms | 3.4% of Mastodon, estimate from a profile taken with the exits above, so likely smaller after rank 1 | MATR1, held: Mastodon's AI policy bars it |
| 3 | Discourse runs a full V8 GC (`low_memory_notification`) after every post cook | Discourse (app default `mini_racer_single_threaded = true`) | about 0.9 ms | 4.0% of Discourse, estimate | Finding only: a configuration trade-off (memory against time), not an exact fix |
| 4 | Logster builds a full backtrace for info lines its store drops in production | logster | about 0.33 ms | 1.4% of Discourse, estimate | LGS1, held, not built |
| 5 | Lobsters' SQLite statements sent unprepared are parsed on every query | Active Record SQLite adapter, or the app's queries | up to about 0.34 ms | 3.4% of Lobsters, estimate | Lead: which queries run with `prepare: false` is not yet found |
| 6 | active_model_serializers 0.10 singularizes and pluralizes the type on every `serializable_hash` (`Fieldset#fields_for`) | active_model_serializers | about 0.8 ms | 1.5% of Mastodon, estimate | Finding only: owned by open PRs rails-api/active_model_serializers#2370 and #2450; a memoization PR (#2474) was closed |
| 7 | `Rack::ETag` SHA-256 over every response body | rack, Rails default middleware | about 0.16 ms | 1.6% of Lobsters, estimate | Finding only: removing it changes responses |
| 8 | `LazyIndexedAttributeSet#to_hash` looks each index up twice | Rails (Active Model) | under 0.3 ms | 0.6% of Mastodon, estimate | LIAH1, parked below the bar |
| 9 | zlib keeps the GVL for small inputs | ruby/zlib | none at moderate load | tail latency at saturation only | ZGV1, parked: worse at moderate load (measured) |

Nothing else in the multi-threaded runs points at a lock held longer than needed. Pool checkout is under 0.3% in
every run. Most GVL wait is queueing behind other threads' CPU, which only a second process removes. The Logger's
Monitor and its GVL-releasing `IO#write` are visible stalls on Lobsters, but logging off changed neither throughput
nor latency. Redis wait on Discourse sits behind `Redis#synchronize`, which serializes a shared connection by design.

## Data

Raw runs (request records, Vernier profiles, perf reports, ZJIT stats and exit-trace summaries; tokens and API keys in
the plans redacted, `perf.data` replaced by text reports):
[runs-2026-12-25-v4.1.0-149c31e378.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/46405d7c1eff89f3f18d107465b0fd329046f100/bench/upstream/td1/runs-2026-12-25-v4.1.0-149c31e378.tar.xz),
row in [data.tsv](../../data.tsv). Harness and commands: [bench/upstream/td1](../../bench/upstream/td1/README.md).
