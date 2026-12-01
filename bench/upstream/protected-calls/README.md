# Protected calls with an explicit receiver: census, request Ir, per-call cost, correctness (2026-12-01)

Data for docs/upstream/protected-calls-2026-12-01.md. Question: can CRuby make every `recv.m` to a protected `m`
cheaper, so Rails needs no per-site changes like OO1? Ruby/ruby master `fb69fe293b` against two prototypes that keep
the call cache's fast path behind a guard on the caller's class: proto ([patches/proto.patch](patches/proto.patch))
and proto2 v3 ([patches/proto2.patch](patches/proto2.patch), `a3a8cd32b5`; v1 and v2 superseded, kept as
`patches/proto2-v{1,2}-superseded.patch`). h9 is k0kubun/ruby `zjit-headline9` `e87bbd8780`. a1.xxlarge orb, Intel(R)
Xeon(R) Processor @ 2.60GHz. Builds: [build/](build/) (release, `--enable-yjit --enable-zjit optflags=-O3`).

| part | README | short result |
| --- | --- | --- |
| census | [census/](census/README.md) | 43–398 protected sends per request per app, 0 denied; `OrderedOptions#_get` 48%, `WhereClause#predicates` 24%; every (site, receiver class) sees exactly one caller class |
| whole-request Ir | [request/](request/README.md) | proto moves requests by < 0.4% (interpreter and ZJIT, allocator noise out); YJIT unchanged; h9 ZJIT 11–17% below master ZJIT; h9 ZJIT diverges on CASA (`TypeError` at `casa_case.rb:206`) |
| per call | [percall/](percall/README.md) | protected − public: master +235…292 Ir, proto +43…48, proto2 v3 +60…64; proto2 v3 beats master on alternating callers; benchmark-driver proto2 v3: protected shapes +27…39% (interp), +29…46% (ZJIT), public controls within ~A/A; proto slows public controls 7–19% in wall time |
| correctness | [tests/](tests/README.md) | same results on master, proto and proto2 in every suite; differential probe identical in all modes |
| ruby-bench (PCC1) | [ruby-bench/](ruby-bench/README.md) | wall time doesn't move (gated cells inside A/A, about ±3% resolution); Callgrind −0.10…−0.27% Ir/itr without a JIT and −0.19…−0.28% under ZJIT on railsbench, lobsters, shipit and the liquid benchmarks, outside the Ir A/A; YJIT unchanged |

[h9-casa-typeerror/](h9-casa-typeerror/README.md): the h9 CASA divergence minimized to a 5-line zsuper-into-`(...)` script and bisected to `c95320d3fa` ("ZJIT: Specialize zsuper from methods with keyword parameters"); not related to protected calls.

[probe/](probe/): `probe.rb` output per Ruby and mode (v1/v2 proto2 outputs, also identical, not kept).
