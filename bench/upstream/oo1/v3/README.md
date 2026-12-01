# OO1 round 3: whole-request Callgrind (2026-12-01)

Thomas asked for whole-request numbers before OO1 opens: Callgrind Ir and objects per request with A/A, head
`a8d730f34b` against base `eeab6b0037`, on the census workloads that make the most protected `_get` calls, checked
against calls × per-call saving, with a wall cohort only if the Ir effect is clearly above about 1%. It isn't (largest
cell −0.9%), so there is no new wall cohort; the time figures below are derived from Ir.

a1.xxlarge orb, `lscpu`: Intel(R) Xeon(R) Processor @ 2.60GHz, model 106, 1 socket, 8 cores, 16 threads. Ruby 4.0.10
is one release build with YJIT and ZJIT (`~/rubies/4.0.10-zjit`, [../build_4010_zjit.sh](../build_4010_zjit.sh)),
master `0d399335b7` for ZJIT reference. Valgrind `~/w/valgrind-brk512` (as in v2/body).

## Method

* Corpora ([`setup.sh`](setup.sh)): `script/census setup` of blog, writebook, campfire and redprints-cfp on Rails
  `eeab6b0037`, then [`../variants.rb`](../variants.rb) bundles the same copy for `a8d730f34b`; one copy per lane.
* [`request_ir.rb`](request_ir.rb), one fresh process under `valgrind --tool=callgrind --instr-atstart=no` per run:
  boots the copy with `CENSUS_LOGGING=generated` (the app's own production logging), then per workload 100 warm-up
  requests; under a JIT at least 20 windows of 10 requests and on until the JIT counters stay flat over three in a
  row; an empty window (the seam) and a window of 20 requests with GC off (`bench/callgrind.c` client requests). Ir
  per request = (window − seam) / 20; objects per request from `GC.stat(:total_allocated_objects)` in the same
  window. JIT gate: the window is kept only if `compiled_iseq_count`, `compiled_block_count`, `invalidation_count`
  (YJIT) or `compiled_iseq_count`, `failed_iseq_count`, `compiled_side_exit_count`, `invalidation_*` (ZJIT) didn't
  move in it, otherwise it is kept as rejected and warm-up and window repeat (at most 4 attempts). Every measured
  JIT window passed; 55 of the 120 needed 1–3 retries (each JSON's `rejected`).
* [`lane.sh`](lane.sh): per app, Ruby and mode, four processes in the order base, head, head, base, each from the
  database setup left (storage/ restored); A/A = the larger of |base1 − base2| and |head1 − head2| over their mean.
  [`run.sh`](run.sh) and [`run2.sh`](run2.sh) ran the 16 lanes in parallel (Ir doesn't depend on contention).
* [`table.rb`](table.rb) → [`request-ir/table.md`](request-ir/table.md) (and `table.json`); dumps in
  `request-ir/callgrind-dumps.tar.xz`, their totals in `request-ir/totals.tsv`. Prediction = protected calls per
  request ([../v2/counts](../v2/counts)) × Ir saved per protected call in v2's per-call cells (233 no JIT, 56 YJIT,
  392 ZJIT, 389 master ZJIT).

Three things had to be fixed or controlled before the numbers meant anything:

1. **glibc `malloc_consolidate`** ([`allocator/`](allocator/)): master ZJIT processes land in two modes about 15%
   apart on `GET article.json` (1.74M or 2.0M Ir), all of it in `malloc_consolidate` and `unlink_chunk`. A fixed
   mmap threshold doesn't change it; `GLIBC_TUNABLES=glibc.malloc.mxfast=0` (no fastbins) brings the A/A to 0.08%.
   The master ZJIT lanes run with it; 4.0.10's three modes run with the default allocator.
2. **Shared Redis cache**: writebook and campfire cache in Redis, and Rails main's `RedisCacheStore` connects to
   `localhost:6379` db 0 unless given a `:url`, so the four writebook lanes of `run.sh` shared fragments that outlived
   process and database snapshot: `GET book` swung between 5.7k and 10.3k objects per request (A/A 24%). `run2.sh`
   reran both apps with the copies' `production.rb` passing `REDIS_URL` to the cache store and one database per lane,
   emptied before every process; the superseded cells are kept in
   [`request-ir-shared-redis/`](request-ir-shared-redis/) (JSON, logs, totals).
3. **Build layout** ([`sham/`](sham/), [`sham.sh`](sham.sh)): two processes of the same build share the heap layout
   at boot, so A/A doesn't show how much a different build moves a request by itself. The sham is base plus one unused
   private method (`ceb68fe09e`, local only, [`sham/sham.diff`](sham/sham.diff)), measured exactly like the head. On
   writebook it moves no cell by more than 0.09% in any mode (`GET book`: +0.04% no JIT, −0.01% YJIT, +0.02% ZJIT);
   on blog it moves up to +0.22% (no JIT, outside malloc). Blog's numbers are therefore not usable at the 0.2% level;
   writebook's are. On blog `GET article` without a JIT the head's own whole-request change (+0.03%) is the layout
   effect plus the saving: both head processes spend 22.7k Ir more per request in `_int_malloc` for the same calls
   (3,718 vs 3,731 per 20 requests, 202 vs 324 Ir each), and outside malloc the change is −0.23%.

## Results (Ruby 4.0.10 unless marked; Ir per request, whole request, A/A in parentheses)

| Workload | calls | no JIT | YJIT | ZJIT | master ZJIT |
| --- | ---: | --- | --- | --- | --- |
| writebook `GET book` | 368 | **−0.33%** (0.08%) | **−0.15%** (0.06%) | **−0.64%** (0.07%) | **−0.66%** (0.09%) |
| writebook `GET leaf` | 348 | **−0.21%** (0.04%) | −0.15% (0.09%) | **−0.40%** (0.04%) | **−0.46%** (0.09%) |
| writebook `GET books` | 274 | **−0.29%** (0.09%) | −0.13% (0.17%) | **−0.61%** (0.11%) | **−0.84%** (0.07%) |
| writebook `POST search` | 270 | **−0.34%** (0.06%) | −0.06% (0.20%) | **−0.64%** (0.06%) | **−0.73%** (0.15%) |
| blog `GET article` | 101 | +0.03% (0.09%) | −0.22% (0.66%) | **−0.65%** (0.13%) | **−0.93%** (0.31%) |
| campfire `POST bot message` | 90 | −0.04% (0.04%) | −0.03% (0.35%) | −0.07% (0.12%) | −0.08% (0.12%) |
| blog `GET articles` | 86 | −0.25% (0.19%) | +0.10% (0.25%) | **−0.46%** (0.07%) | **−0.50%** (0.15%) |
| redprints-cfp `GET proposal` | 67 | +0.28% (1.01%) | −0.22% (0.51%) | −0.38% (1.74%) | −0.23% (0.14%) |
| redprints-cfp `GET proposals` | 67 | +0.00% (0.27%) | **−0.64%** (0.22%) | −0.17% (0.73%) | −0.52% (0.49%) |
| blog `GET article.json` (control) | 4 | +0.11% (0.34%) | **−0.72%** (0.04%) | −1.49% (1.83%) | −0.10% (0.25%) |

Bold: |change| > 2 × A/A and every process JIT-flat (all were). Writebook's sham band is ≤ 0.09%, so every bold
writebook cell stands. The bold YJIT cells elsewhere don't: the JSON control's −0.72% has 4 calls behind it, blog's
sham moves blog cells by up to 0.22% (0.34% on the control under YJIT, outside malloc), and redprints-cfp had no
sham. Blog's ZJIT cells (−0.46% to −0.93%) are above its ZJIT sham (≤ 0.09% outside malloc) and match the prediction. Objects per request don't
change in any cell (`table.md`): the change allocates nothing.

**Against the prediction**: writebook's measured saving, outside malloc, is 0.9–1.1 × calls × per-call saving
without a JIT and under ZJIT (e.g. `GET book` no JIT 87.8k Ir saved, predicted 85.8k; ZJIT 160k, predicted 144k;
master ZJIT 132k, predicted 143k), and 1.2–1.8 × under YJIT (`GET book` 33.8k vs 20.7k; a few dozen Ir per call either way). The function-level attribution ([`dispatch.rb`](dispatch.rb), [`request-ir/dispatch.md`](request-ir/dispatch.md))
is exact: per protected call the head saves 192 Ir in `vm_call_method`, `vm_call_method_each_type`,
`CALLER_SETUP_ARG`, `vm_call_cfunc_other`, `vm_call_cfunc` and `rb_obj_is_kind_of` without a JIT, 200 under ZJIT
(4.0.10 and master, its fallback runs the same functions), about 26 under YJIT (YJIT checks visibility in generated
code); the rest of the per-call 233 is spread over other functions. Calls × 192 matches every no-JIT cell's
dispatch saving (writebook `GET book` 70,667 Ir = 368 × 192.0), calls × 200 every ZJIT cell's.

**Time, derived, not measured**: Ir share × the time per request in round 1's wall cohort
([../wall](../wall), thread CPU time, GC off). Writebook `GET book`: no JIT 0.33% × 13.3 ms ≈ 44 µs, YJIT 0.15% ×
6.8 ms ≈ 10 µs, master ZJIT 0.66% × 7.5 ms ≈ 49 µs per request (round 1 timed ZJIT on master only). This assumes the removed instructions run at the
request's average speed; the wall cohort resolved about 1–5% and saw nothing, as expected for effects this size.

## Body sentence

Added after the per-read numbers, from writebook `GET book` (368 calls; no JIT and YJIT and ZJIT on 4.0.10):

> On a page making about 370 such calls, a whole request runs 0.3% fewer instructions without a JIT, 0.15% fewer with
> YJIT and 0.6% fewer with ZJIT.
