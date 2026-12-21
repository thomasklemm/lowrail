# RF2 YJIT wall rerun, warm-up 3000 (2026-12-01, a1.xxlarge, record only)

Stack head 3d33163260 against main eeab6b0037, floor app, Ruby 4.0.10 YJIT, `MODE=yjit WARMUP=3000
OUT=/tmp/rf2full/wall-yjit-w3000 ../run_wall.sh S` (`script/upstream-bench --gems '' --modes '' --wall 30 --wall-mode
yjit --warmup 3000 --core 2`), logging as generated then `:fatal`, one cohort at a time, nothing else running.
CPU: Intel(R) Xeon(R) Processor @ 2.60GHz. Raw: [raw.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/rf2/full/wall-yjit-w3000/raw.tar.xz). Replaces the stopped
[partial](../wall-yjit-w3000-partial/README.md).

| Shape | Ruby, mode | Logging | Request | main | shape | Change [95%] | A/A [95%] | Claim | JIT-flat |
| --- | --- | --- | --- | ---: | ---: | --- | --- | --- | --- |
| S | 4.0.10, YJIT | :fatal | GET /ok | 128.36 µs | 126.93 µs | −0.4% [−1.4%, +0.3%] | −0.5% [−1.4%, +0.1%] | no claim | no |
| S | 4.0.10, YJIT | :fatal | GET /items/42 | 133.19 µs | 131.70 µs | −0.6% [−1.8%, +0.5%] | −0.5% [−1.7%, +0.1%] | no claim | no |
| S | 4.0.10, YJIT | generated | GET /ok | 194.94 µs | 187.54 µs | −3.5% [−4.2%, −2.8%] | −0.7% [−1.6%, +0.2%] | no claim | no |
| S | 4.0.10, YJIT | generated | GET /items/42 | 205.62 µs | 198.04 µs | −3.2% [−4.1%, −2.5%] | −0.6% [−1.3%, +1.0%] | no claim | no |

**Not JIT-flat in either cohort, so no claim.** In each, one YJIT block compiles (`compiled_block_count` +1) inside
a timed window in some processes: generated 14 (`GET /ok`) and 17 (`GET /items/42`) of 90, `:fatal` 21 and 14,
spread evenly over base, base₂ and candidate. The warm-up-1000 cohort had the same pattern (13 and 12 of 90), so
more warm-up calls don't remove it: the block is reached rarely or after elapsed time, not after a number of calls.
Not investigated further (RF2 closed). Read without the gate, logging as generated is about 3% faster with A/As
under 1%, and `:fatal` is unchanged (both intervals contain 0, as do the A/As).
