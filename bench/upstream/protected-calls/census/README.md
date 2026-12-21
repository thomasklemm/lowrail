# Protected sends per request (census part)

How often real requests make a `protected` call with an explicit receiver (`recv.m` where `m` is protected), the only
sends that take the visibility check in `vm_call_method` (FCALL and `send` don't count). Interpreter only.

## Setup

* **Ruby:** ruby/ruby master `fb69fe293b` (2026-12-01) with [`count.patch`](../patches/count.patch)
  (`~/rubies/count-fb69fe293b`, release build like census 14's, [build.sh](../build/build.sh)). The patch adds
  `RubyVM.protected_sends(on)`: per call site `[path, line, label, callee, def_type, ok, denied, [[receiver class,
  distinct caller self classes], ...]]` since the last call, and `RubyVM.protected_caches`: per shared call cache
  (the `cc` a protected send uses) the calls, distinct caller classes, and the misses a replay of proto's and
  proto2's caller-class guard takes. The patch as received used `cfp->iseq`; master renamed it, so it reads
  `CFP_ISEQ(cfp)` ([count-v1-as-received.patch](../patches/count-v1-as-received.patch) is the original). Counting is
  instrumentation only and changes no behaviour.
* **Rails main** `439aad5ac9`, census 14z's corpus (`script/census setup --corpus censusz14 --ruby-overlays
  fixtures/corpus/frontier-master`, [setup.sh](../setup.sh)), set up on master `fb69fe293b`; every run starts from the
  database setup left (`census14z/db.sh restore`).
* **Driver:** [count.rb](../count.rb) runs [count_requests.rb](../count_requests.rb) in the app's census bundle: per
  workload 20 warm calls, then 10 counted calls (`PROT_WARM`, `PROT_N`); `reset_side_effects` after each. Tables:
  [census_table.rb](../census_table.rb).
* **CodeTriage** doesn't build on master (bluecloth 2.2.0), so it ran on Ruby 4.0.10 (`a704b7cd95`) with the same
  patch ported (only `cfp->iseq` differs, [count-4.0.10.patch](../patches/count-4.0.10.patch)), Rails main
  `439aad5ac9`, census 14's 4.0.10 setup ([setup_codetriage.sh](../setup_codetriage.sh); the local PostgreSQL needed
  `trust` for host connections).
* Two passes: v1 (sites only) and v2 (sites plus caller classes and the replayed guards). Per-workload totals agree
  (v2 Blog `POST comment` 36.5 vs 36.0, one extra protected send in one of ten requests). Raw JSON of both:
  [raw.tar.xz](https://github.com/thomasklemm/lowrail-data/blob/7ba2f115d837fcf9b4e49aa5775aa4fbf7ef0f40/bench/upstream/protected-calls/census/raw.tar.xz).

## Results

**No denied send in any workload**: 105,355 protected sends counted in v2 (10 requests × 64 workloads; v1 105,350), all `ok`.

| app | workloads | protected sends per request (mean over workloads) | range |
| --- | ---: | ---: | --- |
| blog | 10 | 49.5 | 7–126 |
| casa | 10 | 397.9 | 14–831 |
| hackatime | 12 | 193.5 | 69–359 |
| pingcrm | 8 | 77.8 | 39–111 |
| react-starter-kit | 8 | 43.1 | 2–63 |
| redprints-cfp | 8 | 61.1 | 2–104 |
| writebook | 8 | 285.4 | 6–517 |
| codetriage (4.0.10) | 7 | 134.3 | 46–294 |

Per workload: [table.md](table.md) (CodeTriage: [table-codetriage-4.0.10.md](table-codetriage-4.0.10.md)).

Share of all counted sends by callee (seven master apps): `OrderedOptions#_get` 48.2% (OO1's site), `WhereClause#predicates`
23.7%, `Journey::Format#add_to` 5.5%, `UrlFor#optimize_routes_generation?` 4.4%, `URI::Generic#set_path` 2.4%
(Writebook only), `PredicateBuilder#table=` 2.0%, `Gem::Version#sort_key` 1.3%.

Top sites (calls per request: summed over workloads / mean per workload reaching it / largest workload):

| site (Rails main 439aad5ac9) | callee | type | component | calls/request | apps |
| --- | --- | --- | --- | --- | ---: |
| `activesupport/lib/active_support/ordered_options.rb:108` | `OrderedOptions#_get` | cfunc (alias of `Hash#[]`) | Active Support | 5075 / 83.2 / 430 | 7 |
| `activerecord/lib/active_record/relation/where_clause.rb:22` | `WhereClause#predicates` | attr_reader | Active Record | 1275 / 24.5 / 175 | 7 |
| `activerecord/lib/active_record/relation/where_clause.rb:32` | `WhereClause#predicates` | attr_reader | Active Record | 812 / 15.6 / 110 | 7 |
| `actionpack/lib/action_dispatch/journey/visitors.rb:46` | `Journey::Format#add_to` | iseq | Action Pack | 584 / 14.6 / 101 | 7 |
| `actionpack/lib/action_controller/metal/strong_parameters.rb:1248` | `Parameters#permitted=` | attr_writer | Action Pack | 34 / 1.6 / 3 | 7 |
| `activemodel/lib/active_model/attribute_set.rb:463` | `LazyIndexedAttributeSet#transform_attributes!` | iseq | Active Model | 26 / 1.7 / 6 | 7 |
| `actionview/lib/action_view/routing_url_for.rb:140` | `UrlFor#optimize_routes_generation?` | iseq | Action View | 463 / 16.0 / 99 | 6 |
| `ipaddr.rb:217` | `IPAddr#begin_addr`, `#end_addr` | iseq | stdlib ipaddr | 41 / 1.0 / 1 each | 6 |
| `activerecord/lib/active_record/relation/where_clause.rb:18` | `WhereClause#predicates` | attr_reader | Active Record | 400 / 11.1 / 59 | 5 |
| `activerecord/lib/active_record/relation/predicate_builder.rb:139` | `PredicateBuilder#table=` | attr_writer | Active Record | 211 / 11.1 / 79 | 5 |
| `rubygems/version.rb:369`, `:370` | `Gem::Version#sort_key` | attr_reader | stdlib rubygems | 71 / 1.7 / 7 each | 5 |
| `uri-1.1.2/lib/uri/generic.rb:1167` | `URI::Generic#set_path` | iseq | uri gem | 252 / 36 / 36 | 1 (writebook) |
| `sentry-ruby/lib/sentry/scope.rb:136–149` | 14 `Scope#…=` writers | attr_writer | sentry-ruby | 66 / 5.5 / 10 each | 1 (hackatime) |

52 (site, callee) pairs in all, at 26 distinct Rails source lines. CodeTriage on 4.0.10 has the same top four (`_get` 558, `optimize_routes_generation?` 42,
`predicates` 40, `add_to` 37 per request summed) plus sentry-ruby 7.0's `Scope` writers.

Method types, share of the 105,355 sends: cfunc 48.6% (`_get`, nokogiri's `initialize_copy_with_args`), attr_reader
25.7%, iseq 14.6%, attr_writer 11.2%. Every kind the prototypes cover (iseq, attr_reader, cfunc; attr_writer
takes the same `vm_call_method_each_type` path) appears.

## Caller classes: does the shared call cache thrash?

A call cache is shared by every send of one method on one receiver class with one argument shape, so proto's
one-caller-class guard misses when two allowed caller classes alternate on it.

* **Every (site, receiver class) pair saw exactly one caller self class** in all 64 workloads (and CodeTriage's 7).
* Per shared call cache, the replayed guards **missed 2 times in 105,355 sends** with proto's guard and 2 times with
  proto2's, both first touches in Blog (`SQLite3::Column#generated_type`, `Type::Internal::Timezone#timezone`); no
  cache saw more than one caller class.

So the alternating-caller case of the micro (`alt_prot`, `alt3_prot`) doesn't occur on these apps' request paths.
