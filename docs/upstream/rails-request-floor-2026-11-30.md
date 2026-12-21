# What every Rails request pays: the request floor and the cost of logging (2026-11-30)

A fresh `rails new --api` app on Rails main, measured in production, split into what each part of the stack costs
per request. The same requests and 26 census workloads were then measured with production logging as generated and
with logging at `:fatal`. Nothing was built, queued or posted upstream; Thomas sees the numbers first.

**Result.**

* **The floor.** A JSON action (`GET /items/42`, `render json:` with `params[:id]`) executes **1.26M instructions
  and allocates 267 objects** in the interpreter, **0.72M** under YJIT and **0.77M** under ZJIT (Ruby master
  `0d399335b7`). With logging at `:fatal` the same request is 0.93M / 0.52M / 0.56M and 186 objects. The
  middleware stack (about 22%), rendering (12%), executor hooks (8–10%), Notifications (7–10%), params (8%) and
  structured events (9–11%) make up most of it.
* **Logging is 25–29% of that request** in all three modes: 328k instructions and 81 objects in the interpreter,
  204k under YJIT, 211k under ZJIT, with A/A ≤ 1.6%. Structured events (25% of the logging cost), log-subscriber
  messages (20%), `request.remote_ip` for the "Started" line (11%) and the write path (8%) are the largest parts.
  **On census workloads it is smaller, 4.7% mean, 4.1% median and 10.9% max** (26 workloads, 3 apps, interpreter):
  the same fixed ~0.3M instructions on requests 3–16 times larger. **Thread CPU time falls by 30% in the
  interpreter and 32–33% under ZJIT** at `:fatal` (A/A intervals contain 0; YJIT not JIT-flat, no claim), more than
  the instructions do, because Callgrind doesn't count the `write(2)` calls ([wall time](#wall-time)).
* **A generated app's `/up` logs nothing.** `config.silence_healthcheck_path = "/up"` wraps it in
  `Rails::Rack::SilenceRequest`, so logging changes it by at most 0.3% (interpreter; 0.0% under ZJIT). Snails' Rails app
  routes `/up` to its own controller without that setting, so its requests log four lines, like `GET /ok` here.
  Their −30% with logging on is the same size as what `GET /ok` shows here: 25–27% fewer instructions and 30–33% less CPU time at `:fatal`.
* **The census runs at `:fatal`** (harness and `script/census` set `RAILS_LOG_LEVEL=fatal`, `Rails.logger.level =
  :fatal` and `ActiveRecord::Base.logger = nil`). Census rankings therefore never show the logging cost.
  Every other line's share is about 5% too high on average (up to 12%) for an app that logs at `:info`. The
  ranking order among those lines doesn't change. The logging floor (tags, gates, the Rack logger) stays in the
  census.
* **Candidates:** one free Rails lead, RF1: `LookupContext#formats=` validates every registered MIME type on each
  request with `Accept: */*`, 3.5% of the interpreted request and 4.5% under YJIT and ZJIT. The structured-event
  gate (RF2), `BroadcastLogger` tag dispatch (RF3), the "Started" line (RF5) and `resolve_payload` (RF6) are
  covered by open PRs. The parameter-filter cost is a Ruby regexp lead (RF4b). Ranked list in
  [Candidates](#candidates).

## Pins and method

* **Rails main** [`8b77cc819b`](https://github.com/rails/rails/commit/8b77cc819b9cae8474619b499094fe1fe0df9460)
  (2026-11-30 19:00 UTC), as a path gem.
* **Ruby.** The ZJIT pass needs `compiled_side_exit_count` for the JIT-flat gate. 4.0.10 doesn't have it
  ([rk3/delegate](../../bench/upstream/rk3/delegate/README.md)), so **all three modes of the main tables ran on the
  master build `0d399335b7`** (`--enable-zjit --enable-yjit`, built by
  [`zjit_gap_bet/setup.sh ruby`](../../bench/upstream/zjit_gap_bet/setup.sh); `ruby 4.1.0dev
  (2026-11-27T16:40:23Z HEAD 0d399335b7)`). **The interpreter and YJIT were repeated on 4.0.10** (`a704b7cd95`, the
  DECISIONS pin) and agree within 1.3% on every total
  ([table-4.0.10.md](../../bench/upstream/request_floor/table-4.0.10.md)). The census-workload comparison ran on
  4.0.10. Each comparison uses one Ruby.
* **App** ([`setup.sh`](../../bench/upstream/request_floor/setup.sh)): `rails new --api --dev` from that Rails,
  its production config unchanged, plus two actions: `GET /items/42` (`render json: { id: params[:id].to_i, … }`)
  and `GET /ok` (Snails' `UpController`, `render json: { "status" => "ok" }`), next to the generated `GET /up`
  (`rails/health#show`). A second copy differs in one line: `ENV.fetch("RAILS_LOG_LEVEL", "fatal")`. The logger is
  the generated `TaggedLogging.logger(STDOUT)` with `log_tags = [:request_id]`. STDOUT goes to `/dev/null` with
  `STDOUT.sync = true`, as Puma sets it (`mutate_stdout_and_stderr_to_sync_on_write`), so each line is one
  `write(2)`.
* **Requests:** `Rails.application.call(env.dup)` on a constant env per path (`Rack::MockRequest.env_for`, Host,
  `Accept: */*`, a k6 user agent, `REMOTE_ADDR` 127.0.0.1); the body is iterated and closed, so `BodyProxy#close`
  runs `Rails::Rack::Logger`'s finish. No Puma, no socket. The env has no `rack.input`, as Rack 3 allows; Puma
  sets one (see RF4).
* **Instructions and their split** ([`floor_profile.rb`](../../bench/upstream/request_floor/floor_profile.rb),
  [`floor_run.sh`](../../bench/upstream/request_floor/floor_run.sh)): census 8's patched Callgrind and Ruby-stack
  sampler (`script/cpu-census`'s `/opt/c8-valgrind`, `cpu_sampler.c`). Each process warms 2,000 requests. Under
  YJIT and ZJIT it then warms until three 200-request windows in a row compile nothing (cpu_harness.rb's gate).
  The measured window is 200 requests with the client Ir of the measuring thread and one stack sample per ~2,048
  Ir (about 120,000 samples per cell). Then come 200 requests with allocation tracing. Fixed heap
  ([`heap.sh`](../../bench/upstream/census14/heap.sh)); no GC ran in any window. **A/A:** every cell ran in two
  fresh processes (reps a and b).
* **Split** ([`floor_table.rb`](../../bench/upstream/request_floor/floor_table.rb)): each sample goes to the
  innermost frame on its stack that a rule names, so work in a callee counts under the callee's part.
  `ActiveSupport::Callbacks` matches no rule, so callback machinery counts under whoever runs the callbacks: the
  executor or the controller. Allocations go by the file that allocated them.
* **Census workloads** ([`census_logging.sh`](../../bench/upstream/request_floor/census_logging.sh)):
  `script/cpu-census` on Blog, Redprints CFP and react-starter-kit (26 workloads, all SQLite, all with the
  generated `TaggedLogging.logger(STDOUT)` at `RAILS_LOG_LEVEL` default `info`), Ruby 4.0.10, interpreter. Labels
  `lgen`/`lgen2` set the new `CENSUS_LOGGING=generated` (the harness then leaves the app's level and Active Record
  logger alone and sends STDOUT to `/dev/null`, sync). `lfat`/`lfat2` are the census as always.
* **Wall time:** `script/upstream-bench --wall` with base = generated, candidate = `:fatal`
  ([`logging_wall.rb`](../../bench/upstream/request_floor/logging_wall.rb)).
* Orb: a1.xxlarge, Intel(R) Xeon(R) Processor @ 2.60GHz, 16 vCPUs.

## The floor, by part (Ruby master `0d399335b7`, logging as generated)

`GET /items/42`, instructions per request (mean of two processes) and share. Objects in the interpreter.
Every YJIT and ZJIT window here was JIT-flat; A/A 0.03% / 0.05% / 0.07%
([full tables](../../bench/upstream/request_floor/table-master.md)).

| Part | Interpreter Ir | % | YJIT Ir | % | ZJIT Ir | % | Objects |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Middleware stack (Rack and Action Dispatch middleware, request and response objects, ETag, request id) | 290,700 | 23.0% | 156,600 | 21.7% | 164,100 | 21.2% | 56 |
| Static file probes (`ActionDispatch::Static`) | 11,200 | 0.9% | 7,600 | 1.1% | 7,400 | 1.0% | 9 |
| `RemoteIp` (for the "Started … for IP" line) | 36,600 | 2.9% | 21,300 | 3.0% | 23,700 | 3.1% | 17 |
| Executor and reloader hooks | 121,900 | 9.7% | 57,900 | 8.0% | 59,700 | 7.7% | 9 |
| Routing | 44,200 | 3.5% | 23,500 | 3.3% | 30,000 | 3.9% | 13 |
| Params (parsing, filtering for the payload) | 105,100 | 8.3% | 61,100 | 8.5% | 58,800 | 7.6% | 8 |
| Controller callbacks | 2,800 | 0.2% | 1,300 | 0.2% | 2,200 | 0.3% | 0 |
| Controller dispatch and the action | 36,600 | 2.9% | 20,200 | 2.8% | 26,800 | 3.5% | 9 |
| Rendering and formats | 144,700 | 11.5% | 85,700 | 11.9% | 95,500 | 12.3% | 23 |
| Instrumentation (Notifications) | 119,900 | 9.5% | 48,800 | 6.8% | 62,300 | 8.0% | 19 |
| Structured events (`EventReporter` gates and emits) | 108,700 | 8.6% | 77,300 | 10.7% | 78,700 | 10.2% | 28 |
| Logging: `Rails::Rack::Logger`, `SilenceRequest` | 28,600 | 2.3% | 22,500 | 3.1% | 23,900 | 3.1% | 0 |
| Logging: log-subscriber messages and level gates | 90,500 | 7.2% | 56,400 | 7.8% | 54,400 | 7.0% | 12 |
| Logging: `TaggedLogging` | 18,800 | 1.5% | 14,100 | 2.0% | 13,800 | 1.8% | 6 |
| Logging: `BroadcastLogger` | 25,800 | 2.0% | 16,900 | 2.3% | 17,500 | 2.3% | 3 |
| Logging: `Logger#add` and level checks | 33,600 | 2.7% | 24,400 | 3.4% | 28,500 | 3.7% | 8 |
| Logging: formatting | 9,900 | 0.8% | 8,600 | 1.2% | 7,000 | 0.9% | 4 |
| Logging: IO write (`LogDevice`) | 27,800 | 2.2% | 13,800 | 1.9% | 15,700 | 2.0% | 0 |
| Harness (env dup, body loop) | 4,500 | 0.4% | 3,700 | 0.5% | 4,400 | 0.6% | 2 |
| Core methods outside these files | – | – | – | – | – | – | 16 |
| **Total** | **1,262,000** | | **722,000** | | **774,400** | | **267** |

* **`GET /ok`** has the same shape (1.18M / 0.69M / 0.72M, 256 objects). Its single-segment path costs 45k
  instructions in static-file probes, six `stat(2)` calls for `ok`, `ok.br`, `ok.gz`, `ok.html`, `ok.html.br` and
  `ok.html.gz`; `/items/42` stops after one probe.
* **`GET /up`** (1.11M / 0.63M / 0.62M, 239 objects) spends 23% in rendering: `rails/health#show` renders an HTML
  string through Action View. Its YJIT cells were not JIT-flat on either Ruby (A/A 6.1% and 3.3%), so they make no
  claim.
* **Under a JIT** Notifications and the executor drop by more than half (−59% and −53% under YJIT); structured events
  and logging only by about a third (−29%, −33%), so their share grows from 27% of the interpreted request to
  31–32% under YJIT and ZJIT. ZJIT executes 4–7% more instructions than YJIT on `/ok` and `/items/42` (1.5% fewer
  on `/up`), mostly in routing, dispatch and Notifications.
* **What a JIT doesn't remove:** a JSON action at `:fatal` still executes 0.52M (YJIT) and 0.56M (ZJIT)
  instructions and allocates 186 objects.

## Logging as generated against `:fatal`

### The floor app

Callgrind instructions per request; A/A is each label's two processes
([table-master.md](../../bench/upstream/request_floor/table-master.md); 4.0.10 in
[table-4.0.10.md](../../bench/upstream/request_floor/table-4.0.10.md)).

| Workload | Mode | Generated | `:fatal` | Δ | A/A gen / fatal | Δ objects |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| GET /ok | interpreter | 1,183,357 | 885,788 | **−25.1%** | 0.02% / 0.02% | −73.0 |
| GET /ok | YJIT | 688,400 | 499,941 | **−27.4%** | 0.01% / 0.15% | −74.0 |
| GET /ok | ZJIT | 716,471 | 522,198 | **−27.1%** | 0.14% / 0.30% | −73.0 |
| GET /items/42 | interpreter | 1,261,958 | 934,036 | **−26.0%** | 0.03% / 0.48% | −81.2 |
| GET /items/42 | YJIT | 722,021 | 518,188 | **−28.2%** | 0.05% / 0.97% | −81.9 |
| GET /items/42 | ZJIT | 774,418 | 563,000 | **−27.3%** | 0.07% / 1.58% | −81.0 |
| GET /up (silenced) | interpreter | 1,106,449 | 1,103,456 | −0.3% | 0.18% / 0.08% | 0 |
| GET /up (silenced) | ZJIT | 624,978 | 625,110 | +0.0% | 0.15% / 0.28% | 0 |

On 4.0.10: −25.2% / −27.4% (`/ok`, interpreter / YJIT) and −26.6% / −28.9% (`/items/42`), A/A ≤ 0.22%. One
`:fatal` window each in YJIT and ZJIT `/items/42` compiled (marked in the table), which is why that column's A/A is
the widest; the generated windows were all flat.

**Where the 328k instructions of `GET /items/42` go** (interpreter, generated − `:fatal` by part):

| Part | Δ Ir | Share of the logging cost |
| --- | ---: | ---: |
| Structured events: `ActionController::StructuredEventSubscriber` building payloads, `EventReporter#notify` (filters, `resolve_payload`, `caller_locations` for `source_location`) | 80,800 | 25% |
| Log-subscriber messages and their level gates (`EventReporter::LogSubscriber#emit`, `ActionController::LogSubscriber#request_started`/`#request_completed`, `log_process_action`) | 65,500 | 20% |
| `request.remote_ip` for "Started … for 127.0.0.1" (`IPAddr` parsing and trusted-proxy checks) | 34,800 | 11% |
| IO write (`LogDevice#write`: monitor, `handle_write_errors`, `IO#write`) | 27,800 | 8% |
| `Logger#add`, `info?` and the thread-safe level reads | 23,900 | 7% |
| `Rails::Rack::Logger` (the "Started" line: `sprintf`, `Time#to_s`, `filtered_path`) | 14,900 | 5% |
| `BroadcastLogger` | 9,800 | 3% |
| Formatting (`SimpleFormatter`, `format_message`) | 9,900 | 3% |
| `TaggedLogging` (the request-id tag on each line) | 8,800 | 3% |
| Elsewhere (Notifications payload, dispatch, middleware, executor) | 51,700 | 16% |

Four lines per request ("Started", "Processing", "Parameters", "Completed") cost about 80k instructions and 20
objects each. The write itself, the part Snails' "logging on" adds in the kernel, is 8% of the instruction cost;
`write(2)` time to `/dev/null` is not in Callgrind's count and is in the wall time below.

The **logging floor at `:fatal`** is 102k instructions on `GET /items/42` (11%: tags pushed and popped, the
`BroadcastLogger` dispatch, `Rails::Rack::Logger`'s handle, two `emitting?` gates and the subscribers' level
checks, `flush_all!`). Apps pay it even
with logging off.

### Census workloads

Instructions per request, Ruby 4.0.10, interpreter
([table](../../bench/upstream/request_floor/table-census-logging.md); raw:
[census-logging-runs.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/request_floor/census-logging-runs.tar.xz)):

| App | Workloads | Δ mean | Range | Δ objects |
| --- | ---: | ---: | --- | ---: |
| Blog | 10 | −6.5% | −1.9% (POST article invalid) … −10.9% (GET article.json) | 55–253 per request |
| react-starter-kit | 8 | −3.9% | +0.1% (mailer) … −5.5% (PATCH profile) | 66–100 |
| Redprints CFP | 8 | −3.2% | +0.0% (mailer) … −5.2% (GET proposals JSON) | 42–117 |
| **All** | **26** | **−4.7%** (median −4.1%) | 24 beyond their A/A, no GC in any window | **72 of 1,949** |

* **Job logging counts too:** Blog's `Turbo::Streams::ActionBroadcastJob` is 8.0% cheaper at `:fatal`. That job
  allocates 239 objects more at `:fatal` than as generated, which is the opposite direction and is not explained
  here. The mailers don't log at `:info` and show no difference.
* **Largest parts** (method self cost, mean share of the generated request): log-subscriber messages 1.04%,
  structured events 1.04%, core methods they call (`String#%`, `Time#to_s`, `Hash#transform_keys`) 0.82%,
  `Logger#add` and level reads 0.28%, IO write 0.28%, `Rails::Rack::Logger` 0.18%, formatting 0.13%,
  `TaggedLogging` 0.13%, `RemoteIp` 0.12%, `BroadcastLogger` 0.11%.

### What this means for the census rankings

* **Underweighted to zero:** everything that runs only when a line is logged, which is about 4.7% of a census
  request and 25–28% of a minimal one. With logging on, the structured-event emit path
  (`EventReporter#notify`, inclusive) would rank among the largest Rails items in the census: mean 3.78%, reach
  24/26, max 9.5%. The `notifications fan-out` cluster is 2.07% and I18n is 2.43% in census 14.
* **Overweighted slightly:** every other line's share. Shares are measured against a request without logging, so
  for an app logging at `:info` they are too large by the generated/`:fatal` ratio: 1.049 on average, 1.123 at
  most. Within one workload that factor is the same for every line, so **the order of non-logging candidates is
  unchanged**. Absolute shares quoted from census rounds (bodies, records) are upper bounds by that factor for
  apps that log at `:info`.
* **Kept:** the logging floor that runs at `:fatal` (tags, gates, `Rails::Rack::Logger`, `flush_all!`) is in every
  census round, as RF2 and RF3 show.
* Apps that log through lograge, a JSON logger or a level above `:info` pay different amounts. These three apps all
  use the generated logger.

### Wall time

`script/upstream-bench --wall 12` (fresh base/candidate/base processes per round, GC off per window, pinned core,
10th-percentile window per process, intervals over rounds), base = generated, candidate = `:fatal`. These are
whole requests through `Rails.application.call`, with no server and no socket.

Thread CPU time per request; change is `:fatal` against generated with 95% bootstrap intervals over rounds
([wall-interp](../../bench/upstream/request_floor/wall-interp/table.md),
[wall-yjit](../../bench/upstream/request_floor/wall-yjit/table.md),
[wall-zjit](../../bench/upstream/request_floor/wall-zjit/table.md)). The three cohorts ran at the same time on
cores 2, 4 and 6.

| Workload | Interpreter (4.0.10) | YJIT (4.0.10) | ZJIT (master `0d399335b7`) |
| --- | --- | --- | --- |
| GET /ok | 443 → 312 µs, **−29.6%** [−30.4, −27.8], A/A −1.0% [−3.4, +1.1] | 202 → 134 µs, −33.8%, not JIT-flat, no claim | 204 → 135 µs, **−33.0%** [−33.5, −31.9], A/A −0.5% [−4.1, +0.0] |
| GET /items/42 | 470 → 329 µs, **−29.7%** [−31.4, −27.9], A/A −1.6% [−2.7, +1.1] | 215 → 140 µs, −35.0%, not JIT-flat, no claim | 231 → 156 µs, **−32.1%** [−33.2, −30.8], A/A −0.8% [−4.6, +0.2] |
| GET /up (silenced) | 408 → 406 µs, inside the A/A | 170 → 171 µs, not JIT-flat, no claim | 166 → 169 µs, +1.3% [+0.1, +3.3], A/A −1.8% [−3.9, +1.5] |

* **Time falls more than instructions:** −30% in the interpreter and −32% to −33% under ZJIT, against −25% to
  −28% in Callgrind. Callgrind doesn't count the kernel side of the four `write(2)` calls or the clock reads.
  Snails reports −30% throughput for Rails cluster mode with logging on, with no A/A and round spreads up to 31%.
  That is the same size.
* **YJIT 4.0.10 compiled one block** (`compiled_block_count` +1) in some timed windows of most processes, so the
  tool makes no claim; its point estimates are in line with ZJIT.
* **`/up` under ZJIT, +1.3%** (`:fatal` slower), has an interval just above 0 and a passing A/A. Nothing logs on
  that path, so this reads as a layout difference between the two app copies, not a logging cost. No claim is
  built on it.

## Candidates

Price is the method's inclusive share of each workload (largest matching frame per workload,
[`price.rb`](../../bench/upstream/request_floor/price.rb)). The floor columns are the share of the floor app's
request in interpreter / YJIT / ZJIT (master `0d399335b7`). **lfat** prices the 26 census workloads above at
`:fatal`, **lgen** prices them as generated, and **c14** prices census 14's 71 workloads (main `439aad5ac9`,
4.0.10). Its compact labels drop methods under 5,000 Ir per request, so small items read low there. The share is
what the method costs now, an upper bound on what a fix saves. Nothing was built.

**Ownership** is the same check `script/ownership` runs for queue items, by hand, since these are leads: every
open rails/rails PR changing the files involved (1,244 open PRs fetched 2026-11-30 19:59 UTC) and issue searches,
read for overlap.

| # | Lead | Floor (int / YJIT / ZJIT) | lfat: mean, reach, max | lgen / c14 mean | Ownership |
| --- | --- | --- | --- | --- | --- |
| RF1 | `LookupContext#formats=` with `Accept: */*` replaces `*/*` by all 36 registered formats, then `Template.validate_formats` checks each against `Mime::Mimes#valid_symbols?` on every request | 3.5% / 4.5% / 4.5% of `GET /ok` at `:fatal` | 0.05%, 3/26, 0.15% (census sends `text/html`) | 0.04% / 0.00% | **Free.** Validation added by rails/rails#35661 (2019); no open PR or issue on it; the 9 open PRs touching `lookup_context.rb`, `template.rb` or `mime_type.rb` change other code (#45958 is a 2023 WIP draft of a lookup cache). |
| RF2 | `EventReporter#emitting?` walks every subscriber's filter proc and level gate twice per action (`start_processing`, `process_action`), and `notify` walks them again when a line is logged | 6.6% / 7.1% / 7.1% at `:fatal` | 0.74%, 23/26, 2.00% | 0.54% / 0.47% (60/71, max 2.20%) | **Owned:** linyiru's rails/rails#58957 (open, updated 2026-11-28) changes this gate; our PM3 (#59674, `consumes?` reads the logger once) was closed 2026-11-05 as too small. |
| RF7 | `EventReporter::LogSubscriber#log_level_satisfied?` reaches the logger through `ActionController::LogSubscriber.default_logger` → `AbstractController::Logger` → config, twice per logged event | 5.2% / 5.1% / 4.8% of `GET /ok` as generated | 0.34%, 24/26, 0.83% | 0.87% (max 2.05%) / 0.20% | **Ours, parked:** PM3 (`held`), not to be reopened as is. With logging on it is four times its `:fatal` share. |
| RF5 | `Rails::Rack::Logger#started_request_message`: `request.remote_ip` (IPAddr parsing, trusted-proxy checks), `Time.now.to_s`, `sprintf` | 5.1% / 5.8% / 5.8% of `GET /ok` as generated | 0 (not logged) | 0.75%, 23/26, max 2.02% | **Owned:** mokevnin's rails/rails#58889 (log the line from a subscriber) and skipkayhil's #49245 move this line; `remote_ip` was reworked on 2026-10-30 (`52a9781c4d`, parse each address once). |
| RF4b | `ParameterFilter#call` on `{controller, action, id}`: the generated `filter_parameters` compile to one case-insensitive alternation, and `Regexp#match?` costs ~6,500 instructions per short key | 3.4% / 4.8% / 4.5% at `:fatal` | 0.61%, 23/26, 1.67% | 0.58% / 0.34% (21/71, max 4.09%) | Rails side touched by rwalters44's #58958 (arrays), #59395, p8's #45545. **A Ruby lead** (Onigmo `/i` literal alternation), unmeasured on ruby-bench. |
| RF3 | `Rails::Rack::Logger` reaches `push_tags`, `pop_tags` and `flush` through `BroadcastLogger#method_missing` and `respond_to_missing?` per request | 2.5% / 3.1% / 3.1% at `:fatal` | 0.30%, 23/26, 0.81% | 0.27% / 0.16% (40/71, max 0.86%) | **Owned:** QuirkQ's rails/rails#56650 and Halvanhelv's #58897 fix these methods' behaviour with several tagging loggers. |
| RF4 | `Request#POST` builds an empty Hash through Rack's `form_pairs` and `ParamBuilder` on bodyless GETs, because the `process_action` payload asks for `filtered_parameters` | 2.5% / 2.4% / 2.2% at `:fatal` | GETs only: 0.62%, 15/15, 3.49% | – | No open PR. **Unconfirmed:** the floor env has no `rack.input` (Puma sets one), and Blog's 3.49% includes a 68k `request_parameters=` frame that doesn't add up. Needs a Puma-shaped env first. |
| RF6 | `EventReporter#resolve_payload` copies each payload with `transform_keys(&:to_sym)` although structured subscribers pass Symbol keys | 1.7% / 2.6% / 2.6% of `GET /ok` as generated | 0 | 0.30%, 24/26, max 0.66% | Adjacent: sampokuokkanen's rails/rails#59717 (skip `source_location`) changes `notify` around it; it would conflict. Exactness: `**kwargs` may carry String keys. |
| RF8 | `ActionDispatch::Static` probes up to six paths with `stat(2)` for single-segment dynamic routes | 6.8% / 9.0% / 8.7% of `GET /ok` at `:fatal`, plus syscalls | 0.40%, 15/26, 1.19% | 0.38% / 0 | No open PR on the probes; sebastiansala (b63dddb7e3) and sampokuokkanen (#59504) reworked them this month. No exact fix without caching the directory, which changes behaviour when files appear. **Recorded, not a candidate.** |

**Ranked by what is free and what it moves:**

1. **RF1** is the only free Rails lead. It is 3.5–4.5% of a minimal request in every mode for clients that send
   `Accept: */*`: curl, k6, wrk, health checks and most HTTP libraries. Browsers pay it too in apps on
   `load_defaults 8.2`, where `strict_accept_header` keeps the `*/*;q=0.8` their `Accept` ends with; the census's
   `text/html` doesn't. The fix would validate the request's own formats before adding the defaults, which are
   `Mime.symbols` and valid by construction. The one behaviour difference: an app that sets
   `ActionView::Base.default_formats` to an unregistered symbol would no longer get `ArgumentError` on `*/*`
   requests. Next step: a branch and `script/upstream-bench` with A/A in all three modes, then the queue.
2. **RF2 and RF7** are the largest gate costs (6–7% of a minimal request at `:fatal`, 5% more when logging). Both
   wait: RF2 for #58957 and RF7 because PM3 was closed. PM3's "too small" judgement was made at `:fatal`; with
   logging at `:info` RF7 is still a census mean of 0.87%, and the area sits next to #58957. **Thomas decided
   2026-11-30: PM3 stays closed.**
3. **RF4b** goes to the Ruby leads (Onigmo), not Rails.
4. **RF3, RF5, RF6** stay with their open PRs; RF8 is recorded.
5. **RF4 and RF4b dropped** (2026-12-01): upper bounds under Puma and in the census with logging on stay inside
   the ZJIT and census A/A, and neither has an exact fix in the shared helper
   ([rf4_params](../../bench/upstream/rf4_params/README.md#decision-2026-12-01-both-leads-dropped-no-queue-item)).
   RF4b stays a Ruby lead (Onigmo literal alternation), recorded only.
6. **RF2 dropped** (2026-12-01): one walk per logged event works (−4.2% instructions on a logged `GET /ok`,
   interpreter) but needs the payload built inside `notify`, so every unconsumed event costs 3 objects more:
   fragment cache events at the default config and requests at `:warn` and above
   ([rf2](../../bench/upstream/rf2/README.md), queue item [RF2](../../bench/upstream/pr-queue/items/RF2.md)).

Not leads: the middleware stack, executor hooks and Notifications are each 8–23% of the floor, but spread over many
small methods with no single avoidable step found in this pass. Census 14's clusters (`env_config merge`,
`IsolatedExecutionState reads`, `notifications fan-out`) already track them, and the lead sweep of 2026-11-27 lists
them as owned elsewhere.

## Files

[`bench/upstream/request_floor/`](../../bench/upstream/request_floor/):
[`setup.sh`](../../bench/upstream/request_floor/setup.sh) and `overlay/` (the app),
[`floor_profile.rb`](../../bench/upstream/request_floor/floor_profile.rb),
[`floor_run.sh`](../../bench/upstream/request_floor/floor_run.sh),
[`floor_table.rb`](../../bench/upstream/request_floor/floor_table.rb) (tables
[master](../../bench/upstream/request_floor/table-master.md), [4.0.10](../../bench/upstream/request_floor/table-4.0.10.md)),
raw [floor-runs.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/request_floor/floor-runs.tar.xz) (every process's JSON with stacks and
allocation sites, Valgrind version);
[`census_logging.sh`](../../bench/upstream/request_floor/census_logging.sh),
[`census_logging_table.rb`](../../bench/upstream/request_floor/census_logging_table.rb)
([table](../../bench/upstream/request_floor/table-census-logging.md)), raw
[census-logging-runs.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/request_floor/census-logging-runs.tar.xz);
[`price.rb`](../../bench/upstream/request_floor/price.rb) with
[c14](../../bench/upstream/request_floor/price-census14.md),
[lfat](../../bench/upstream/request_floor/price-census-logging-fatal.md) and
[lgen](../../bench/upstream/request_floor/price-census-logging-generated.md);
[`logging_wall.rb`](../../bench/upstream/request_floor/logging_wall.rb) and the `wall-*` runs. The census harness
gained `CENSUS_LOGGING=generated` (`bench/upstream/census/harness.rb`, `script/census`); the default is unchanged.

## Limits

* Callgrind instructions and allocation counts are not time. The wall cohort is the only timing, with GC off per
  window, so the GC share of 73–81 objects per request isn't in it. At the 53–68 ns per object recorded for
  railsbench and lobsters heaps, that would be roughly 4–5 µs per request, illustrative only.
* No Puma, no socket, no Thruster: Snails' setup adds a server, a pipe to Docker's log driver and 32 concurrent
  clients. Its RPS ratio and these numbers measure different things and agree only in size.
* The split goes by rules on method names. Work in Ruby core methods counts under the Rails part that called them;
  the rules are in `floor_table.rb`.
* Three census apps, interpreter only, all with the generated logger.
