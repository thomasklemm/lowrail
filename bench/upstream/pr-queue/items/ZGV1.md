---
id: ZGV1
repo: ruby/zlib
kind: perf
area: zstream_run_once_begin (GVL released for every inflate/deflate call, however small)
reviewer:
thread: T-01a230f0-c84f-7283-a21b-c52350ec9b21
branch:
head:
base: master
built_on:
depends_on: []
stacked_on:
alternative_of:
evidence: [docs/upstream/request-time-division.md, bench/upstream/td1/runs-2026-12-25-v4.1.0-149c31e378.tar.xz, bench/upstream/td1/zlib-nogvl-min.patch, bench/upstream/td1/probes/zlib_small.rb]
impact: "Multi-threaded Puma only; single-threaded requests gain nothing measurable. Probe (Ruby 4.1.0, zlib_small.rb): a 2 KB Zlib::Inflate.inflate costs 0.014 ms alone, 0.72 ms with 2 busy threads and 3.1 ms with 5, because releasing the GVL sends the caller to the back of the GVL queue; keeping the GVL for inputs under 64 KB keeps it at 0.014 ms with 5 threads (+2% probe throughput). Lobsters (Solid Cache, compressed entries), 5 threads, 3 clients, saturated, one run each: GVL wait filed under the cache 6.1 -> 0.01 ms per request, p99 client latency 107.5 -> 89.5 ms, throughput unchanged (89.9 -> 90.2 req/s; one GVL is the ceiling). At moderate load (Lobsters, 5 threads, 3 clients with 50 ms think time, about 48% busy; two runs each, interleaved with base) it is worse: GVL wait filed under the cache 0.46 -> 0.01 ms, but other threads' GVL wait rises (controller 0.86/0.92 -> 1.59/2.01 ms), total GVL wait 1.51/1.61 -> 1.98/2.35 ms and mean client latency 15.5/16.2 -> 16.0/18.4 ms. Why is not shown (a held 0.014 ms inflate cannot explain the size); two pairs give the direction. Net: a tail-latency gain only at saturation, a loss at realistic load. Mastodon and Discourse: no change beyond noise; their GVL wait filed under the cache was under 0.5 ms per request to begin with."
rank:
risky: false
state: held
pr:
note: "2026-12-25 TD1: PARKED (Does it matter: no; at moderate load keeping the GVL made requests slower, see impact). Do not build unless a cohort shows a win at realistic load. Experiment only (bench/upstream/td1/zlib-nogvl-min.patch reads a threshold from an environment variable; not a PR shape). Each GVL release covers one z->func->run call, whose output is bounded by the stream's output buffer (ZSTREAM_AVAIL_OUT_STEP_MAX 16 KB steps), so a small avail_in bounds the work done while holding the GVL; the result bytes are identical, only scheduling changes. Open design question for upstream: threshold on avail_in alone or also avail_out, and its value (IO::Buffer#copy uses 1 MiB; ko1's rb_thread_call_without_gvl doc: releasing is expensive for short func()). Interrupt latency rises by at most one small inflate. Fiber scheduler offload (RB_NOGVL_OFFLOAD_SAFE, #89) must keep working for large inputs; for small ones it would now run inline, which the offload exists to avoid only for long calls. Ownership: no ruby/zlib issue or PR about small-input GVL release (searched 2026-12-25; #89 offload, #88 GVL safety, #27 locking, #151 interrupts). No AI policy, CONTRIBUTING or PR template in ruby/zlib (checked 2026-12-25). Before building: benchmark/*.yml-style table on a1.xxlarge per DECISIONS, single-thread A/A to show no regression, a multi-thread micro, and test-all for zlib with Thread#raise and fiber scheduler tests. The share of a request is a tail-latency effect under load, not CPU; the coordinator decides whether that clears the bar."
passes: []
---

# Keep the GVL for small inflate and deflate calls

`zstream_run_once_begin` releases the GVL around every `inflate()`/`deflate()` call. For small inputs, such as
cache entries of a few kilobytes, the call takes microseconds, but giving up the GVL puts the thread behind every
other runnable thread. With five busy threads, a 2 KB inflate that takes 0.014 ms alone took 3.1 ms of wall time.

This keeps the GVL when the call's input is small, so only calls that can take long release it.
