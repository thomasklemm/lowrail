# Census 16: cheaper overall, and small association costs that add up

**Most requests got cheaper. One merge made a Lobsters page 1.5% dearer. Many small association merges explain a 1.5%
rise on a Casa page, and part of the rise on two other operations.** Over 123
operations the median interpreter request takes 0.57% fewer instructions than a week earlier. 49 fell by more than 1%
and four rose by more than 1%. These are instruction counts, not latency.

One branch is left from the round, local and held: [TIS1](../../bench/upstream/pr-queue/items/TIS1.md) more than undoes
the Lobsters increase with one line, −4.36% on `story.json`. Two others, [ELM1](../../bench/upstream/pr-queue/items/ELM1.md)
and [EJD1](../../bench/upstream/pr-queue/items/EJD1.md), avoided repeated eager-loading checks. Review broke both, and
both are withdrawn. Nothing was pushed to a Rails fork or posted.

## What was compared

[`e83516d0b137`](https://github.com/rails/rails/commit/e83516d0b1378f4c3dab39bc9ef173344f2a3186), where
[census 15](rails-main-census-2026-12-22.md) ended, against
[`71e53a6a1e`](https://github.com/rails/rails/commit/71e53a6a1e7a2e6fab99f6cf90cecc8cf51cdfe9): 207 first-parent
commits. Twelve apps and 123 operations on Ruby 4.1.0 (`149c31e378`), including Fizzy, Lobsters, Redprints and Mastodon
again and rubygems.org for the first time. CodeTriage's seven operations run on Ruby 4.0.10, have no ZJIT run and are
reported apart. Intel Xeon 2.60 GHz, 8 vCPUs.

Each side of a whole-request comparison has two runs, interleaved. The change compares the means. A/A is the larger spread within a side, in percent
of the old mean, and a change counts only when the ranges don't overlap and it exceeds A/A. A JIT comparison counts
only when all four windows were flat, meaning no code was compiled or invalidated while measuring. No instruction
window had a GC. Object windows recorded 36 collections per mode. CPU warmups were 200 operations in the interpreter,
230–700 under YJIT and 230–460 under ZJIT. ZJIT ran on released 4.1.0 because this round was asked for that. The ZJIT
stats pass and wall time on Ruby master that DECISIONS wants, and the CI and contribution checks, are missing before
anything here can be proposed. [Commands](../../bench/upstream/census16/README.md).

## The interpreter median fell 0.57%

| App | Operations | Median instructions | Range | Median objects |
| --- | ---: | ---: | ---: | ---: |
| Blog | 10 | +0.04% | −3.77% to +0.77% | +0.3 |
| Campfire | 9 | +0.01% | −4.99% to +0.72% | +1.0 |
| Casa | 10 | −0.74% | −6.44% to +1.51% | −66.5 |
| Fizzy | 14 | −4.29% | −11.95% to +0.04% | −170.6 |
| Hackatime | 11 | +0.09% | −1.96% to +0.49% | +10.8 |
| Lobsters | 11 | +0.11% | −10.98% to +1.55% | −35.9 |
| Mastodon | 14 | −0.27% | −5.36% to +1.44% | −73.0 |
| PingCRM | 8 | −1.38% | −3.00% to +0.52% | −35.9 |
| React starter | 8 | −2.61% | −4.24% to −0.26% | −38.3 |
| Redprints | 8 | −0.78% | −2.72% to +0.34% | −11.5 |
| rubygems.org | 12 | +0.16% | −2.88% to +1.16% | +2.9 |
| Writebook | 8 | −1.08% | −3.76% to +0.63% | −33.6 |
| All on 4.1.0 | 123 | −0.57% | −11.95% to +1.55% | −21.9 |
| CodeTriage, 4.0.10 | 7 | +0.44% | −0.67% to +1.40% | +14.4 |

rubygems.org's +1.16% (`versions.json`) is inside its A/A of 1.56%. By more than one object outside A/A, 70 operations
fell and 33 rose in the interpreter, 67 and 34 under YJIT, 71 and 32 under ZJIT. The medians are −21.9, −21.9 and
−20.0. The largest rises are `story.json` +156, Casa case contacts +139 and Mastodon's public timeline +123.

Two merges explain the largest savings we isolated. #59212 skips building the scope for a cached association load:
Fizzy `GET card` −3.51% (A/A 0.07) and `card.json` −4.44% (0.10). #59377 skips building joins when there are no
references beyond the base table: Casa `GET volunteers` −6.43% (0.08), the whole −6.44% of the range.

## The increases: one merge, then many small ones

| Operation | Change | A/A |
| --- | ---: | ---: |
| Lobsters `GET story.json` | +1.55% | 0.04% |
| Casa `GET supervisors` | +1.51% | 0.02% |
| Mastodon `ActivityPub::DistributionWorker` | +1.44% | 0.04% |
| CodeTriage `SendSingleTriageEmailJob` | +1.40% | 0.20% |
| CodeTriage `GET repo info.json` | +1.34% | 0.27% |
| Lobsters `GET tag` | +1.22% | 0.08% |

**`story.json` is #61076.** That merge alone adds 1.52% (A/A 0.05). It widened the regexp in
`Relation#tables_in_string`, which now scans more of each SQL join. Per call, a query with a string join and a
reference takes 2.2% more. The wider match is intended: the merge's test covers one-letter table aliases. Its description
and comments don't mention the extra scanning.

**The others are many small steps.** I priced 15 suspect merges on the operations below, each against its first parent
with two runs a side. A dash means inside A/A. In percent, without #61076 and #61130, which moved none of these four:

| Merge | What it does | Casa supervisors | Lobsters tag | Email job | Mastodon worker |
| --- | --- | ---: | ---: | ---: | ---: |
| #61082 | a link's `limit` stops a chain | +0.32 | +0.14 | – | – |
| #61091 | a chain's source picks per record | +0.28 | +0.21 | +0.29 | – |
| #61026 | `limits_per_record` without `LATERAL` | +0.21 | – | +0.33 | – |
| #61015 | quote names on other Ractors | +0.21 | +0.21 | +0.25 | – |
| #61128 | `limits_per_record` scopes with joins | +0.18 | – | – | – |
| #61031 | `limits_per_record_by_default` | +0.17 | +0.11 | – | – |
| #61127 | one record of a `has_one` source | +0.17 | – | – | – |
| #61152 | conditions of a link's scope | +0.13 | – | – | – |
| #60924 | clear stale connection leases | +0.10 | +0.11 | – | – |
| #61147 | conditions of an aliased scope | +0.09 | – | – | – |
| #61066 | a `has_one` link stops a chain | +0.07 | +0.06 | – | – |
| #61106 | optimizer hints in a subquery | −0.05 | – | – | – |
| #60902 | `limits_per_record` read through | −0.16 | −0.13 | – | +0.43 |

The steps add up to +1.73% on Casa, where the whole range is +1.51%, and the difference is other merges or noise. They explain 0.70
of 1.22 points on `GET tag` and 0.87 of 1.40 on the email job. **The rest is not placed.** Mastodon's worker is too noisy
for steps this small: its pairs have an A/A of 0.3% to 2.6%, and only #60902 stands out, barely (A/A 0.32). `info.json`
was too noisy to place. On `story.json`, #61015 adds 0.11% and #61130 0.03%; the last six merges I priced were not run
on those two pages. By their descriptions, nearly all of these merges fix wrong results, errors or unsafe state. Neither the
descriptions nor the comments mention a cost. None is worth reverting for 0.1% to 0.3% of a request.

## Most JIT windows did not settle

| Mode | Operations | Settled in all four runs | Median of those | Beyond 1%, outside A/A |
| --- | ---: | ---: | ---: | ---: |
| YJIT | 130 | 5 | −1.73% | 3 down, 0 up |
| ZJIT | 123 | 32 | −1.12% | 16 down, 0 up |

**No instruction conclusion for the other 125 YJIT and 91 ZJIT operations.**

* **YJIT settled:** Mastodon favourite −4.83% and `LinkCrawlWorker` −0.74%, React home −1.73% and dashboard JSON
  −1.95%, Redprints proposals JSON +0.59% (A/A 0.15). Nothing settled in blog, Campfire, Casa, CodeTriage, Fizzy,
  Hackatime, Lobsters, PingCRM, rubygems.org or Writebook.
* **ZJIT settled:** Fizzy, Mastodon and PingCRM 5 each, Redprints 4, blog, React and Writebook 3 each, Lobsters 2,
  Campfire and rubygems.org 1 each. Nothing settled in Casa or Hackatime.
* **None of the four rises above 1% has a JIT answer.** `story.json`, `GET supervisors` and `GET tag` did not settle in
  either mode. `DistributionWorker` settled only under ZJIT, at −0.64% inside an A/A of 2.65%.

Separate ZJIT stats runs hit no memory limit. Side exits per operation fell in Lobsters (88 to 72), PingCRM (14 to
11) and rubygems.org (3,036 to 2,955) and rose slightly in Casa (159 to 165), Fizzy (70 to
73) and Campfire (42 to 44). Mastodon's twins on main differ by 5%, so its counters say nothing.

## Leads, ranked by share of a whole request

Shares are interpreter instructions over all 130 operations, a ceiling for what a change could save. I checked each
against the ledger, the queue and open Rails PRs.

| Lead | Mean share | Largest | Reach | Decision |
| --- | ---: | ---: | --- | --- |
| Inclusive `references_eager_loaded_tables?` (first main profile) | 0.19% | 8.44% | over 1% in 5 operations, 2 apps | built twice, both withdrawn |
| Own cost of `Ractors.main?`, mostly per quoted name (#61015) | 0.13% | 0.55% | every app | too small |
| Own cost of `connection_lease` (#60924) | 0.13% | 0.34% | every app | a safety check; keep |
| `tables_in_string` regexp | 0.08% | 7.87% | over 1% in 2 operations, 1 app | built, TIS1 |
| `limits_per_record?` | 0.04% | 0.37% | 11 apps | too small |

**No lead that every app runs was worth building.** The broad ones are each about 0.1% of a request.

## TIS1: scan string joins from the start of each word

[Patch](../../bench/upstream/census16/table-names.patch), one line, local head `dbd4d199f7`. The regexp tried every
letter of a word that isn't a table name. If it fails from one letter it fails from the next, so a lookbehind skips
a letter after another ASCII letter or underscore. It isn't a word boundary: `1a.b` still gives `a`. 3,015,539 generated strings gave the same tables as main.

**It makes two unusual shapes of input dearer.** `tables_in_string` alone, interpreter instructions:

| SQL | 100 bytes | 2,000 bytes | 1 MB |
| --- | ---: | ---: | ---: |
| An ordinary join | −32.8% | −37.8% | −37.5% |
| No table name | −26.9% | −25.6% | −25.6% |
| Name first | −24.8% | −25.6% | −25.6% |
| Name last | −27.9% | −25.7% | −25.6% |
| No letters | −0.2% | −0.0% | 0.0% |
| Only short names, `a.b c.d` | +6.2% | +6.7% | +6.7% |
| Only one-letter words | +20.5% | +23.7% | +23.8% |

## EJD1 is withdrawn: a nested load returns broken records

[Patch](../../bench/upstream/census16/load-join-dependency.patch), local head `dd94352117`. After a query, the relation
asked `eager_loading?` again to decide how to build its records. Only an eager loading query leaves a join dependency, so
the branch checked for that and cleared it at the start of each query. That reduces the eager-loading checks that build
joins from three to two.

**It is wrong when a relation is loaded again while its own query runs**, for example from an `sql.active_record`
subscriber ([script](../../bench/upstream/census16/reentrant_load.rb)). If the nested load fails, main returns the record
and the branch returns records without an ID. If the nested load succeeds, main raises `NoMethodError` and the branch
again returns such records silently. The reviewer found that setting the dependency after `select_all` returns fixes
both cases. I did not build that: it needs a third exactness round, for under 1% on every page but one.

## What TIS1 saves, and what EJD1 would have

Interpreter instructions per request, two fresh runs a side, on Lobsters and Fizzy only:

| Operation | Main | TIS1 | EJD1 | A/A |
| --- | ---: | ---: | ---: | ---: |
| Lobsters `GET story.json` | 52.06M | −4.36% | −2.80% | 0.06% |
| Lobsters `GET story` | 110.24M | −1.04% | −0.58% | 0.13% |
| Fizzy `GET cards.json` | 67.97M | not run | −0.87% | 0.07% |
| Fizzy `GET board` | 146.27M | not run | −0.70% | 0.07% |
| Fizzy `GET cards` | 82.00M | not run | −0.68% | 0.05% |

**The savings overlap; don't add them.** TIS1 raised the comment preview by 0.19% (A/A 0.11). EJD1 raised eight
operations by 0.04% to 0.13%, outside A/A. It allocates 239 fewer objects on `GET board`, 174 fewer on the two cards
pages and 135 fewer on `story.json`. Two operations rose by about two objects, barely outside A/A: TIS1 on `GET story`
(+2.10, A/A 2.00) and EJD1 on the story vote (+1.85, A/A 1.75).

Per call, two base runs and one branch run. YJIT was flat for the string join on EJD1 only after 100 warmup calls and on
TIS1 only after 400; the other YJIT rows are after 400, and ZJIT after 100:

| Query | Branch | Interpreter | YJIT | ZJIT |
| --- | --- | ---: | ---: | ---: |
| `includes`, string join, order on it | TIS1 | −3.1% | −6.5% | −6.5% |
| `includes`, string join, order on it | EJD1 | −5.0% | −9.1% | −9.3% |
| `includes`, `joins`, order on the joined table | EJD1 | −8.6% | −8.2% | −9.3% |
| `includes` alone | EJD1 | −0.4% | −0.5% | not settled |
| `includes` that eager loads | EJD1 | +0.25% | inside A/A | +0.13% |

Three controls that neither branch should touch also moved in flat ZJIT windows: `where(…).first` +0.26% on EJD1 (A/A
0.17), and ten chained writes +0.25% on EJD1 (0.14) and +0.18% on TIS1 (0.02). The writes rose 0.50% on TIS1 under YJIT
after 100 calls (0.02) and were inside A/A after 400. So shifts of this size don't show an effect of the branch.

After 100 warmup calls plain `includes` looked 9% dearer on EJD1 under YJIT, in a window that was still compiling. After
400 calls it was flat and 0.5% cheaper. **No whole request was measured under a JIT on either branch, and no wall time.**

EJD1 matched main in 36 async cases and in probes of changing scopes, empty and contradictory relations and an
overridden `preload_associations`. None of these loads a relation from within its own
query. The SQLite suite has 0 failures on both. Its four errors come from a missing `sqlite3` command and occur on main
too. The PostgreSQL and MySQL suites were not run.

## ELM1 is withdrawn

[ELM1](../../bench/upstream/pr-queue/items/ELM1.md) remembered a `false` from `eager_loading?` and saved up to 5.6%. Review
found that the answer can go stale without the relation changing: an association scope, a table name or the caller's own
join string can change between two queries. Main then returns the record and the branch raises `StatementInvalid`
([script](../../bench/upstream/census16/stale_answers.rb)). No answer can be kept on the relation.

Passing the answer from the query to `preload_associations` would save the third build too. It breaks gems that override
that method with one argument, such as ar_lazy_preload, so EJD1 left that call alone.

## Gaps and incidents

* An out-of-memory kill at 22:11 UTC stopped several JIT processes. All were rerun.
* Callgrind crashed in one Campfire and one Lobsters ZJIT process on main, on a signal assertion of its own. Both were
  rerun. `cpu-census` exits 0 after such a crash; `run.sh` now checks for the result file.
* A 1 MB string run used 13.8 GB in the harness's object count and was killed at 05:18 UTC. It was rerun for
  instructions only. No other job lost a process.
* Unrelated bug on Rails main, found by the async probe and not reported: `Post.none.load_async.reset` raises
  `NoMethodError` (`cancel` on `FutureResult::Complete`).
* The merge pairs and the walk ran only the operations they name, so their absolute counts differ from the full runs.

## Raw runs

Listed in the [manifest](../../data.tsv) and checked after upload:
[interpreter](https://github.com/thomasklemm/lowrail-data/blob/98126594d236b8451cacc553ac5a2763bfab32c9/bench/upstream/census16/cpu-interpreter-20261230.tar.xz), [YJIT](https://github.com/thomasklemm/lowrail-data/blob/98126594d236b8451cacc553ac5a2763bfab32c9/bench/upstream/census16/cpu-yjit-20261230.tar.xz) and
[ZJIT](https://github.com/thomasklemm/lowrail-data/blob/98126594d236b8451cacc553ac5a2763bfab32c9/bench/upstream/census16/cpu-zjit-20261230.tar.xz) instructions, [objects](https://github.com/thomasklemm/lowrail-data/blob/98126594d236b8451cacc553ac5a2763bfab32c9/bench/upstream/census16/objects-20261230.tar.xz),
[ZJIT stats](https://github.com/thomasklemm/lowrail-data/blob/98126594d236b8451cacc553ac5a2763bfab32c9/bench/upstream/census16/zjit-stats-20261230.tar.xz), [merges against their parents](https://github.com/thomasklemm/lowrail-data/blob/98126594d236b8451cacc553ac5a2763bfab32c9/bench/upstream/census16/merges-20261230.tar.xz),
[withdrawn ELM1](https://github.com/thomasklemm/lowrail-data/blob/98126594d236b8451cacc553ac5a2763bfab32c9/bench/upstream/census16/branch-20261230.tar.xz) with its probes and suites,
[points across the range](https://github.com/thomasklemm/lowrail-data/blob/aa55fe3f5fee28046b105151c05983048d947fe8/bench/upstream/census16/steps-20261230.tar.xz), [the last six merges](https://github.com/thomasklemm/lowrail-data/blob/aa55fe3f5fee28046b105151c05983048d947fe8/bench/upstream/census16/confirm-20261230.tar.xz),
[TIS1 and EJD1 on whole requests](https://github.com/thomasklemm/lowrail-data/blob/aa55fe3f5fee28046b105151c05983048d947fe8/bench/upstream/census16/branches-20261230.tar.xz) with their probes and suites, and
[their per-call prices](https://github.com/thomasklemm/lowrail-data/blob/aa55fe3f5fee28046b105151c05983048d947fe8/bench/upstream/census16/percall-20261230.tar.xz).
