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
evidence: [docs/upstream/request-time-division.md, bench/upstream/td1/runs-2026-12-25-v4.1.0-149c31e378.tar.xz, bench/upstream/td1/zlib-nogvl-min.patch]
impact: "Multi-threaded Puma only. Lobsters (Solid Cache, compressed entries), 5 threads, 3 clients, saturated, one run each: GVL wait filed under the cache 6.1 -> 0.01 ms per request, but total GVL wait only 14.2 -> 11.7 ms (2.5 ms net); p99 client latency 107.5 -> 89.5 ms in that one pair; throughput unchanged (89.9 -> 90.2 req/s; one GVL is the ceiling). At moderate load (Lobsters, 5 threads, 3 clients with 50 ms think time, about 48% busy; two runs each, interleaved with base): GVL wait filed under the cache 0.46 -> 0.01 ms, but wait under the controller rises (0.86/0.92 -> 1.59/2.01 ms) and total GVL wait is higher in both pairs (1.51/1.61 -> 1.98/2.35 ms); mean client latency +0.45/+2.20 ms against baselines 0.64 ms apart, p99 moved in opposite directions. Why is not shown. Net: lower p99 in one saturated pair, more GVL wait in both moderate pairs, no established latency win or loss. Mastodon and Discourse: single runs, nothing resolved; their cache GVL wait was under 0.5 ms per request. Single-threaded effect not measured."
rank:
risky: true
state: held
pr:
note: "2026-12-25 TD1: PARKED (Does it matter: no; at moderate load keeping the GVL made requests slower, see impact). Do not build unless a cohort shows a win at realistic load. Experiment only (bench/upstream/td1/zlib-nogvl-min.patch reads a threshold from an environment variable; not a PR shape). The result bytes would be identical; only scheduling changes. How much work a held call does is open: on 4.1.0 ZStream#avail_out= accepts up to 1 MiB and zstream_run_func loops inline, so a small avail_in alone does not bound it. Open design question for upstream: threshold on avail_in alone or also avail_out, and its value (IO::Buffer#copy uses 1 MiB; ko1's rb_thread_call_without_gvl doc: releasing is expensive for short func()). Interrupt latency while the GVL is held is open. Fiber scheduler offload (RB_NOGVL_OFFLOAD_SAFE, #89) must keep working for large inputs; for small ones it would now run inline; whether that is acceptable is open. Ownership: no ruby/zlib issue or PR about small-input GVL release found in a search (2026-12-25; #89 offload, #88 GVL safety, #27 locking, #151 interrupts). No AI policy, CONTRIBUTING or PR template in ruby/zlib (checked 2026-12-25); no formal ownership check (DECISIONS) has run. The zlib_small.rb probe output was not kept and is not cited. Before building: benchmark/*.yml-style table on a1.xxlarge per DECISIONS, single-thread A/A to show no regression, a multi-thread micro with kept output and A/A, and test-all for zlib with Thread#raise and fiber scheduler tests. The share of a request is a tail-latency effect under load, not CPU; the coordinator decides whether that clears the bar."
passes: []
---

# Keep the GVL for small inflate and deflate calls

`zstream_run_once_begin` releases the GVL around every `inflate()`/`deflate()` call. For small inputs, such as
cache entries of a few kilobytes, the call does little work, but giving up the GVL puts the thread behind every
other runnable thread.

This keeps the GVL when the call's input is small.
