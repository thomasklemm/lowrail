# OO1: `OrderedOptions#_get` public, request-level cohort (2026-11-30)

Queue item [OO1](../pr-queue/items/OO1.md). Rails main `8b77cc819b` against the branch rebased onto it,
`4015d10270` (one deleted line, `protected :_get`). a1.xxlarge orb, Intel(R) Xeon(R) Processor @ 2.60GHz (Ice Lake,
model 106), 8 cores / 16 threads, KVM (`wall/machine-start.txt`). Rubies: 4.0.10 (mise), master `0d399335b7`
(`bench/upstream/zjit_gap_bet/setup.sh ruby`) and k0kubun/ruby `zjit-headline8` `58ce40c2ca` ([`build_h8.sh`](build_h8.sh)),
both release builds with `--enable-zjit --enable-yjit optflags=-O3`.

## Exactness

* [`oo1_probe.rb`](oo1_probe.rb): 21 parent kinds (OrderedOptions and subclasses, `[]` override, public, protected
  and private `_get` overrides in subclasses, prepended and extended modules, singleton `_get`, `method_missing`
  subclass, frozen leaf and parent, nested InheritableOptions, Hash and nil parents, two contrived re-exports of a
  protected `_get`) × depths 1–3 × every read form (`[]` with Symbol and String keys, accessors, `!`, `?`, `dig`,
  `fetch`, `key?`, `overridden?`, `respond_to?`, `values_at`, `to_h`, `keys`, `inspect`, `to_s`, `==`, `dup`,
  `inheritable_copy`, `each`, `send(:_get)`, `to_sym` call counts, freeze then read, late parent writes), plus
  Configurable class → subclass → instance with compiled accessors and a standalone `require`. Lines tagged `read`
  must match; `ext` lines are calls to `_get` from outside an OrderedOptions and introspection.
  [probe/summary.txt](probe/summary.txt): 0 of 4,229 read lines differ on 4.0.10 interpreter and YJIT and on master
  `0d399335b7` ZJIT (call threshold 1); 646 of 1,012 `ext` lines differ (external `_get` reaches `Hash#[]` instead
  of `method_missing`, `public_methods`/`protected_methods`, and the two contrived protected re-exports).
* Tests on 4.0.10: `ordered_options_test` + `configurable_test` 45 runs, 141 assertions, green on base and head
  ([probe/](probe/)); the Active Support suite without the Redis and Memcache stores 5,205 runs on both, the same 57
  environmental failures (time zone data, JSON, backtrace paths) on both
  ([probe/base-activesupport-failures.txt](probe/base-activesupport-failures.txt)).
* Rails callers of `_get`: only the default proc (`ordered_options.rb:107` on the branch) and Configurable's
  compiled readers (`configurable.rb:30`, an FCALL). Neither changes.

Census copies: [`setup_apps.sh`](setup_apps.sh) (writebook and blog on main, 4.0.10 and master), then
[`variants.rb`](variants.rb) for the branch; probe runner [`probe.sh`](probe.sh); per-call runs [`body_cg.sh`](body_cg.sh) and
[`body_ips.sh`](body_ips.sh).

## Calls per request

[`get_calls_per_request.txt`](get_calls_per_request.txt), 4.0.10, Rails main, after 20 warm requests ([`count_get.rb`](count_get.rb),
TracePoint on `_get`; reads and reads per key with a nesting counter, [`count_reads.rb`](count_reads.rb)):

| Workload | reads | protected `_get` calls |
| --- | ---: | ---: |
| writebook `GET books` | 73 | 274 |
| writebook `GET book` | 98 | 368 |
| writebook `GET leaf` | 92 | 348 |
| blog `GET article` | 33 | 101 |
| blog `GET articles` | 28 | 86 |
| blog `GET article.json` | 2 | 4 |

Writebook's book index reads `asset_host` and `relative_url_root` about 31 times each per request (asset helpers,
`asset_path` and `compute_asset_host`); blog's article page reads `allow_forgery_protection` 10 times and the other
CSRF settings 5 times each.

## ZJIT and protected sends

ruby/ruby master (`0d399335b7`, and `02a5ceb9b2` of 2026-11-30) still falls back on a protected send with an
explicit receiver (`SendNotOptimizedNeedPermission`, `zjit/src/hir.rs`). k0kubun's `zjit-headline8` (`58ce40c2ca`,
2026-11-28) contains `1ddd4e91a8` "ZJIT: Guard protected sends with the runtime caller self" (our closed
ruby/ruby#19483, committed by k0kubun) and compiles it: on the two-level read, master ZJIT makes 2 fallbacks per read
on main and none on the branch, headline8 none on either ([zjit_protected_stats.txt](zjit_protected_stats.txt), 2.1M reads). Shopify/ruby#1109 is open and
unassigned, no comments. So headline8 already fixes it in ZJIT; master doesn't yet.

## Per call (body numbers)

[`oo1_body.rb`](oo1_body.rb) through `script/upstream-bench`, Callgrind instructions per read through two levels:
[body/cg-4.0.10](body/cg-4.0.10/table.md), [body/cg-master-0d399335b7](body/cg-master-0d399335b7/table.md),
[body/cg-h8-58ce40c2ca](body/cg-h8-58ce40c2ca/table.md).

| | `config[:asset_host]` main → branch | `config.asset_host` main → branch | A/A |
| --- | --- | --- | --- |
| 4.0.10 no JIT | 4,506 → 4,011 (−11.0%) | 6,624 → 6,130 (−7.5%) | ≤ 0.04% |
| 4.0.10 YJIT | 2,802 → 2,703 (−3.5%) | 4,598 → 4,499 (−2.2%) | ≤ 0.07% |
| master no JIT | 4,722 → 4,251 (−10.0%) | 6,666 → 6,195 (−7.1%) | ≤ 0.03% |
| master YJIT | 2,899 → 2,800 (−3.4%) | 4,551 → 4,451 (−2.2%) | ≤ 0.04% |
| master ZJIT | 4,178 → 2,904 (−30.5%) | 5,905 → 4,633 (−21.5%) | 0.00% |
| headline8 ZJIT | 2,285 → 2,257 (−1.2%) | 3,976 → 3,948 (−0.7%) | 0.00% |

All JIT cells JIT-flat. Callgrind dumps are in each directory's `callgrind-dumps.tar.xz`.

benchmark-ips, best of 3 base/candidate/base rounds on CPU 14 (its sibling idle; only the writebook interpreter wall
lane still ran, on CPU 2): [body/ips-4.0.10-interp](body/ips-4.0.10-interp/table.md),
[body/ips-4.0.10-yjit](body/ips-4.0.10-yjit/table.md), [body/ips-master-zjit](body/ips-master-zjit/table.md).

| | `config[:asset_host]` main → branch | `config.asset_host` main → branch | A/A |
| --- | --- | --- | --- |
| 4.0.10 no JIT | 2.23M → 2.62M i/s (+17.8%) | 1.45M → 1.65M i/s (+13.8%) | 1.39%, 0.07% |
| 4.0.10 YJIT | 3.67M → 3.74M i/s (+2.0%) | 2.02M → 2.05M i/s (+1.5%) | 1.25%, 0.69% |
| master ZJIT | 1.90M → 2.89M i/s | 1.25M → 1.74M i/s | not JIT-flat, no claim |

## Request-level wall cohort

`script/upstream-bench --wall 30` per app and mode with [`oo1_requests.rb`](oo1_requests.rb), which boots the census
copy bundled for the side's Rails commit ([`variants.rb`](variants.rb)) and times the named workloads: thread CPU time,
GC off per window, 20 windows of about 200 ms per case and process, 500 warm-up calls, the 10th-percentile window
per fresh process, base/candidate/base in the six orders, 95% bootstrap over rounds, JIT-flat gate. Six lanes ran in
parallel ([`wall_lanes.sh`](wall_lanes.sh)), each pinned to its own physical core (CPUs 2–12, even), Redis on
CPUs 0–1; 4.0.10 for no JIT and YJIT, master `0d399335b7` for ZJIT (`--zjit` with default memory sizes). The
writebook interpreter lane first shared its app copy with the YJIT lane and got an HTTP 500 when both booted at
once; it was rerun alone on its own copy ([`wall_lane_wb_interp.sh`](wall_lane_wb_interp.sh)), so it ran partly after
the others. Expected effect per request, from the Callgrind price per protected call (4.0.10: 248 Ir without JIT, 50
under YJIT; master ZJIT 637) times the calls: writebook `GET books` about 0.3% / 0.1% / 1.2%, blog `GET article`
0.3% / 0.1% / 1.2%, `GET leaf` slightly more. The cohort resolves about 1–5% here.

| Workload | no JIT (4.0.10) | YJIT (4.0.10) | ZJIT (master) |
| --- | --- | --- | --- |
| blog `GET article` | −2.9% [−5.2, +3.1], A/A −0.9% [−3.8, +5.4] | −1.1% [−2.1, +0.6], A/A −0.2% [−1.8, +0.8] | +0.6% [−0.5, +1.2], A/A −0.1% [−1.0, +1.2]; not JIT-flat |
| blog `GET articles` | −0.3% [−4.7, +5.9], A/A +1.0% [−2.2, +5.7] | −1.0% [−2.5, +0.5], A/A −0.8% [−2.3, +0.5] | +0.3% [−1.1, +1.6], A/A +0.5% [−0.4, +2.0]; not JIT-flat |
| blog `GET article.json` (4 calls, control) | −0.2% [−1.8, +0.4], A/A −0.0% [−1.0, +0.8] | −1.4% [−2.3, +0.5], A/A −0.7% [−1.5, +0.5] | +1.0% [−0.1, +2.2], A/A +0.7% [−0.2, +1.5]; not JIT-flat |
| writebook `GET books` | +0.6% [−2.9, +3.6], A/A +1.6% [−3.5, +6.7] | +1.3% [−2.2, +4.4], A/A −0.5% [−3.4, +1.8]; not JIT-flat | −0.1% [−2.6, +1.9], A/A +3.1% [−2.6, +9.5]; not JIT-flat |
| writebook `GET book` | −1.8% [−5.1, +2.3], A/A −0.4% [−1.6, +9.6] | −1.2% [−4.7, +5.1], A/A −2.3% [−7.0, +3.8]; not JIT-flat | +0.2% [−2.5, +3.5], A/A +6.4% [−0.9, +11.9]; not JIT-flat |
| writebook `GET leaf` | −0.5% [−2.6, +1.7], A/A +0.5% [−3.5, +3.0] | +0.8% [−0.8, +2.1], A/A −0.8% [−3.2, +1.0] | +0.1% [−1.7, +2.1], A/A +1.1% [−0.7, +5.3]; not JIT-flat |

No cell claims a change: every change interval contains 0, and none is a claimed loss. Tables:
`wall/*/table.md`, raw windows in `wall/*/raw/`. JIT cells marked not JIT-flat had a compile in some timed windows
(ZJIT: 2 ISEQs and 15–24 side exits in 12–67 of 90 processes; YJIT writebook: up to 118 ISEQs in a window). Over the
rounds whose three processes were all flat ([`flat_rounds.rb`](flat_rounds.rb), record only), ZJIT `GET leaf` is
−0.1% [−2.7, +2.1] over 20 rounds and blog `GET article` −0.2% [−1.5, +2.0] over 11
(`wall/*-zjit/flat_rounds.txt`).

Whole-request Callgrind ([`request_cg.sh`](request_cg.sh), `request-cg/*/table.md`, 10 requests per window, warm-up
100, record only): blog `GET article` −0.2% without JIT (A/A 0.34%), −0.2% under YJIT (not JIT-flat), −0.6% under
master ZJIT (A/A 0.70%); writebook `GET books` +1.3% without JIT (A/A 19.8%: the request's own work varies between
windows), +0.3% under YJIT (not JIT-flat), −3.8% under master ZJIT (A/A 3.9%). All inside their A/A.

## Verdict

Dropped (held as a parked idea). Per call the change is exact and wins in every mode (−11% Ir and +18% i/s without
JIT on 4.0.10, −3.5% Ir under YJIT, −30% Ir under master ZJIT), but no whole request moves outside A/A on 4.0.10
without JIT or with YJIT, or on master ZJIT, across six workloads with 86–368 protected calls each. The per-request
saving the per-call price predicts is about 0.3% without JIT and 0.1% under YJIT, below what a request cohort
resolves. Only master ZJIT would reach about 1%, and that part is ZJIT's fallback on protected sends, which
`zjit-headline8` already removes (headline8 ZJIT per call −1.2%); Rails doesn't take JIT workarounds (DECISIONS).
