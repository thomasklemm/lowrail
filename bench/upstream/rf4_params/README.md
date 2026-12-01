# RF4 / RF4b upper bounds (2026-11-30)

Do the two request-path leads justify a PR? RF4b is ParameterFilter's case-insensitive regexp per logged key with
the generated `filter_parameters`. RF4 is `Request#POST` running Rack form parsing on a GET with no body. Both are
measured as upper bounds against Rails main `757c5f2e5f`, with logging as generated. The patches are for measurement
only, not candidates: `upper-bound-pfmemo.patch` memoizes the per-key regexp result in a plain Hash, and
`upper-bound-nopost.patch` makes `Request#POST` return an empty HWIA when there is no media type and the content
length is 0. CPU: Intel(R) Xeon(R) Processor @ 2.60GHz (Ice Lake, `lscpu.txt`), a1.xxlarge orb, 16 vCPUs.
Rubies: 4.0.10 (a704b7cd95) and master 0d399335b7 (`bench/upstream/zjit_gap_bet/setup.sh ruby`).

## Files

* `setup.sh`: the Rails trees, the floorapp with one Gemfile per tree, and `~/w/rf4/rails-census.git` for
  `script/census` (see Changes).
* `puma_run.sh` → `puma-{interp,zjit,yjit}/`: `puma_cohort.rb` with `puma_server.rb`, 20 rounds × 4 fresh processes
  (base, pfmemo, nopost, base#2), 30 windows of 400 requests, `/items/42` and `/items/42?page=2&per_page=20`. Each
  cohort ran on its own pair of physical cores (server/client 2/4, 6/8, 10/12), all three at the same time.
  `puma_table.rb DIR` re-tabulates using JIT-flat windows only (`table-flat-windows.md`).
* `ir_run.sh` → `ir-{pfmemo,nopost}-{4.0.10,master}/`: `script/upstream-bench --gems "" --warmup 300 -n 200` (Ir and objects)
  on `request_bench.rb`. Raw output is in `ir-runs.tar.xz`, and `table.md` and `results.json` stay unpacked.
  `WALL=1 ir_run.sh` → `wall-{pfmemo,nopost}-{4.0.10,master}/`: `--wall 30` with interpreter on 4.0.10 and
  ZJIT on master, four cohorts at the same time.
* `census_ir.sh` → `census-compare.txt`, `census-means.txt`, `census-table.md` (`census_table.rb`). The labels are
  rf4base/rf4base2 (A/A), rf4memo, rf4nopost and rf4tail (base again at the end), with `CENSUS_LOGGING=generated`
  and the interpreter on 4.0.10. Raw data is in `census-runs.tar.xz`, `cpu-census-rf4b/` (the result) and
  `cpu-census-rf4/` (the first run, superseded).
* `filter_reach.rb` → `filter-reach/APP.json`: per census workload, the keys that reach
  `ParameterFilter#value_for_key`, the filter calls, and the first `Request#POST` per request with and without a
  body.

## Puma request cohorts (main evidence)

Change = median of the per-round ratios candidate/base and candidate/base#2. A/A = median of base#2/base. The
intervals are 95% percentile bootstrap over rounds.

| Mode | Metric | Variant | Base | Change [95%] | A/A [95%] | JIT-flat |
| --- | --- | --- | ---: | --- | --- | --- |
| interp 4.0.10 | wall | pfmemo | 699.1 µs | −1.25% [−2.80, −0.09] | +0.17% [−1.70, +1.49] | n/a |
| interp 4.0.10 | wall | nopost | 699.1 µs | −0.89% [−2.41, −0.14] | +0.17% [−1.70, +1.50] | n/a |
| interp 4.0.10 | cpu | pfmemo | 697.1 µs | −1.12% [−2.58, −0.16] | +0.09% [−1.62, +1.59] | n/a |
| interp 4.0.10 | cpu | nopost | 697.1 µs | −1.15% [−2.23, +0.12] | +0.09% [−1.74, +1.59] | n/a |
| ZJIT master | wall | pfmemo | 415.5 µs | −0.20% [−2.08, +0.77] | +0.67% [−0.76, +1.09] | yes |
| ZJIT master | wall | nopost | 415.5 µs | +0.96% [−1.30, +1.86] | +0.67% [−0.76, +1.09] | yes |
| ZJIT master | cpu | pfmemo | 412.3 µs | −0.85% [−2.01, +0.38] | −0.04% [−1.24, +0.86] | yes |
| ZJIT master | cpu | nopost | 412.3 µs | +0.35% [−0.80, +1.76] | −0.04% [−1.13, +0.86] | yes |
| YJIT 4.0.10 | wall | pfmemo | 385.3 µs | −1.32% [−3.73, +1.13] | +0.91% [−1.12, +2.57] | no |
| YJIT 4.0.10 | wall | nopost | 385.3 µs | −0.09% [−2.34, +2.35] | +0.91% [−1.12, +2.57] | no |
| YJIT 4.0.10 | cpu | pfmemo | 380.2 µs | −1.35% [−4.39, +0.78] | +1.67% [−1.04, +2.02] | no |
| YJIT 4.0.10 | cpu | nopost | 380.2 µs | −0.51% [−2.70, +1.65] | +1.67% [−1.07, +2.02] | no |

Every cell has zero GC runs inside its windows, and all 80 processes in each cohort returned identical bodies. On
the interpreter, both upper bounds have intervals that exclude 0 but overlap the A/A interval. Their point
estimates are about −1% (≈6–9 µs of 700 µs); pfmemo's matches its in-process `--wall` result, which is about 7 µs
on these two paths. Under ZJIT and YJIT neither upper bound comes out of the A/A. YJIT did not stay JIT-flat: 180 of 2400 windows
compiled a few blocks late, even after 20000 warm-up requests. Its results for JIT-flat windows only, in
`puma-yjit/table-flat-windows.md`, are the same within 0.3 pp (comparison only).

## Whole-request Ir and objects (script/upstream-bench, base twice as the A/A)

| Ruby/mode | Request | Objects base→pfmemo | Ir change pfmemo (A/A) | Objects base→nopost | Ir change nopost (A/A) |
| --- | --- | --- | --- | --- | --- |
| 4.0.10 interp | GET /items/42 | 266→266 | −1.2%, −15.2k (0.00%) | 266→263 | −1.6%, −19.8k (0.11%) |
| 4.0.10 interp | GET /items/42?page=2&per_page=20 | 345→345 | −3.9%, −56.0k (0.06%) | 345→342 | −0.7% inside A/A (1.49%) |
| 4.0.10 interp | GET /ok | 254→254 | −2.9%, −34.7k (0.04%) | 254→251 | −1.7%, −20.1k (0.03%) |
| 4.0.10 YJIT | GET /items/42 | 270→270 | −2.3%, −16.5k (0.06%) | 270→267 | −1.4%, −10.3k (0.07%) |
| 4.0.10 YJIT | GET /items/42?page=2&per_page=20 | 349→349 | −6.7%, −57.8k (0.01%) | 349→346 | −1.2%, −10.5k (0.05%) |
| 4.0.10 YJIT | GET /ok | 258→258 | −2.4%, −16.5k (0.03%) | 258→255 | −1.6%, −11.1k (0.09%) |
| master ZJIT | GET /items/42 | 263→263 | −1.9%, −13.8k (0.03%) | 263→260 | −1.1%, −8.0k (0.06%) |
| master ZJIT | GET /items/42?page=2&per_page=20 | 342→342 | −7.5%, −66.5k (0.04%) | 342→339 | −1.5%, −13.2k (0.01%) |
| master ZJIT | GET /ok | 252→252 | −2.1%, −14.9k (0.04%) | 252→249 | −1.1%, −7.3k (0.11%) |

Every JIT cell is JIT-flat in all 6 windows. pfmemo saves no objects, because `match?` allocates nothing; its Ir
grows with the number of logged keys (2 keys on `/items/42`, 4 with the query). nopost saves 3 objects and 7–20k
Ir per request. Its interpreter query row has a noisy A/A: base 1,449,085 against 1,427,662.

## Wall time per request in process (script/upstream-bench --wall 30, GC off)

All four cohorts ran at the same time on cores 2, 6, 10 and 12 (`wall-*`). The pfmemo pair started first, and the
nopost pair joined at pfmemo's round 12.

| Ruby/mode | Request | Base | pfmemo [95%] | A/A [95%] | Base | nopost [95%] | A/A [95%] |
| --- | --- | ---: | --- | --- | ---: | --- | --- |
| 4.0.10 interp | GET /items/42 | 465.4 µs | −1.0% [−1.6, −0.2] | +0.4% [−1.1, +1.0] | 466.0 µs | −2.9% [−3.6, −2.3] | +0.4% [−0.3, +1.2] |
| 4.0.10 interp | GET /items/42?page=2&per_page=20 | 514.5 µs | −1.8% [−2.3, −1.0] | +0.6% [−0.7, +1.5] | 515.0 µs | −2.4% [−2.9, −1.7] | +0.3% [−0.6, +1.0] |
| 4.0.10 interp | GET /ok | 442.8 µs | −1.2% [−1.8, −0.2] | +0.2% [−1.3, +1.3] | 439.5 µs | −2.8% [−3.3, −1.8] | +0.5% [−0.7, +1.0] |
| master ZJIT | GET /items/42 | 212.5 µs | −0.7% [−1.1, +0.1], no claim | +0.6% [−1.0, +1.4] | 215.2 µs | −1.7% [−2.7, −0.7], not JIT-flat | −0.6% [−1.6, +1.0] |
| master ZJIT | GET /items/42?page=2&per_page=20 | 238.8 µs | −1.9% [−3.0, −1.6] | −0.0% [−1.1, +1.2] | 241.4 µs | −2.3% [−2.8, −1.1], not JIT-flat | +0.1% [−1.8, +0.7] |
| master ZJIT | GET /ok | 197.0 µs | −0.6% [−1.2, −0.0] | −0.3% [−1.2, +0.8] | 199.1 µs | −2.4% [−3.4, −1.3] | −0.6% [−1.5, +0.6] |

pfmemo ZJIT is JIT-flat in all 90 processes. nopost ZJIT has one process each that compiled in a window: r21
base2 on `/items/42` and r16 candidate on the query request. Those two cells claim nothing; `/ok` is JIT-flat.

nopost's in-process wall effect (−11 to −13 µs on the interpreter) is larger than its Ir delta (−20k Ir, about
−1.6%) predicts. It is not explained here: Callgrind counts only user-mode instructions, so a cost outside them,
such as a syscall or cache effects in Rack's multipart/form path, is a hypothesis we did not check. Under Puma the
same upper bound measured −0.9% (about −6 µs of 700 µs), with Puma's own per-request work in the base.

## Census Ir with logging as generated (interpreter, 4.0.10, `cpu-census-rf4b`)

`script/cpu-census compare --base rf4base --aa rf4base2` over all workloads (Ir per op), with the mean and range
per app from `census-means.txt`. "Requests" = html/json/form workloads only (no jobs or mailers).

| Label | App | Mean | Range | Requests mean | Objects/op mean |
| --- | --- | ---: | --- | ---: | ---: |
| A/A rf4base2 | blog | −0.00% | [−0.14, +0.10] | −0.01% | −1.0 |
| A/A rf4base2 | redprints-cfp | +0.10% | [−0.17, +0.31] | +0.12% | +2.1 |
| A/A rf4base2 | react-starter-kit | −0.12% | [−0.81, +0.16] | −0.14% | −4.4 |
| base again rf4tail | blog | +0.08% | [−0.15, +0.37] | +0.08% | −8.1 |
| base again rf4tail | redprints-cfp | +0.34% | [−0.23, +2.15] | +0.08% | +0.7 |
| base again rf4tail | react-starter-kit | −0.09% | [−0.77, +0.24] | −0.11% | −2.3 |
| rf4memo | blog | −0.26% | [−0.59, +0.03] | −0.30% | −64.3 (job row noise) |
| rf4memo | redprints-cfp | +0.07% | [−0.72, +2.15] | −0.22% | −0.3 |
| rf4memo | react-starter-kit | −0.28% | [−0.92, −0.01] | −0.31% | −3.5 |
| rf4nopost | blog | +0.03% | [−0.30, +0.22] | +0.04% | +16.2 (job row noise) |
| rf4nopost | redprints-cfp | +0.16% | [−1.40, +2.23] | −0.13% | −1.7 |
| rf4nopost | react-starter-kit | +0.01% | [−0.25, +0.42] | +0.01% | −2.0 |

The compare medians over all 26 workloads: A/A +0.02% (|d| p90 0.31%), rf4tail +0.06%, rf4memo −0.25% (|d| p90
0.72%), rf4nopost +0.02% (|d| p90 0.46%). The +2.15% redprints mailer row appears in rf4tail too, so it is drift.
rf4memo is just outside the A/A on blog and react-starter-kit (−0.3% of requests of 3–16M Ir). rf4nopost does not
leave it.

### Reach (`filter-reach/`, base, one run per workload after two warm-ups)

All three apps have the generated initializer unchanged:

```ruby
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc
]
```

That compiles to one case-insensitive alternation regexp, with no exact keys, so every key reaches the regexp.
Each request calls the filter once. Jobs and mailers call it 0 times.

| App | Keys per request (GET / form) | Bodyless `Request#POST` |
| --- | --- | --- |
| blog | 2–4 / 6–7 | html GETs (3 of 9 requests); the JSON GETs and forms carry a content type |
| redprints-cfp | 2–3 / 5–12 | html GETs (4 of 7) |
| react-starter-kit | 2 / 3 | html GETs (4 of 7) |

## Changes to the harness, and what did not run as written

* `puma_server.rb`: `max_keep_alive: Float::INFINITY`. Puma 8.1.3 closes a keep-alive connection after 999
  requests (EOFError in the client).
* `puma_cohort.rb`: 100 `/__begin` + `/__end` pairs after the warm-up. Before this change, the control lambdas
  reached ZJIT's call threshold in timed windows 2 and 17 of every process, which failed JIT-flat. The interpreter
  cohort started earlier and ran without these pairs, which does not matter with no JIT. `puma_run.sh` warms the
  JITs with 20000 requests.
* `census_ir.sh`/`setup.sh`: Bundler clones a local git source in full, but `~/w/rf4/rails` is a blob-less clone
  that cannot serve it (`unable to read 6977323…`). `setup.sh` now builds `~/w/rf4/rails-census.git`, a depth-1
  base plus the two commits, and the candidates are pinned to it. Added the rf4tail label.
* The first census run (`cpu-census-rf4`) ran its candidates about 8 minutes after the base, with the four
  Callgrind jobs running alongside. rf4nopost's react-starter-kit failed there with
  `GET /dashboard: HTTP 302` (it passes `harness list` on that tree). Its deltas (rf4memo median +0.41%,
  rf4nopost +0.79%) did not reproduce in the clean run, so it is archived and not used.
* The interpreter Puma cohort's first ~10 rounds overlapped the aborted JIT smoke runs on other cores.
* YJIT is not JIT-flat (see above); it is comparison only.

## Decision (2026-12-01): both leads dropped, no queue item

Both upper bounds are the most a Rails change could save; a real fix would save less. Neither moves a request under
ZJIT outside its A/A, and neither has an exact fix in the shared helper, so neither becomes a queue item.

* **RF4b, `ParameterFilter` with the generated `/i` list: dropped as a Rails candidate, kept as a Ruby lead.**
  The per-key memo saves 1–8% Ir per request in every mode, but request time moves only in the interpreter
  (Puma −1.25% [−2.80, −0.09], overlapping its A/A [−1.70, +1.50]); under ZJIT −0.20% [−2.08, +0.77] is inside the
  A/A, and the census with logging on gives −0.25% median. The memo is also not something Rails should ship as
  is: parameter keys come from the client, so an unbounded per-key Hash grows without limit, and a bounded cache
  would be an L2 change for an effect only measurable in the interpreter. No cheaper exact matcher exists in
  Rails: Onigmo's `/i` folds Unicode case (`/ssn/i` matches `"ßN"`, `/passw/i` matches `"PAſSW"`), so lowercasing
  the key or factoring the alternation changes results. The cost is Onigmo's: one `match?` of `controller`
  against the 12 literals runs 10,287 instructions, 7,581 without `/i`, 5,534 without the six literals that
  contain `s` or `k`, and 1,149 for one literal (`regexp-ir.tsv`). Onigmo skips start positions no branch can
  begin at, then tries the branches one by one at each remaining position. **Ruby lead (Onigmo, literal
  alternation search), recorded only; no ruby/ruby PR or ticket without Thomas.** Related, fixed upstream: Ruby
  Bug #21824 (the 4.0 `/s/i` and `/k/i` prefix regression).
* **RF4, `Request#POST` on bodyless GETs: dropped.** The upper bound saves 3 objects and 1–2% Ir per request,
  but the census with logging on is inside its A/A (median +0.02%) and ZJIT Puma is inside its A/A (+0.96%
  [−1.30, +1.86]); interpreter Puma −0.89% [−2.41, −0.14] overlaps its A/A. The bodyless case is also not cheap to
  recognise exactly: `post_probe.rb` shows the shortcut (no media type, zero length) returns `{}` where base
  returns `{"a" => "1"}` for a POST with a body and neither `Content-Type` nor `Content-Length`, which Rack's
  `form_data?` treats as a form. An exact check would copy Rack's form detection into Rails, against the
  shared-helper rule. The in-process `--wall` −2.4% to −2.9% (interpreter) is larger than the Ir predicts and
  stays unexplained; it is not used.
