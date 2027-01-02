# Time rule, written before the first timing run (2027-01-01)

**Cohort.** All twelve apps, 16 full rounds, no stopping early because of a result. Four lanes pinned to CPUs 2, 6, 10 and
14, services on CPUs 0 and 1, nothing else running. Per round and app four fresh processes from the same database
snapshot, in the order with, without, without, with (or the reverse: without, with, with, without). `wall_order.rb`
draws the order per app with seed 20270101, half of the apps each way in every odd round, and the even round after it
reverses every app. Ruby 4.1.0, `--yjit`, GC on, 64 MiB initial heap.

**Number.** A process counts with the mean time of its 20 timed windows, per operation. Per round and app the ratio is
(with + with2) / (without + without2). The result is the geometric mean over rounds and apps, every app the same. Two
adjacent rounds are one block: 8 blocks give a 95% t interval on the log scale. A/A is with2 / with and
without2 / without, calculated the same way.

**All timed windows count**, including those in which YJIT still compiled, because production does that too. This is
not a JIT-flat measurement as `docs/bench.md` defines it. Beside it stands the strict figure: only four-process blocks in
which every process passed the harness's gate, with the number of apps and blocks left.

**Claim.** "Less time" needs all of: the interval lies below 0, both A/A intervals contain 0, and neither order nor
the strict figure points the other way. An interval that contains 0 is "within noise". A failed A/A means no time claim
at all. There is no claim per app.

**Window sizes**, chosen from single processes on Rails main only, before any process of the other tree was timed:
cycles per window so that a warm window takes about 0.5 s. Apps that use PostgreSQL are spread over the lanes.

```sh
LANE1="mastodon:2 blog:28 writebook:10"
LANE2="casa:2 hackatime:5 react-starter-kit:34"
LANE3="rubygems:5 fizzy:3 redprints-cfp:30"
LANE4="lobsters:5 campfire:5 pingcrm:18"
```
