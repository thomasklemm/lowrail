# ZJIT: reuse the caller's splat array as the rest parameter (2027-01-01)

**Not pursued.** Thomas decided on 2027-01-01 at 22:44 UTC to do nothing for `Shopify/ruby 1095`, because enough of our
Ruby PRs are open. Work stopped before any review finished. There is no queue item and no PR, and nothing was posted.

The patch works in every check that ran and removes the extra Array. It shows no saving in instructions on `URI.parse`,
and its effect on ruby-bench is at most 0.12% of objects.

## State

* Patch: [zjit-splat-rest.patch](zjit-splat-rest.patch), one commit on ruby/ruby master `e46233df27`, also pushed as
  `thomasklemm/zjit-splat-rest` at `aaad5eceb3` in the `thomasklemm/ruby` fork. 135 added and 10 removed lines, 86 of the added in tests.
* Master `e46233df27` still shows the gap: the issue's script ([probes/issue.rb](probes/issue.rb)) gives 2 / 2 / 2
  objects under ZJIT and 1 / 1 / 1 in the interpreter. The patch gives 1 / 1 / 1. No open PR for it turned up.
* The outside PR, `Shopify/ruby 1097`, was closed with "Please file PRs to ruby/ruby", not for its content. It also
  changed an unrelated IO test and kept calls that shorten the array from being inlined.

## Design

When the call has `VM_CALL_ARGS_SPLAT_MUT` and the rest parameter is the tail of the splat array, ZJIT passes the array
on. A new HIR instruction, `ArrayBehead`, calls `rb_ary_behead` to remove the elements that fill other parameters. Post
parameters that take elements from the splat still get a new Array.

`ArrayBehead` comes last in argument preparation, after the guards. Since `ruby/ruby 20909` the stack overflow check
runs at method entry, so it no longer replays the send. PatchPoints hoisted out of an inlined callee still do. They stay
above `ArrayBehead` because its effects leave out PatchPoint. With `effects::Any` instead, 18 of the lines
[probes/replay.rb](probes/replay.rb) prints were wrong, and two of the 78 splat tests failed.

One assumption holds this up: a keyword Hash built before `ArrayBehead` would end the PatchPoint span. Neither parser
emitted explicit keywords together with `SPLAT_MUT` in the argument shapes of [probes/flags.rb](probes/flags.rb).

## Checks that ran

Against the interpreter, on a ZJIT dev build: 741 callee and call shapes with 18 arrays each, in five ZJIT modes; 22 exit
scenarios in the same modes; replayed sends with 42 PatchPoint exits; VM stack overflows; GC stress with and without
compaction. No differences. `make zjit-test` passed 2,294 tests, btest 2,165 in three modes, and 18 selected `test-all`
files or directories in two modes.

## Numbers

Objects per operation in Campfire (Rails main `789de24219`, ZJIT, each build run twice, runs of one build differ by at most 0.7;
[campfire-objects.tsv](campfire-objects.tsv)): the seven HTTP workloads allocate 181 to 188 fewer, −1.7% to −3.3%. The two
jobs don't change.

ruby-bench `ad736c2140`, objects per iteration ([ruby-bench.tsv](ruby-bench.tsv)): 3 of the 16 headline benchmarks reuse
an array. Railsbench goes from 1,733,582 to 1,731,546 (−0.12%, A/A 17). Lobsters reuses 20 and shipit 14 arrays per
iteration.

Callgrind instructions per call under ZJIT ([body-ir/table.md](body-ir/table.md)):

| | Objects | Instructions, master | Instructions, patch | Change |
| --- | --- | ---: | ---: | ---: |
| `URI.parse` | 18 → 17 | 36,126 | 36,026 | within noise |
| `f(*x, 4)` into `def f(s, *a)` | 2 → 1 | 1,844 | 1,867 | +1.3% |
| `f(*x, 4)` into `def f(*a)` | 2 → 1 | 1,861 | 1,787 | −4.0% |
| the same with 20 elements into `def f(s, *a)` | 2 → 1 | 1,655 | 1,491 | −9.9% |
| callee ignores its rest parameter | 1 → 1 | 1,798 | 1,877 | +4.4% |

In the last row master drops the unused Array, while `ArrayBehead` always runs. Giving `ArrayBehead` a result, so that it
can be dropped too, is an untested idea.

## Not checked

* **No review.** OpenAI's content check refused Astra twice. The Neon review and the Opus review that replaced Astra's
  were stopped unfinished.
* Campfire instructions: the Callgrind runs on master finished, the patch's didn't, so there is no comparison.
* Wall time and GC time, on anything.
* The full `make check`, ruby/spec, the bundled gems' tests, arm64, and CI on the fork branch.
* Memory kept alive by a reused array compared with a new one.

Raw Callgrind and census runs: `runs-2027-01-01.tar.xz` under this path in lowrail-data ([how](../../../docs/data.md)).
