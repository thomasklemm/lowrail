# Benchmark method

What every instruction, allocation and time measurement in Lowrail relies on. How to produce the numbers for a PR body
is in [body-numbers.md](upstream/body-numbers.md), how to measure the apps in [census.md](upstream/census.md).

Callgrind instruction counts with a fixed heap and an A/A are primary. YJIT is the reference for a claim. Objects per
call are exact. Neither is time. Whole-request pairs came from `bench/request_pairs.rb`, which left main with the
lowering engine ([how to run it](upstream/body-numbers.md#whole-requests)). Its protocol and results are in the
[former version of this page](https://github.com/thomasklemm/lowrail/blob/a00b00e5cab2ef95e1a90a42a95e8abdbb41a8b0/docs/bench.md).

## Fixed heap

Compare two trees only at the same heap size, or garbage collections land in different windows. Run three full GCs after
the warm-up. These floors are a control for experiments, not a production setting.

* **Ruby up to 4.0:** `RUBY_GC_HEAP_0_INIT_SLOTS` to `RUBY_GC_HEAP_4_INIT_SLOTS` at 1,000,000 / 250,000 / 100,000 /
  20,000 / 10,000.
* **Ruby 4.1:** it ignores those variables. Use `RUBY_GC_HEAP_INIT_BYTES=67108864`
  ([census 16](../bench/upstream/census16/heap.sh)).

## JIT-flat

A JIT window counts only if nothing was compiled or invalidated in it. `script/upstream-bench` reads the counters before
and after each window and rejects the cell otherwise, whatever its A/A
([counters per JIT](upstream/body-numbers.md#what-it-measures)).

## Valgrind brk reservation correction (2026-10-20)

Use the pinned Valgrind from [`script/bench-valgrind`](../script/bench-valgrind) for Callgrind. Stock Valgrind 3.19.0
reserves at most 8 MiB for the program's `brk` heap. A Rails boot needs more. Beyond that limit glibc allocates
elsewhere, which changes the memory layout and possibly the instruction count, and Valgrind warns only once per process
(`brk segment overflow`). The build applies [`bench/valgrind-brk.patch`](../bench/valgrind-brk.patch), which reserves
512 MiB of address space.

```sh
bash script/bench-valgrind /tmp/NEW-valgrind-3.19-brk512     # a new prefix; not during a measurement
export PATH=/tmp/NEW-valgrind-3.19-brk512/bin:"$PATH"
export CPATH=/tmp/NEW-valgrind-3.19-brk512/include${CPATH:+:$CPATH}
```

An overflow in any log rejects the whole run. Read the totals from each dump's `totals:` line, because 3.19 can wrap
`summary:`. Instruction counts published before 2026-10-20 were not checked for this.

## Control: request inputs captured at boot (2026-11-26)

A harness that makes one request at boot and replays its `Set-Cookie` and XSRF
token in every measured request gives each process different inputs. The
session cookie is encrypted with a random IV and the CSRF token is random, so
each process decodes a different number of `%`-escapes and parses differently
sized headers. In the inertia round 2 app
([app.rb](../bench/upstream/inertia_round2/app.rb)) the
same tree measured 1,713,741 and 1,696,364 instructions per request (A/A
1.0–1.4%), and objects per request differed (412 / 415, from
`uri/common.rb:465`). A fixed hash seed (`fixrand.so`, see
[ruby-bench-improvements](upstream/ruby-bench-improvements.md)) did not help
(1.37%), because OpenSSL does not draw from it. With a constant header set
(no captured cookie, a fixed XSRF string, a test session already loaded), the
A/A fell to ≤ 0.08% and objects matched in every process. Before you read a
whole-request A/A as noise, check that the request bytes are identical across
processes. Requests that need a real session should create it from fixed
inputs rather than from a boot response.

## Wall time under a JIT: noise sources (2026-11-27)

E2's scalar `foreign_keys` cohorts under ZJIT gave a process-level A/A of about ±4% around a real cost of about 1%.
The study behind `script/upstream-bench --wall` reran that workload as an A/A (main against main) in fresh
processes, ABBA order, 16 pairs per configuration, one variable changed at a time, every window kept
([wall_noise](../bench/upstream/wall_noise/README.md), raw data in its `study-2026-11-27.tar.gz`). Ruby master
`42a644f6e0` for ZJIT, 4.0.10 for YJIT, on a 2-vCPU orb and on a1.large (8 vCPUs).

* **Each process has its own speed.** The standard deviation of process means is 2.4–5.4% where window noise
  alone would give 0.8–2%, in every configuration: ZJIT, YJIT and the interpreter, both orb sizes. So the spread
  isn't JIT-specific and a bigger orb doesn't remove it.
* **Part of it is the host, over time.** In a 300-window process even the fastest window of a 20-window block
  rose 11% for about 20 s and then came back; in another, the last block was 9% slower and a float sort timed
  next to each window 6% slower, while a register-only integer loop didn't move. Across 32 processes the sort's
  per-process median correlates 0.87 with the workload's. That points to contention on the shared cache and
  memory, not CPU frequency (no cpufreq, the integer loop flat) or steal (ticks in under 1% of windows).
  Dividing by the sort cut the A/A pair sd from 5.1% to 3.2% (median) and 3.6% to 3.0% (10th percentile):
  real, but too little to build on.
* **Part of it is the layout.** ASLR off (`setarch -R`) took the 10th-percentile A/A pair sd from 2.9% to 1.6%
  on the small orb and from 3.0% to 1.5% on a1.large; a fixed hash seed (`fixrand.so`) gave 1.1%. Both fix one
  layout per tree, which an A/A can't see, so the tool keeps them random and averages over processes.
* **GC, and for YJIT the compiles it triggers.** GC off per window with the fixed heap took the within-process
  window IQR from 5.4% to 2.4% under ZJIT. YJIT 4.0.10 with GC on compiled blocks in 57 of 640 timed windows (45
  of them with a GC; 67 on a1.large) and had the widest spread (5.2%); with GC off per window it compiled in none
  and fell to 2.4%. ZJIT compiled in no timed window once the timing loop was a `while` loop warmed up first (an
  `Integer#times` loop compiled in window 14).
* **The SMT sibling.** The orb's two vCPUs are one core's hyperthreads; windows in which the other vCPU was busy
  had a 2.7% slower median. Pinning still helps on a1.large (unpinned: 5.2% median pair sd against 4.2%).
* **Not causes:** JIT code placement (`--zjit-exec-mem-size=512` was no tighter, 6.2%), the timer (1 ns
  resolution, 80 ns per read against 30–150 ms windows), wall against CPU time (equal to 0.1%), core 0 against
  core 1, and window length (80 × 50 calls no tighter than 20 × 200).

The estimator matters as much as the setup: per-process medians have an A/A pair sd of 2.2–7%, the 10th
percentile 1.1–3.7%, the minimum 0.9–3.5% but with occasional single-window outliers. E2's paired check took
medians of 6 rounds with GC on, so its +5.5% was within about 2.5 of its own standard deviations.

The resulting design is in [body-numbers](upstream/body-numbers.md) (`--wall`): GC off per window, the
10th-percentile window per fresh process, base/candidate/base rounds in all six orders, and intervals over
rounds, so a slow phase or a layout costs one round, not the result. PMU counters aren't there to replace it:
`perf_event_open` for hardware instructions and cycles fails with ENOENT in this orb (software clocks work), so
instruction counts under a JIT still come from Callgrind.

## GC in wall windows, and the compiles it triggers (2026-11-27)

Evidence: [gc_jit_windows](../bench/upstream/gc_jit_windows/README.md) (master `0d399335b7` and `42a644f6e0` for
ZJIT, master and 4.0.10 for YJIT).

* **Cause.** A GC that leaves deferred finalization (an `ObjectSpace` finalizer, a lazily freed `T_DATA`, and on
  4.0.x every swept `File`) sets the interrupt flag. JIT code side-exits at its next interrupt check and finishes
  that frame in the interpreter, so methods it calls are entered from the interpreter. YJIT compiles an
  interpreter entry for such a method once its entry counter reaches the call threshold (`compiled_iseq_entry`);
  ZJIT doesn't recompile an ISEQ it already compiled, because its interpreter entry exists from the first compile
  (a method that had only run inlined may get its first compile). No invalidation is involved. The wall_noise
  worker's per-window `/proc` reads were the trigger; a worker that reads no files compiles in no warm window,
  GC on or off, on every Ruby measured.
* **Production.** In railsbench and lobsters (ruby-bench) no GC-dependent repeat compile or invalidation was
  found under ZJIT; GC adds at most 7.8 interrupt exits per 1,000 requests (lobsters; railsbench 0) and, in a late
  lobsters sample of 6,840 requests, 1–2 first compiles of rare methods. One exit costs 1–8 µs in Rails code
  (64 µs before a long interpreted loop), so the exits are under 0.01% of lobsters' time.
  YJIT 4.0.10 adds 2.8–9.5 interpreter-entry compiles per 1,000 lobsters requests with GC on early and 0.3–1.3
  later; a rough price mixing runs is 0.02–0.1% of its time. Recorded as lead GCI1, priced and parked.
* **What GC off leaves out.** Average GC time per allocated object: about 32 ns in E2's micro (small heap,
  master), 53–58 ns on railsbench's and lobsters' heaps on master and 66–68 ns on 4.0.10 (`GC.stat[:time]` over
  `total_allocated_objects`, later iterations, concurrent processes on this orb; an average, not a marginal cost). `--wall` doesn't see that share, so an allocation-reducing
  change's time there is its work only. E2's 7 objects per call are about 0.4 µs of GC, 0.06% of the 0.69 ms call:
  far below what any cohort resolves. At the average, 2 objects would be about 6% of a 2 µs call.
* **The JIT-flat gate with GC off** hides GC-triggered interrupt exits and, under YJIT, the entry compiles they
  cause. Under ZJIT no GC-dependent repeat compile was found, and the exits cost under 0.01% of lobsters' time.
* **A GC-on `--wall` resolves about 3–4%, not 1%.** A trial `--wall-gc` (GC on, no heap floors, the mean window
  per process; [wall-gc.diff](../bench/upstream/gc_jit_windows/wall-gc.diff)) passed its A/A and claimed the
  150-string plant at +3.9% [+1.6%, +7.2%] (GC off: +1.5% [+1.0%, +2.0%]) under ZJIT, but missed a plant of about
  1% (75 strings), with intervals 3–9 points wide, on this one workload. Its outer median over per-process means
  also drops GC cost that lands in a minority of processes (a +6% sparse example gives 0% [0%, 0%]). It is not in
  the tool.
* **Rules.** `--wall` stays GC off. Timed windows don't read files, open IO or create finalizable objects (the
  trigger above). An allocation-reducing change claims its objects per call, which is exact; the record may add an
  illustrative GC figure (Δobjects × a named heap's average GC time per object) and doesn't call it time. Time with
  GC is claimed only from a GC-on cohort whose A/A passes and whose interval excludes 0.

## GC-only changes

A change whose effect is GC work (roots, retention, write barriers) vanishes from GC-excluded counts, and total
counts follow where collections land. Claim it with marking time per minor and per major collection (Ruby 4.1+
`GC::Profiler`), at least 3 processes per build with an A/A, and counts per iteration next to it. Wall time and GC
time per iteration don't resolve such changes on orbs. Evidence and method: [ruby-bench-gc](upstream/ruby-bench-gc.md).

## Logging in census and app measurements (2026-11-30)

The census (`script/census`, `script/cpu-census`) runs every app at `:fatal` with the Active Record logger off, so
its instruction and allocation shares leave out what production logging at `:info` costs: 4.7% of a request on
average on 26 census workloads, 25–28% of a minimal JSON request
([rails-request-floor-2026-11-30](upstream/rails-request-floor-2026-11-30.md)). In nine apps measured since, the median
request pays 0.2–2.0% in the interpreter ([record](upstream/uncovered-areas-2026-12-30.md#logging-costs-larger-apps-less-than-the-earlier-47)).
The default stays `:fatal`.
`CENSUS_LOGGING=generated` keeps the app's own production log level and Active Record logger and sends STDOUT to
`/dev/null` with `sync` on, as under Puma; use it, with its own A/A labels, when a question is about what logging
costs or a candidate sits on the logging path.
